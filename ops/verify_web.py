"""Exercise two real Godot clients via the local gateway, including edge faults."""
import asyncio
import sys
from aiohttp import web
from gateway import Gateway


async def run():
    bridge = Gateway(35621, 15_000_000, False)
    created = []
    connects = 0

    @web.middleware
    async def faults(request, handler):
        nonlocal connects
        if request.path == "/rooms" and b"|CREATE|" in await request.read():
            reply = await handler(request)
            created.append(reply.text)
            # Lose a successful answer. Retrying must not create a second room.
            if len(created) == 1:
                return web.Response(status=503)
            return reply
        if request.path.startswith("/play/"):
            connects += 1
            # Simulate a half-open socket blocking three immediate retries.
            if 3 <= connects <= 5:
                return web.Response(status=409)
        return await handler(request)

    app = bridge.app()
    app.middlewares.append(faults)
    runner = web.AppRunner(app, access_log=None)
    await runner.setup()
    await web.TCPSite(runner, "127.0.0.1", 35620).start()
    try:
        proc = await asyncio.create_subprocess_exec(
            sys.argv[1], "--headless", "--max-fps", "120", "--script", "web_room_tests.gd"
        )
        try:
            result = await asyncio.wait_for(proc.wait(), 50)
            if result:
                return result
            assert len(created) == 2 and created[0] == created[1] and "|OK|" in created[0]
            assert connects >= 6
            print("PASS single reservation after 503 and successful rejoin after three 409s")
            return 0
        finally:
            if proc.returncode is None:
                proc.kill()
                await proc.wait()
    finally:
        await runner.cleanup()


if __name__ == "__main__":
    sys.exit(asyncio.run(run()))
