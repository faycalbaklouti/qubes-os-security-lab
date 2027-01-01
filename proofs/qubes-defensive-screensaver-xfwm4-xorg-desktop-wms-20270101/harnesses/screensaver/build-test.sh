#!/bin/sh
# Usage: build-test.sh <configured and built tree> <test.c> <output> <object to leave out>
# Compiles a harness against the objects of an already built xfce4-screensaver
# tree, with the flags of that tree. The harness includes the .c file of the
# unit under test, so that unit's own object is left out of the link, and so
# are the main program and the monitor, which the harnesses do not use.
tree=$1 test=$2 output=$3 leave_out=$4
here=$(cd "$(dirname "$0")" && pwd)
cd "$tree/src" || exit 2
cflags=$(make -s -f Makefile -f "$here/print.mk" print-cflags 2>/dev/null) || exit 2
libs=$(make -s -f Makefile -f "$here/print.mk" print-libs 2>/dev/null) || exit 2
objs=$(make -s -f Makefile -f "$here/print.mk" print-objects 2>/dev/null | tr ' ' '\n' \
    | grep -v -e '^xfce4-screensaver\.o$' -e '^gs-monitor\.o$' -e "^$leave_out\$" | tr '\n' ' ')
# shellcheck disable=SC2086
eval gcc -Wall -Wextra -Wno-unused-parameter $cflags -o "$output" "$test" $objs $libs
