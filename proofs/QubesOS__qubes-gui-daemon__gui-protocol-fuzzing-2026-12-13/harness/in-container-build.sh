#!/bin/bash
set -e
cd /work/build
tar xzf /opt/shipped/qubes-gui-daemon-4.3.20.tar.gz --strip-components=1 -C src-4.3.20
echo "== shipped SRPM tarball vs git tag v4.3.20 (C sources and headers)"
diff -r src-4.3.20/gui-daemon src-git-4.3.20/gui-daemon && diff -r src-4.3.20/gui-common src-git-4.3.20/gui-common && diff -r src-4.3.20/include src-git-4.3.20/include && diff -r src-4.3.20/common src-git-4.3.20/common && diff -r src-4.3.20/shmoverride src-git-4.3.20/shmoverride && echo "IDENTICAL"
echo "== build r4.3 (shipped 4.3.20 source, shipped qubes-gui-common-devel 4.3.1 protocol header)"
bash /work/harness/build-guid.sh /work/build/src-4.3.20 r43 /usr/include 2>&1 | tail -25
echo "== build main (gui-common main protocol header)"
bash /work/harness/build-guid.sh /work/build/src-main main /src/qubes-gui-common/include 2>&1 | tail -25
python3 /work/harness/mkseeds.py /work/seeds
python3 - <<'PY'
import zlib, struct
w = h = 64
raw = b"".join(b"\x00" + bytes([200, 0, 0, 255]) * w for _ in range(h))
def chunk(t, d):
    return struct.pack(">I", len(d)) + t + d + struct.pack(">I", zlib.crc32(t + d) & 0xffffffff)
png = b"\x89PNG\r\n\x1a\n" + chunk(b"IHDR", struct.pack(">IIBBBBB", w, h, 8, 6, 0, 0, 0)) + chunk(b"IDAT", zlib.compress(raw)) + chunk(b"IEND", b"")
open("/work/build/icon.png", "wb").write(png)
print("icon written", len(png))
PY
