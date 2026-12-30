"""Offline integration checks for gateway.py. Uses only loopback and fake rooms."""

import asyncio
import logging
import re
import time
import unittest

import aiohttp
from aiohttp import web

import gateway


HOST = "127.0.0.1"
HUB_PORT = 35810
HTTP_PORT = 35820
BASE = f"http://{HOST}:{HTTP_PORT}"
REQUEST = "FF4|a1b2c3d4a1b2c3d4|CREATE|1|-"


class Directory(asyncio.DatagramProtocol):
    def __init__(self):
        self.visits = 0
        self.room_port = HUB_PORT + 1
        self.drop_first = False

    def connection_made(self, transport):
        self.transport = transport

    def datagram_received(self, data, address):
        self.visits += 1
        if self.drop_first and self.visits == 1:
            return
        proto, nonce, op, size, code = data.decode("ascii").split("|")
        reply = f"{proto}|{nonce}|"
        if code == "EXPRDD":
            reply += "ERR|Room expired."
        elif code == "BADBAD":
            reply += "ERR|Code not found."
        elif code == "WRNGCD":
            reply = f"FF4|nomatch|OK|{self.room_port}|WRNGCD"
        else:
            reply += f"OK|{self.room_port}|ABCDEF"
        self.transport.sendto(reply.encode(), address)


async def echo(request):
    ws = web.WebSocketResponse(protocols=("binary",), compress=False)
    await ws.prepare(request)
    async for message in ws:
        if message.type == aiohttp.WSMsgType.BINARY:
            await ws.send_bytes(message.data)
    return ws


