"""Single-process HTTP/WebSocket front end for the loopback Fourfold hub.

Run with Python 3.11+ and aiohttp 3.12+. Terminate TLS at the hosting edge.
Only a UDP reply from the local game directory can select a room server.
"""

import asyncio
import contextlib
import ipaddress
import logging
import os
import re
import secrets
import socket
import time
from dataclasses import dataclass

import aiohttp
from aiohttp import web


LOCAL = "127.0.0.1"
ROOMS = 8
MAX_TICKETS = 64
MAX_PENDING = 12
MAX_FRAME = 65535
HANDOFF = 8
RECONNECT = 20
LIFETIME = 45 * 60
NONCE = re.compile(r"[A-Za-z0-9_-]{1,32}")
CODE = re.compile(r"[A-HJ-NP-Z][A-HJ-NP-Z2-9]{5}")
UNAVAILABLE = "Room service unavailable. Try again shortly."
THROTTLED = "Too many tries. Wait a moment and try again."
BUSY = "All rooms are in use. Try again shortly."
UPDATE = "Update Fourfold on both devices to play together."
NO_CACHE = {"Cache-Control": "no-store", "Referrer-Policy": "no-referrer"}


class Bucket:
    def __init__(self, rate):
        self.rate = self.left = rate
        self.last = time.monotonic()

    def take(self, amount=1):
        now = time.monotonic()
        self.left = min(self.rate, self.left + (now - self.last) * self.rate)
        self.last = now
        if self.left < amount:
            return False
        self.left -= amount
        return True


@dataclass
class Seat:
    port: int
    expires: float
    cutoff: float
    active: bool = False


def text(body, status=200):
    return web.Response(text=body, headers=NO_CACHE, status=status)


