#!/bin/sh
set -eu

if [ "$#" -ne 2 ]; then
    echo "Usage: $0 <staging|qubes> <base|fixA|fixB|fixB2|fixAB>" >&2
    exit 2
fi

TREE="$1"
VARIANT="$2"

W="/tmp/libxl-harness"
HARNESS="$W/tests/harness"
BUILD="$W/work/build-$TREE"
SRC_LIGHT="$W/work/src/$TREE-$VARIANT/tools/libs/light"
OUT="$W/out/$TREE-$VARIANT"
OBJDIR="$OUT/obj"

LIBXL="$OUT/libxenlight.a"
LIBTOOLLOG="$BUILD/tools/libs/toollog/libxentoollog.a"
LIBTOOLCORE="$BUILD/tools/libs/toolcore/libxentoolcore.a"

if [ ! -f "$LIBXL" ]; then
    echo "build.sh: missing $LIBXL" >&2
    exit 1
fi

mkdir -p "$OBJDIR"

SAN="-fsanitize=address,undefined -fno-sanitize-recover=undefined -fno-omit-frame-pointer"
CFLAGS="-g -O1 -std=gnu99 -D_GNU_SOURCE -Wall -Wextra -Werror $SAN"
CFLAGS="$CFLAGS -D__XEN_INTERFACE_VERSION__=__XEN_LATEST_INTERFACE_VERSION__"
CFLAGS="$CFLAGS -D__XEN_TOOLS__ -D_LARGEFILE_SOURCE -D_LARGEFILE64_SOURCE -DCONFIG_PCI_SUPP_LEGACY_IRQ"
CFLAGS="$CFLAGS -include $BUILD/tools/config.h"
CFLAGS="$CFLAGS -isystem $SRC_LIGHT -isystem $BUILD/tools/libs/light -isystem $BUILD/tools/include -isystem /usr/include/libnl3"
CFLAGS="$CFLAGS -I$HARNESS"

for src in h_time h_osevent h_loop h_xc h_xs h_sys h_qmp h_main; do
    gcc $CFLAGS -c "$HARNESS/$src.c" -o "$OBJDIR/$src.o"
done

JSON_LIB="-lyajl"
if grep -q '^#define HAVE_LIBJSONC 1' "$BUILD/tools/config.h" 2>/dev/null; then
    JSON_LIB="-ljson-c"
fi
EXTRA_LIBS="$JSON_LIB -luuid -lutil -lnl-3 -lnl-route-3 -lz -lpthread -lm"

sh "$HARNESS/gen-stubs.sh" "$TREE" "$VARIANT" "$OBJDIR" $EXTRA_LIBS

STUB_C="$HARNESS/stubs-$TREE.c"
STUB_O="$OBJDIR/stubs-$TREE.o"
gcc -g -O1 -Wall -Wextra -Werror $SAN -c "$STUB_C" -o "$STUB_O"

WRAPS="-Wl,--wrap=fopen,--wrap=open,--wrap=opendir,--wrap=lstat,--wrap=access,--wrap=gettimeofday,--wrap=usleep,--wrap=libxl__ev_child_kill_deregister"
HARNESS_OBJS="$OBJDIR/h_time.o $OBJDIR/h_osevent.o $OBJDIR/h_loop.o $OBJDIR/h_xc.o $OBJDIR/h_xs.o $OBJDIR/h_sys.o $OBJDIR/h_qmp.o $OBJDIR/h_main.o"

gcc -g -O1 $SAN $WRAPS \
    $HARNESS_OBJS "$LIBXL" "$STUB_O" "$LIBTOOLLOG" "$LIBTOOLCORE" \
    $EXTRA_LIBS -o "$OUT/h-test"

echo "build.sh: built $OUT/h-test"