class Checks(unittest.IsolatedAsyncioTestCase):
    async def start_site(self, app, port):
        runner = web.AppRunner(app, access_log=None, shutdown_timeout=2)
        await runner.setup()
        self.addAsyncCleanup(runner.cleanup)
        await web.TCPSite(runner, HOST, port).start()

    async def asyncSetUp(self):
        self.gw = gateway.Gateway(HUB_PORT)
        self.directory = Directory()
        transport, _ = await asyncio.get_running_loop().create_datagram_endpoint(
            lambda: self.directory, local_addr=(HOST, HUB_PORT))
        self.addCleanup(transport.close)
        room = web.Application()
        room.router.add_get("/", echo)
        await self.start_site(room, HUB_PORT + 1)
        await self.start_site(self.gw.app(), HTTP_PORT)
        self.session = aiohttp.ClientSession(timeout=aiohttp.ClientTimeout(total=5))
        self.addAsyncCleanup(self.session.close)

    async def post(self, body=REQUEST, status=200):
        async with self.session.post(BASE + "/rooms", data=body) as res:
            self.assertEqual(res.status, status)
            self.assertEqual(res.headers.get("Cache-Control"), "no-store")
            return await res.text()

    async def ticket(self):
        data = (await self.post()).split("|")
        self.assertTrue(data[:3] == ["FF4", REQUEST.split("|")[1], "OK"])
        self.assertTrue(re.fullmatch("[a-f0-9]{48}", data[3]))
        self.assertTrue(data[4] == "ABCDEF")
        return data[3]

    async def connect(self, ticket, protocols=()):
        return await self.session.ws_connect(BASE + "/play/" + ticket, protocols=protocols)

    async def rejected(self, ticket, status):
        with self.assertRaises(aiohttp.WSServerHandshakeError) as error:
            await self.connect(ticket)
        self.assertEqual(error.exception.status, status)

    async def test_match_handshake_and_recovery(self):
        async with self.session.get(BASE + "/health") as res:
            self.assertEqual(await res.text(), "ok")
        t = await self.ticket()
        self.assertTrue(t == await self.ticket())
        self.assertEqual(self.directory.visits, 1)
        ws = await self.connect(t, ("binary",))
        self.assertEqual(ws.protocol, "binary")
        await self.rejected(t, 409)
        data = bytes(range(256)) * 4
        start = self.gw.remaining
        await ws.send_bytes(data)
        self.assertTrue(await ws.receive_bytes(timeout=3) == data)
        self.assertEqual(self.gw.remaining, start - len(data) - 96)
        await ws.close()
        async with asyncio.timeout(3):
            while self.gw.seats[t].active:
                await asyncio.sleep(0.01)
        self.assertTrue(15 < self.gw.seats[t].expires - time.monotonic() <= 20)
        second = await self.connect(t)
        self.assertIsNone(second.protocol)
        await second.send_bytes(data)
        self.assertTrue(await second.receive_bytes(timeout=3) == data)
        await second.close()

    async def test_expiry_and_invalid_ticket(self):
        t = await self.ticket()
        self.gw.seats[t].expires = time.monotonic() - 1
        await self.rejected(t, 410)
        await self.rejected("e" * 48, 410)
        self.gw.prune()
        self.assertFalse(self.gw.seats)

    async def test_ticket_cache_is_per_caller(self):
        self.gw.trust_proxy = True
        first = await self.ticket()
        headers = {"X-Forwarded-For": "127.0.0.1, 127.0.0.2"}
        async with self.session.post(BASE + "/rooms", data=REQUEST, headers=headers) as response:
            self.assertEqual(response.status, 200)
            second = (await response.text()).split("|")
            self.assertTrue(second[2] == "OK" and first != second[3])
        self.assertEqual(self.directory.visits, 2)

    async def test_busy_with_no_room_tickets_left(self):
        now = time.monotonic()
        self.gw.seats = {n: gateway.Seat(HUB_PORT + 1, now + 8, now + 50)
                         for n in range(gateway.MAX_TICKETS)}
        self.assertIn("in use", await self.post())
        self.assertEqual(self.directory.visits, 0)

    async def test_version_validation_and_lookup(self):
        await self.post("short", 400)
        await self.post("A" * 65, 400)
        self.assertIn("Update Fourfold", await self.post(REQUEST.replace("FF4", "FF3")))
        self.assertIn("valid six", await self.post("FF4|check|JOIN|1|BAD000"))
        self.assertEqual(self.directory.visits, 0)
        self.assertIn("expired", await self.post("FF4|check|JOIN|1|EXPRDD"))
        self.assertIn("not found", await self.post("FF4|wrong|JOIN|1|BADBAD"))

    async def test_room_mapping_is_constrained(self):
        self.directory.room_port = HUB_PORT + 9
        self.assertIn("unavailable", await self.post())
        self.directory.room_port = HUB_PORT + 1
        self.assertIn("unavailable", await self.post("FF4|check|JOIN|1|WRNGCD"))
        self.assertIn("unavailable", await self.post("FF4|mismatch|JOIN|1|XYZXYZ"))
        self.assertFalse(self.gw.seats)

    async def test_datagram_retry(self):
        self.directory.drop_first = True
        await self.ticket()
        self.assertEqual(self.directory.visits, 2)

    async def test_text_frames_closed(self):
        ws = await self.connect(await self.ticket())
        await ws.send_str("no")
        self.assertIn((await ws.receive(timeout=4)).type,
                      [aiohttp.WSMsgType.CLOSE, aiohttp.WSMsgType.CLOSED])
        await ws.close()

    async def test_oversize_closed(self):
        ws = await self.connect(await self.ticket())
        await ws.send_bytes(bytes(65536))
        self.assertIn((await ws.receive(timeout=4)).type,
                      [aiohttp.WSMsgType.CLOSE, aiohttp.WSMsgType.CLOSED])
        await ws.close()

    async def test_traffic_budget(self):
        ws = await self.connect(await self.ticket())
        self.gw.remaining = 100
        await ws.send_bytes(b"ping!")
        self.assertIn((await ws.receive(timeout=4)).type,
                      [aiohttp.WSMsgType.CLOSE, aiohttp.WSMsgType.CLOSED])
        self.assertEqual(self.gw.remaining, 0)
        self.assertIn("unavailable", await self.post())
        await ws.close()

    async def test_connection_lifetime(self):
        ticket = await self.ticket()
        self.gw.seats[ticket].cutoff = time.monotonic() + 0.15
        ws = await self.connect(ticket)
        self.assertIn((await ws.receive(timeout=4)).type,
                      [aiohttp.WSMsgType.CLOSE, aiohttp.WSMsgType.CLOSED])
        await ws.close()
        await self.rejected(ticket, 410)

    async def test_rate_limiting(self):
        self.gw.rates["lookup"].left = 0
        self.gw.rates["lookup"].last = time.monotonic() + 1
        await self.post(REQUEST, 429)
        self.assertEqual(self.directory.visits, 0)


if __name__ == "__main__":
    logging.getLogger("asyncio").setLevel(logging.ERROR)
    logging.getLogger("aiohttp").setLevel(logging.CRITICAL)
    unittest.main(verbosity=2)
