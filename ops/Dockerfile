# syntax=docker/dockerfile:1
# Build only from the standalone archive made by make_bundle.py.
FROM python:3.13-slim-bookworm AS engine
WORKDIR /engine
RUN python - <<'PY'
import hashlib, os, shutil, urllib.request, zipfile

name = "Godot_v4.8-stable_linux.x86_64"
url = "https://github.com/godotengine/godot/releases/download/4.8-stable/" + name + ".zip"
with urllib.request.urlopen(url, timeout=120) as response, open("engine.zip", "w+b") as archive:
    shutil.copyfileobj(response, archive)
    archive.seek(0)
    actual = hashlib.file_digest(archive, "sha256").hexdigest()
    if actual != "df6cc1aa1dab73ae61bfe9607a4cbcd8e9d8312f1c2792bc7234c2c3bb3b8893":
        raise SystemExit("Godot 4.8 release digest mismatch")
with zipfile.ZipFile("engine.zip") as z, z.open(name) as src, open("godot", "wb") as dst:
    shutil.copyfileobj(src, dst)
os.chmod("godot", 0o755)
PY

FROM python:3.13-slim-bookworm
WORKDIR /srv/fourfold
ENV PYTHONDONTWRITEBYTECODE=1 PYTHONUNBUFFERED=1 HOME=/tmp/fourfold
RUN apt-get update && apt-get install --no-install-recommends -y libstdc++6 libfontconfig1 \
    && rm -rf /var/lib/apt/lists/* \
    && useradd -u 10001 -M -d /tmp/fourfold -s /usr/sbin/nologin fourfold \
    && install -d -m 0700 -o fourfold /tmp/fourfold
COPY --from=engine /engine/godot /usr/local/bin/godot
COPY requirements.txt ./
RUN pip install --disable-pip-version-check --no-cache-dir --only-binary=:all: -r requirements.txt
COPY launch.py gateway.py Fourfold.pck SHA256SUMS.txt ./
USER fourfold
RUN sha256sum -c SHA256SUMS.txt && godot --headless --version | grep '^4\.8\.stable'
EXPOSE 10000
CMD ["python", "launch.py"]
