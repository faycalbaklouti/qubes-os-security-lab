#!/bin/sh
# Compile the real gui-daemon/xside.c from a qubes-gui-daemon checkout with
# the project's own Makefile flags (-O2 -Wall -Wextra -Werror; linking is
# not needed here) and print the machine code generated for the MSG_MAP
# write in process_xevent_mapnotify() (xside.c lines 2823-2827, inlined into
# process_xevent_core). map_info is the 8-byte buffer passed in %rcx.
# usage: build_and_disasm.sh <gui-daemon checkout> <qubes-gui-common checkout> <sysroot>
set -eu
src=$1 gc=$2 sysroot=$3
cd "$src/gui-daemon"
rm -f xside.o
PKG_CONFIG_PATH=$sysroot/usr/lib64/pkgconfig \
make -s BACKEND_VMM=xen \
    CFLAGS="-I$gc/include -I$sysroot/usr/include" xside.o 2>&1 |
    grep -v -e 'vchan' -e 'PKG_CONFIG_PATH' || true
test -f xside.o
echo "compiled xside.o at $(git -C "$src" rev-parse --short HEAD) with -Werror: $(gcc --version | head -1)"
sed -n '2821,2827p' xside.c
echo "--- generated code"
objdump -dl --no-show-raw-insn xside.o |
    sed "s#$src/##" |
    awk '/xside.c:282[3-7]$/ {on=1} /xside.c:2828$/ {if (on) exit} on'
