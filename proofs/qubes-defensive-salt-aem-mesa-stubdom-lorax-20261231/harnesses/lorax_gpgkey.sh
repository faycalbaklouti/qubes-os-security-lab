#!/bin/bash
# usage: lorax_gpgkey.sh TREE   (a qubes-lorax checkout)
set -u
HERE=$(cd "$(dirname "$0")" && pwd)
. "$HERE/lib.sh"
TREE=$(cd "$1" && pwd)
CACHE=${CACHE_DIR:-$HERE/../../_cache}
mkdir -p "$CACHE"
WORK=$(mktemp -d)
trap 'rm -rf "$WORK"' EXIT

TGZ=$CACHE/lorax-37.8.tar.gz
want=$(cut -d' ' -f1 "$TREE/lorax-37.8.tar.gz.sha512")
if ! { [ -f "$TGZ" ] && [ "$(sha512sum "$TGZ" | cut -d' ' -f1)" = "$want" ]; }; then
    curl -fsSL -o "$TGZ" https://ftp.qubes-os.org/distfiles/lorax-37.8.tar.gz
fi
[ "$(sha512sum "$TGZ" | cut -d' ' -f1)" = "$want" ] || { echo "lorax tarball checksum mismatch"; exit 2; }
mkdir "$WORK/src"
tar -xzf "$TGZ" -C "$WORK/src" --strip-components=1
for p in $(sed -n 's/^Patch[0-9]*: *//p' "$TREE/lorax.spec.in"); do
    (cd "$WORK/src" && patch -p1 -s < "$TREE/$p") || { echo "$p does not apply"; exit 2; }
done
echo "all four patches apply to lorax-37.8 in spec order"

python3 "$HERE/lorax_gpgkey.py" "$WORK/src" | tee "$WORK/out"
grep -q '^FAIL' "$WORK/out" && HARNESS_FAILED=1

finish
