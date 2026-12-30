#!/bin/bash
# Applies the patches of the spec to the xf86-video-amdgpu tarball and checks
# the two things that decide whether patch 0004 and Patch0007 work.
#
# 1. covering_box_harness.c runs the patched amdgpu_crtc_covering_box(). The
#    function is cut out of the patched src/amdgpu_video.c with its helpers and
#    built with stand-ins for the X server types, with -Wall -Wextra -Werror and
#    the address and undefined behaviour sanitizers. The X server headers are
#    not needed.
# 2. The spec must run autoreconf before %configure, because Patch0007 changes
#    configure.ac and the tarball has a generated configure script without it.
#    The %build section is read from the spec (rpmspec cannot expand the spec
#    without the X server SDK tools of Fedora).
#
# REPO_DIR    checkout of qubes-xorg-x11-drv-amdgpu
# VERIFY_TMP  scratch directory (the tarball is kept there)
# AMDGPU_TARBALL  optional path of xf86-video-amdgpu-VERSION.tar.xz, otherwise it is fetched
HERE="$(cd "$(dirname "$0")" && pwd)"
WORK="$(mktemp -d "${VERIFY_TMP:-${TMPDIR:-/tmp}}/amdgpuXXXXXX")"
trap 'rm -rf "$WORK"' EXIT
FAILED=0
result() {
    if [ "$1" = ok ]; then echo "    ok     $2"; else echo "    FAIL   $2"; [ -n "$3" ] && echo "         ${3//$WORK/<work>}"; FAILED=$((FAILED + 1)); fi
}

VERSION="$(cat "$REPO_DIR/version")"
TARBALL="xf86-video-amdgpu-$VERSION.tar.xz"
CACHED="${VERIFY_TMP:-${TMPDIR:-/tmp}}/$TARBALL"
if [ -n "$AMDGPU_TARBALL" ]; then cp "$AMDGPU_TARBALL" "$WORK/$TARBALL"
elif [ -f "$CACHED" ]; then cp "$CACHED" "$WORK/$TARBALL"
else
    curl -fsSL -o "$WORK/$TARBALL" "https://www.x.org/archive/individual/driver/$TARBALL" && cp "$WORK/$TARBALL" "$CACHED"
fi
if [ "$(sha512sum "$WORK/$TARBALL" | cut -d' ' -f1)" != "$(cut -d' ' -f1 "$REPO_DIR/$TARBALL.sha512")" ]; then
    echo "    the tarball is missing or does not match $TARBALL.sha512"
    exit 1
fi
tar -C "$WORK" -xJf "$WORK/$TARBALL"
SRC="$WORK/xf86-video-amdgpu-$VERSION"

PATCHES="$(grep -E '^Patch[0-9]+:' "$REPO_DIR/xorg-x11-drv-amdgpu.spec.in" | sed -e 's/^[^:]*:[[:space:]]*//')"
COUNT=0
for p in $PATCHES; do
    if ! out="$(cd "$SRC" && git apply -p1 "$REPO_DIR/$p" 2>&1)"; then
        result fail "patch $p applies" "$out"
        exit 1
    fi
    COUNT=$((COUNT + 1))
done
result ok "the $COUNT patches of the spec apply, every hunk has the right line count"

python3 - "$SRC/src/amdgpu_video.c" "$WORK/extracted.c" <<'PY' || exit 1
import re
import sys

text = open(sys.argv[1], encoding="utf-8").read()


def function(name):
    m = re.search(r"^(static )?[\w ]+\n?%s\s*\(" % re.escape(name), text, re.M)
    start = text.rindex("\n", 0, m.start() + 1) + 1 if text[m.start()] == "\n" else m.start()
    body = text.index("{", m.end())
    depth, i = 1, body + 1
    while depth:
        depth += {"{": 1, "}": -1}.get(text[i], 0)
        i += 1
    return text[start:i]


names = ["amdgpu_box_intersect", "amdgpu_box_area", "amdgpu_crtc_box", "amdgpu_crtc_on",
         "amdgpu_crtc_covering_box"]
open(sys.argv[2], "w", encoding="utf-8").write("\n\n".join(function(n) for n in names) + "\n")
PY
if ! gcc -g -Wall -Wextra -Werror -fsanitize=address,undefined -I"$WORK" "$HERE/covering_box_harness.c" -o "$WORK/covering" 2> "$WORK/cc.log"; then
    result fail "the harness builds" "$(head -5 "$WORK/cc.log")"
    exit 1
fi
want=$'no primary output: crtc 0\nprimary output on crtc 1: crtc 1\nprimary output on crtc 0: crtc 0\nbox on crtc 1, primary output on crtc 0: crtc 1\nbox on no crtc: crtc -1'
got="$("$WORK/covering" 2>&1)"
if [ "$got" = "$want" ]; then
    result ok "amdgpu_crtc_covering_box prefers the CRTC of the primary output when two cover the same area"
else
    result fail "amdgpu_crtc_covering_box prefers the CRTC of the primary output when two cover the same area" \
        "$(diff <(echo "$want") <(echo "$got") | head -6 | tr '\n' ';')"
fi

# Patch0007 changes configure.ac only, so the tarball configure lacks the change
if grep -q 'XORG_CFLAGS \$GBM_CFLAGS' "$SRC/configure.ac" && ! grep -q 'XORG_CFLAGS \$GBM_CFLAGS' "$SRC/configure"; then
    result ok "after the patches, configure.ac has the GBM_CFLAGS change and the tarball configure does not"
else
    result fail "after the patches, configure.ac has the GBM_CFLAGS change and the tarball configure does not"
fi
build="$(sed -n '/^%build/,/^%install/p' "$REPO_DIR/xorg-x11-drv-amdgpu.spec.in")"
if printf '%s\n' "$build" | awk '/^autoreconf/ {a = NR} /^%configure|^.*\/configure/ {if (a && NR > a) ok = 1} END {exit !ok}'; then
    result ok "the %build section runs autoreconf before configure"
else
    result fail "the %build section runs autoreconf before configure" "%build is: $(printf '%s' "$build" | tr '\n' '|')"
fi

if [ "$FAILED" -eq 0 ]; then echo "    all checks passed"; else echo "    $FAILED checks failed"; fi
[ "$FAILED" -eq 0 ]
