#!/bin/bash
# Applies patch 0010 the way the build does and the way a reviewer would try it:
# on xfwm4 4.18.0 with patches 0001 to 0009 (patch --fuzz=0 and git apply
# --check --whitespace=error), through the spec patch list, and as a dry run on
# xfwm4 4.20.0 (the 4.20.0 variant is checked as well).
set -u

LANE=/tmp/deep-races-20261227/fix-w8-1-01-xfwm4-alttab
cd "$LANE/work" || exit 2
P="$LANE/repo/0010-Fix-use-after-free-in-Alt-Tab-window-cycling.patch"

echo "== 4.18.0 + 0001..0009, then 0010"
rm -rf chk418 && mkdir chk418
tar --no-same-owner --strip-components=1 -xf xfwm4-4.18.0.tar.bz2 -C chk418
for p in $(awk '/^Patch[0-9]+:/ { print $2 }' "$LANE/repo/xfwm4.spec.in" | grep -v '^0010-'); do
    patch -d chk418 -p1 -s --fuzz=0 --no-backup-if-mismatch < "$LANE/repo/$p" || echo "FAILED $p"
done
(cd chk418 && git init -q . && git apply --check --whitespace=error -p1 "$P" && echo "git apply --check --whitespace=error: ok")
patch -d chk418 -p1 --dry-run --fuzz=0 < "$P"; echo "patch --dry-run --fuzz=0: rc=$?"

echo "== every file of the spec patch list exists, and the Debian series lists the patch last before the stale entry"
for p in $(awk '/^Patch[0-9]+:/ { print $2 }' "$LANE/repo/xfwm4.spec.in"); do
    test -f "$LANE/repo/$p" && echo "ok $p" || echo "MISSING $p"
done
tail -3 "$LANE/repo/series-debian.conf"

echo "== 4.20.0 (pristine), dry run of 0010 as it is"
rm -rf chk420 && mkdir chk420
tar --no-same-owner --strip-components=1 -xf xfwm4-4.20.0.tar.bz2 -C chk420
patch -d chk420 -p1 --dry-run --fuzz=0 < "$P"; echo "patch --dry-run --fuzz=0: rc=$?"

echo "== 4.20.0 (pristine), dry run of the 4.20.0 variant (no break, which 4.20.0 has)"
patch -d chk420 -p1 --dry-run --fuzz=0 < "$LANE/work/0010-4.20.0-variant.diff"; echo "patch --dry-run --fuzz=0: rc=$?"
