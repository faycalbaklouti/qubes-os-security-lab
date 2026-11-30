#!/bin/bash
# usage: existing.sh <worktree>  - the repo's existing tests plus production-flag compiles of the touched files
set -u
WT=$1
L=/srv/qubes-lab/repos
OBJ=/srv/qubes-lab/runs/2026-11-30-hostile2/improve/qubes-gui-daemon/scratch/obj/$(basename "$WT")
mkdir -p "$OBJ"
export PYTHONDONTWRITEBYTECODE=1 PYTHONPATH=$L/qubes-core-admin:$L/qubes-linux-utils/imgconverter:$L/qubes-core-admin-client
cd "$WT" || exit 2
echo "## tree $(git rev-parse --short HEAD) \"$(git log -1 --format=%s)\""
fail=0
echo "### existing tests: python3 -m pytest -v qubesguidaemon/tests"
python3 -m pytest -v -p no:cacheprovider qubesguidaemon/tests 2>&1; rc=$?; echo "pytest qubesguidaemon/tests exit=$rc"; [ $rc = 0 ] || fail=1
INC="-I$L/qubes-gui-common/include -I$L/qubes-core-vchan-xen/vchan -I/srv/qubes-lab/build/gd-inc"
GD="-I../include/ -g -O2 -Wall -Wextra -Werror -pie -fPIC $(pkg-config --cflags x11 x11-xcb xcb xcb-shm xcb-aux glib-2.0 libpng libnotify libconfig) -fvisibility=hidden -fno-strict-aliasing -fno-strict-overflow -fno-delete-null-pointer-checks -Wp,-D_GNU_SOURCE -Werror=missing-prototypes $INC"
echo "### production flags (gui-daemon/Makefile extra_cflags; vchan/pure.h include paths instead of pkg-config vchan)"
for f in xside.c ../gui-common/double-buffer.c ../gui-common/txrx-vchan.c; do
  (cd gui-daemon && gcc -c -o "$OBJ/$(basename "$f" .c).o" $GD "$f") 2>&1; rc=$?
  echo "compile gui-daemon/$f exit=$rc"; [ $rc = 0 ] || fail=1
done
PA="-Wall -Wextra -Werror -g -O2 -fPIC -fcf-protection -fstack-clash-protection -D_GNU_SOURCE= -I$L/qubes-core-vchan-xen/vchan -I$L/qubes-core-qubesdb/include -I. $(pkg-config --cflags glib-2.0)"
echo "### production flags (pulse/Makefile CFLAGS)"
(cd pulse && gcc -c -o "$OBJ/pacat-simple-vchan.o" $PA pacat-simple-vchan.c) 2>&1; rc=$?
echo "compile pulse/pacat-simple-vchan.c exit=$rc"; [ $rc = 0 ] || fail=1
python3 -c 'import ast, sys; ast.parse(open(sys.argv[1]).read(), sys.argv[1])' window-icon-updater/icon-receiver 2>&1; rc=$?
echo "parse window-icon-updater/icon-receiver exit=$rc"; [ $rc = 0 ] || fail=1
rm -rf "$OBJ"
echo "## RESULT: $([ $fail = 0 ] && echo ALL-PASS || echo FAILURES)"
exit $fail
