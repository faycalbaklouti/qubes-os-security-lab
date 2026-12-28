#!/bin/sh
# prep-tree.sh <build-tree>
#
# Configure a copy of a Xen tree so that every runtime path used by libxl
# (run dir, lib dir, lock dir) lives below $W/work/sandbox, then build the
# libraries libxenlight links against.  Nothing outside $W is touched.
#
# usage: prep-tree.sh /path/to/work/build-staging
set -eu
TREE=$(cd "$1" && pwd)
W=/tmp/libxl-harness
SBX=$W/work/sandbox
mkdir -p "$SBX/run" "$SBX/var/lib/xen" "$SBX/var/lock" "$SBX/var/log/xen"

cd "$TREE/tools"
./configure --localstatedir="$SBX/var" --with-rundir="$SBX/run" \
    --disable-ocamltools --disable-golang --disable-pygrub --disable-pvshim \
    --disable-monitors --disable-xsmpolicy --disable-seabios --disable-rpath \
    >"$W/work/configure-$(basename "$TREE").log" 2>&1
cd "$TREE"
make -C tools/include >"$W/work/include-$(basename "$TREE").log" 2>&1
# libxenstat trips -Werror on some GCC versions and libxl does not need it.
make -k -C tools/libs -j16 >"$W/work/libs-$(basename "$TREE").log" 2>&1 || true
make -C tools/libs/light -j16 >"$W/work/light-$(basename "$TREE").log" 2>&1
for l in toolcore toollog call evtchn gnttab foreignmemory devicemodel ctrl guest store hypfs light; do
    ls "tools/libs/$l"/libxen*.a >/dev/null
done
echo "prep-tree: $TREE ready"
