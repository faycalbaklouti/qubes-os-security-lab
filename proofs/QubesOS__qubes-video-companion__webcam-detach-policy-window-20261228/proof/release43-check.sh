#!/bin/bash
# usage: release43-check.sh QUBES_CORE_ADMIN QUBES_CORE_QREXEC PATCH_DIR
# Downloads release4.3 of qubes-video-companion (tag v4.3.2-1), prints the sha256 of the three
# files the fix changes, applies both patches of PATCH_DIR, prints the sha256 of the same files
# and runs the unit tests in a private /run/qubes (needs root for unshare).
set -e
CA=$(readlink -f "$1"); QREXEC=$(readlink -f "$2"); PATCHES=$(readlink -f "$3")
SHA=59c77ad47812a9d540879420c1687540ee093257
FILES="core3ext/qvc/__init__.py sender/service.py sender/webcam.py"
WORK=$(mktemp -d)
trap 'rm -rf "$WORK"' EXIT
curl -sSL -o "$WORK/release.tgz" "https://codeload.github.com/QubesOS/qubes-video-companion/tar.gz/$SHA"
mkdir "$WORK/tree" && tar -xzf "$WORK/release.tgz" -C "$WORK/tree" --strip-components=1
cd "$WORK/tree"
echo "release4.3 $SHA, version file: $(cat version)"
echo "== sha256 before the patches"
sha256sum $FILES
for p in "$PATCHES"/000*.patch; do
  echo "== patch -p1 < $(basename "$p")"
  patch -p1 < "$p"
done
echo "== sha256 after the patches"
sha256sum $FILES
echo "== unit tests"
export PYTHONDONTWRITEBYTECODE=1 TMPDIR=$WORK
unshare -m sh -c "mount -t tmpfs tmpfs /run/qubes && PYTHONPATH=$CA:$QREXEC python3 -m unittest discover -s tests 2>&1 | tail -4"
