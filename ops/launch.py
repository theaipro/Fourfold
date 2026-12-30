"""Supervise one local-only Godot hub and one web gateway in a single container."""
import os
import secrets
import signal
import socket
import subprocess
import sys
import time
from pathlib import Path

ROOT = Path(__file__).resolve().parent
HUB = 32845
STOPPING = False


def request_stop(*_):
    global STOPPING
    STOPPING = True


def wait_for_hub(proc):
    # An invalid code elicits an error without making a reservation.
    nonce = secrets.token_hex(8)
    probe = f"FF4|{nonce}|JOIN|1|-".encode()
    start = time.monotonic()
    with socket.socket(socket.AF_INET, socket.SOCK_DGRAM) as udp:
        udp.connect(("127.0.0.1", HUB))
        udp.settimeout(0.75)
        while not STOPPING and time.monotonic() - start < 45:
            if proc.poll() is not None:
                raise SystemExit("Godot stopped before the directory became available")
            try:
                udp.send(probe)
                if udp.recv(256).startswith(f"FF4|{nonce}|ERR|".encode()):
                    return
            except OSError:
                pass
            time.sleep(0.25)
    if not STOPPING:
        raise SystemExit("Fourfold directory did not answer the local readiness probe")


def main():
    children = []
    signal.signal(signal.SIGTERM, request_stop)
    signal.signal(signal.SIGINT, request_stop)
    try:
        hub = subprocess.Popen([
            "godot", "--headless", "--max-fps", "70", "--main-pack", "Fourfold.pck",
            "--", "--hub", "--local", "--web-rooms", f"--port={HUB}",
        ], cwd=ROOT, stdout=subprocess.DEVNULL)
        children.append(hub)
        wait_for_hub(hub)
        if STOPPING:
            return
        env = dict(os.environ, HUB_PORT=str(HUB))
        env.setdefault("PORT", "10000")
        # Only the HTTP listener is reachable at the managed platform edge.
        railway = bool(env.get("RAILWAY_PROJECT_ID") and env.get("RAILWAY_SERVICE_ID"))
        env["BIND_HOST"] = "0.0.0.0" if railway or env.get("RENDER") == "true" else "127.0.0.1"
        env["EGRESS_LIMIT_BYTES"] = str(min(2_000_000_000, int(env.get("EGRESS_LIMIT_BYTES", "2000000000"))))
        children.append(subprocess.Popen([sys.executable, "gateway.py"], env=env, cwd=ROOT))
        print("Fourfold directory ready. Starting web gateway.", flush=True)
        while not STOPPING:
            if any(child.poll() is not None for child in children):
                raise SystemExit("Fourfold process exited, stopping the service")
            time.sleep(0.25)
    finally:
        for child in reversed(children):
            if child.poll() is None:
                child.terminate()
                try:
                    child.wait(timeout=6)
                except subprocess.TimeoutExpired:
                    child.kill()
                    child.wait()


if __name__ == "__main__":
    main()
