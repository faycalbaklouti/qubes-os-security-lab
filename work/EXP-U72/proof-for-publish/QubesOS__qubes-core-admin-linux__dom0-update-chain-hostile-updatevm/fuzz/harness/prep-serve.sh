#!/bin/bash
set -euo pipefail
exec > >(tee /fuzz/logs/prep-serve.log) 2>&1
S=/fuzz/serve
rm -rf "$S"
mkdir -p "$S"/pos "$S"/old "$S"/obs "$S"/bad "$S"/drpm "$S"/tpl
Q=https://yum.qubes-os.org/r4.3/current/host/fc41/rpm
T=https://yum.qubes-os.org/r4.3/templates-itl/rpm
cp /fuzz/seeds/gpgverify-1-1.fc41.noarch.rpm "$S"/pos/
cd "$S"/old
for v in 4.3.22 4.3.23; do curl -sSfLO "$Q/qubes-core-dom0-linux-$v-1.fc41.x86_64.rpm"; done
cd "$S"/obs
dnf5 -q download --releasever=41 --repo=updates --destdir="$S"/obs fedora-obsolete-packages-41-15
cd "$S"/bad
python3 - <<'PY'
src = open("/fuzz/serve/pos/gpgverify-1-1.fc41.noarch.rpm", "rb").read()
il = int.from_bytes(src[104:108], "big"); dl = int.from_bytes(src[108:112], "big")
main = (96 + 16 + il * 16 + dl + 7) & ~7
payload_flip = bytearray(src); payload_flip[-20] ^= 0x01
header_flip = bytearray(src); header_flip[main + 200] ^= 0x01
open("gpgverify-payload-flip.rpm", "wb").write(payload_flip)
open("gpgverify-header-flip.rpm", "wb").write(header_flip)
PY
cp /fuzz/build-src/data/lua-5.4.2-1.fc33.x86_64.rpm "$S"/bad/
mkdir -p /fuzz/drpmwork && cd /fuzz/drpmwork
curl -sSfLO "$Q/qubes-core-dom0-linux-4.3.26-1.fc41.x86_64.rpm"
cp "$S"/old/qubes-core-dom0-linux-4.3.23-1.fc41.x86_64.rpm .
dnf5 -y -q install --releasever=41 deltarpm >/dev/null 2>&1 || echo "deltarpm package not installable"
if command -v makedeltarpm >/dev/null; then
    makedeltarpm qubes-core-dom0-linux-4.3.23-1.fc41.x86_64.rpm qubes-core-dom0-linux-4.3.26-1.fc41.x86_64.rpm delta.drpm
    cp delta.drpm "$S"/drpm/qubes-core-dom0-linux-4.3.23_4.3.26-delta.rpm
    head -c 4 delta.drpm | od -c | head -1
    echo "## rpmcanon on the delta RPM (as qubes-receive-updates runs it)"
    /fuzz/build-src/target/release/rpmcanon --allow-old-pkgs --dbpath=/fuzz/keydb -- delta.drpm /tmp/delta-out.rpm && echo "rpmcanon exit 0" || echo "rpmcanon exit $?"
    echo "## rpmkeys -K on the delta RPM"
    rpmkeys --dbpath=/fuzz/keydb -K --define='_pkgverify_level all' delta.drpm || echo "rpmkeys exit $?"
fi
cd "$S"/tpl
curl -sSfLO "$T/qubes-template-debian-13-minimal-4.3.0-202510232142.noarch.rpm"
curl -sSfLO "$T/qubes-template-debian-13-minimal-4.3.0-202607181310.noarch.rpm"
cd "$S"
find . -type f | sort | while read -r f; do
    printf '%s %s ' "$(sha256sum "$f" | cut -c1-16)" "$f"
    rpmkeys --dbpath=/fuzz/keydb -K --define='_pkgverify_level all' "$f" 2>&1 | sed 's/^.*: //' | tr '\n' ' '
    echo
done | tee "$S"/CHECKS.txt
sha256sum $(find . -type f -name '*.rpm' | sort) > "$S"/SHA256SUMS
echo PREP_SERVE_DONE
