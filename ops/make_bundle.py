"""Build the standalone Railway deploy archive without making network calls."""
import argparse
import ast
import hashlib
import io
from pathlib import Path
import re
import struct
import zipfile

OPS = Path(__file__).resolve().parent
ROOT = OPS.parent
PACK = ROOT / "build" / "Fourfold.pck"
OUTPUT = ROOT / "build" / "Fourfold-Railway.zip"
FILES = ("Dockerfile", "gateway.py", "launch.py", "railway.toml", "requirements.txt")
SCRIPTS = {"main.gdc", "net.gdc", "room_codes.gdc", "sim.gdc", "hub.gdc"}
PACK_FILES = re.compile(
    r"(?:[a-zA-Z0-9_]+\.(?:gdc|gd\.remap)|project\.binary|main\.tscn\.remap|"
    r"fourfold\.svg(?:\.import)?|ash_lake\.png\.import|"
    r"\.godot/(?:global_script_class_cache\.cfg|uid_cache\.bin|"
    r"exported/\d+/export-[0-9a-f]+-main\.scn|"
    r"imported/(?:ash_lake\.png|fourfold\.svg)-[0-9a-f]+\.ctex))"
)


def verify_pack(pack):
    """Accept only the expected compiled game resources in an ordinary Godot 4.8 pack."""
    if pack[:4] != b"GDPC" or struct.unpack_from("<III", pack, 4) != (4, 4, 8):
        raise ValueError("Export the Windows pack using Godot 4.8 first")
    offset, = struct.unpack_from("<Q", pack, 32)
    count, = struct.unpack_from("<I", pack, offset)
    if not 1 <= count <= 256:
        raise ValueError("Unexpected pack size")
    offset += 4
    names = set()
    for _ in range(count):
        length, = struct.unpack_from("<I", pack, offset)
        offset += 4
        if not 1 <= length <= 256:
            raise ValueError("Unexpected path length")
        name = pack[offset:offset + length].rstrip(b"\x00").decode("utf-8")
        if not PACK_FILES.fullmatch(name) or name in names:
            raise ValueError(f"Unexpected or duplicate resource in pack: {name}")
        names.add(name)
        offset += length + 36
    if offset != len(pack) or not SCRIPTS.issubset(names):
        raise ValueError("Unexpected pack contents or missing compiled hub scripts")
    return len(names)


def digest(data):
    return hashlib.sha256(data).hexdigest()


def assemble():
    members = {}
    for name in FILES:
        path = OPS / name
        if path.is_symlink() or path.resolve().parent != OPS:
            raise ValueError("Refusing external service file")
        data = path.read_text(encoding="utf-8-sig")
        if name.endswith(".py"):
            ast.parse(data, name)
        members[name] = data.encode("utf-8")
    if PACK.is_symlink() or PACK.resolve().parent != ROOT / "build":
        raise ValueError("Refusing external pack file")
    members["Fourfold.pck"] = PACK.read_bytes()
    print("Verified pack resources", verify_pack(members["Fourfold.pck"]))
    # The Alpine/Windows worktree newline settings must not invalidate this digest.
    members["SHA256SUMS.txt"] = "".join(
        f"{digest(members[name])}  {name}\n" for name in ("Fourfold.pck", "launch.py", "gateway.py")
    ).encode("ascii")
    buffer = io.BytesIO()
    with zipfile.ZipFile(buffer, "w") as z:
        for name, data in sorted(members.items()):
            info = zipfile.ZipInfo(name)
            info.external_attr = 0o100644 << 16
            z.writestr(info, data, compress_type=zipfile.ZIP_DEFLATED)
    with zipfile.ZipFile(buffer) as z:
        if z.testzip() is not None or set(z.namelist()) != set(members):
            raise RuntimeError("Bundle integrity check failed")
        for name, data in members.items():
            if z.read(name) != data:
                raise RuntimeError("Bundle readback mismatch")
    print("Fourfold.pck sha256", digest(members["Fourfold.pck"]))
    return buffer.getvalue()


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--check", action="store_true", help="Verify the bundle in memory only")
    args = parser.parse_args()
    payload = assemble()
    if args.check:
        print("Archive check passed. No output written.")
        return
    for name in ("main.gd", "hub.gd", "net.gd", "room_codes.gd"):
        source = ROOT / name
        if source.is_file() and source.stat().st_mtime_ns > PACK.stat().st_mtime_ns:
            raise SystemExit(f"Re-export the Windows pack before bundling. Newer file: {name}")
    if (ROOT / "main.gd").exists() and "--web-rooms" not in (ROOT / "main.gd").read_text(encoding="utf-8-sig"):
        raise SystemExit("A WebSocket-enabled Fourfold build is required")
    temporary = OUTPUT.with_suffix(".zip.part")
    temporary.write_bytes(payload)
    temporary.replace(OUTPUT)
    print(OUTPUT, len(payload), "bytes", digest(payload))


if __name__ == "__main__":
    main()