class Gateway:
    def __init__(self, hub_port=32845, budget=2_000_000_000, trust_proxy=False):
        if not 0 < hub_port <= 65535 - ROOMS or budget < 0:
            raise ValueError("Invalid room service configuration")
        self.hub_port = hub_port
        self.trust_proxy = trust_proxy
        self.remaining = budget
        self.seats = {}
        self.replies = {}
        self.pending = set()
        self.clients = {}
        self.rates = {"lookup": Bucket(16), "play": Bucket(24)}
        self.connections = set()

    def source(self, request):
        remote = request.remote or LOCAL
        # Enable only on a private origin whose last proxy appends the
        # actual peer. Never trust the user-controlled first list item.
        if self.trust_proxy:
            candidate = request.headers.get("X-Forwarded-For", "").rsplit(",", 1)[-1]
            with contextlib.suppress(ValueError):
                remote = str(ipaddress.ip_address(candidate.strip()))
        return remote

    def permit(self, request, action):
        if not self.rates[action].take():
            return False
        key = (self.source(request), action)
        if key not in self.clients:
            if len(self.clients) >= 512:
                return False
            self.clients[key] = Bucket(6 if action == "lookup" else 10)
        return self.clients[key].take()

    def prune(self):
        now = time.monotonic()
        for key, seat in list(self.seats.items()):
            if not seat.active and now >= seat.expires:
                del self.seats[key]
        for key, (end, _) in list(self.replies.items()):
            if now >= end:
                del self.replies[key]
        for key, bucket in list(self.clients.items()):
            if now - bucket.last >= 15:
                del self.clients[key]

    async def tick(self):
        while True:
            await asyncio.sleep(2)
            self.prune()

    async def lifetime(self, app):
        async with aiohttp.ClientSession(
            timeout=aiohttp.ClientTimeout(total=3), trust_env=False
        ) as self.session:
            reap = asyncio.create_task(self.tick())
            try:
                yield
            finally:
                reap.cancel()
                await asyncio.gather(reap, return_exceptions=True)

    async def shutdown(self, app):
        await asyncio.gather(*(ws.close(code=1001) for ws in list(self.connections)),
                             return_exceptions=True)

    async def directory(self, body):
        loop = asyncio.get_running_loop()
        with socket.socket(socket.AF_INET, socket.SOCK_DGRAM) as sock:
            sock.setblocking(False)
            sock.connect((LOCAL, self.hub_port))
            # A retransmission uses the same source port for hub deduplication.
            for _ in range(2):
                sock.send(body)
                try:
                    data = await asyncio.wait_for(loop.sock_recv(sock, 256), 0.75)
                    return data.decode("ascii").split("|")
                except TimeoutError:
                    pass
        raise TimeoutError

    async def lookup(self, request):
        if not self.permit(request, "lookup"):
            return text(THROTTLED, 429)
        if not 13 <= (request.content_length or 0) <= 64 or request.headers.get("Content-Encoding"):
            return text("Invalid request.", 400)
        try:
            body = await asyncio.wait_for(request.read(), 3)
            proto, nonce, op, size, code = body.decode("ascii").split("|")
        except (ValueError, TimeoutError):
            return text("Invalid request.", 400)
        if not NONCE.fullmatch(nonce) or proto not in ("FF3", "FF4"):
            return text("Invalid request.", 400)
        prefix = f"{proto}|{nonce}|"

        def error(message):
            return text(prefix + "ERR|" + message)

        if proto != "FF4":
            return error(UPDATE)
        if size not in ("1", "2", "3") or op not in ("CREATE", "JOIN", "QUICK"):
            return error("Check the match format.")
        if (op == "JOIN" and not CODE.fullmatch(code)) or (op != "JOIN" and code != "-"):
            return error("Enter a valid six-character code.")
        if self.remaining < 1024:
            return error(UNAVAILABLE)
        self.prune()
        # Retries from the same caller are idempotent. Different callers
        # using the same nonce must never receive the same private ticket.
        request_id = (self.source(request), body)
        if request_id in self.replies:
            return text(self.replies[request_id][1])
        if request_id in self.pending:
            return error(THROTTLED)
        if len(self.pending) >= MAX_PENDING or len(self.seats) + len(self.pending) >= MAX_TICKETS:
            return error(BUSY)
        self.pending.add(request_id)
        try:
            fields = await self.directory(body)
        except (OSError, UnicodeError):
            return error(UNAVAILABLE)
        finally:
            self.pending.discard(request_id)
        if fields[:2] != [proto, nonce]:
            return error(UNAVAILABLE)
        if len(fields) == 4 and fields[2] == "ERR":
            return error(fields[3][:90])
        if (len(fields) != 5 or fields[2] != "OK" or not fields[3].isdigit()
                or not CODE.fullmatch(fields[4]) or (op == "JOIN" and fields[4] != code)):
            return error(UNAVAILABLE)
        port = int(fields[3])
        if not self.hub_port < port <= self.hub_port + ROOMS:
            return error(UNAVAILABLE)
        now = time.monotonic()
        ticket = secrets.token_hex(24)
        self.seats[ticket] = Seat(port, now + HANDOFF, now + LIFETIME)
        answer = prefix + "OK|" + ticket + "|" + fields[4]
        self.replies[request_id] = (now + HANDOFF, answer)
        return text(answer)

    async def pump(self, source, sink, outbound):
        messages = Bucket(320)
        volume = Bucket(256_000 if outbound else 96_000)
        async for message in source:
            if message.type != aiohttp.WSMsgType.BINARY:
                return
            count = len(message.data)
            if not 0 < count <= MAX_FRAME or not messages.take() or not volume.take(count):
                return
            if outbound:
                # Process-local circuit breaker, with conservative per-frame
                # overhead. Hosting limits must still be enforced separately.
                if self.remaining < count + 96:
                    self.remaining = 0
                    return
                self.remaining -= count + 96
            async with asyncio.timeout(3):
                await sink.send_bytes(message.data)

    async def relay(self, incoming, upstream, deadline):
        streams = [asyncio.create_task(self.pump(incoming, upstream, False)),
                   asyncio.create_task(self.pump(upstream, incoming, True))]
        try:
            await asyncio.wait(streams, timeout=max(0, deadline - time.monotonic()),
                               return_when=asyncio.FIRST_COMPLETED)
        finally:
            for task in streams:
                task.cancel()
            await asyncio.gather(*streams, return_exceptions=True)

    async def play(self, request):
        if not self.permit(request, "play"):
            return text(THROTTLED, 429)
        ticket = request.match_info["ticket"]
        seat = self.seats.get(ticket)
        if seat is None or seat.expires <= time.monotonic():
            return text("Room expired.", 410)
        if seat.active:
            return text("Already connected.", 409)
        if self.remaining < 1024:
            return text(UNAVAILABLE, 503)
        header = request.headers.get("Sec-WebSocket-Protocol", "")
        if len(header) > 128:
            return text("Invalid request.", 400)
        offers = tuple(s.strip() for s in header.split(",") if s.strip())
        if not web.WebSocketResponse(protocols=offers).can_prepare(request).ok:
            return text("WebSocket required.", 400)
        seat.active = True
        client = None
        try:
            async with self.session.ws_connect(
                f"ws://{LOCAL}:{seat.port}/", protocols=offers, compress=0,
                timeout=aiohttp.ClientWSTimeout(ws_close=1), max_msg_size=MAX_FRAME,
            ) as upstream:
                protocols = (upstream.protocol,) if upstream.protocol else ()
                client = web.WebSocketResponse(
                    protocols=protocols, timeout=1, compress=False,
                    heartbeat=5, max_msg_size=MAX_FRAME,
                )
                await client.prepare(request)
                self.connections.add(client)
                await self.relay(client, upstream, seat.cutoff)
        except (OSError, aiohttp.ClientError, TimeoutError):
            if client is None or not client.prepared:
                return text(UNAVAILABLE, 503)
        finally:
            seat.active = False
            if client is not None and client.prepared:
                seat.expires = min(seat.cutoff, time.monotonic() + RECONNECT)
                self.connections.discard(client)
                await client.close()
        return client

    async def health(self, request):
        return text("ok" if self.remaining >= 1024 else "paused")

    def app(self):
        application = web.Application(client_max_size=128)
        application.cleanup_ctx.append(self.lifetime)
        application.on_shutdown.append(self.shutdown)
        application.router.add_get("/health", self.health)
        application.router.add_post("/rooms", self.lookup)
        application.router.add_get("/play/{ticket:[0-9a-f]+}", self.play, allow_head=False)
        return application


if __name__ == "__main__":
    # Avoid access logs, including paths containing connection tickets.
    logging.getLogger("aiohttp").setLevel(logging.CRITICAL)
    gateway = Gateway(
        int(os.getenv("HUB_PORT", "32845")),
        int(os.getenv("EGRESS_LIMIT_BYTES", "2000000000")),
        os.getenv("TRUST_PROXY", "0") == "1",
    )
    web.run_app(gateway.app(), host=os.getenv("BIND_HOST", LOCAL),
                port=int(os.getenv("PORT", "8080")), access_log=None, print=None,
                shutdown_timeout=4)
