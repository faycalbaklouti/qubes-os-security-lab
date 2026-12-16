#!/bin/bash
# gui-fuzz: build the qubes-guid fuzz target.  usage: build-guid.sh <src-dir> <tag> <protocol-include-dir>
set -e
SRC=$1; TAG=$2; PROTO_INC=$3
H=/work/harness
OUT=/work/build/$TAG
mkdir -p $OUT/obj
CC=clang
# nonnull-attribute is off: write_data(vchan, NULL, 0) reaches memcpy(dst, NULL, 0) in double_buffer_append()
# on every main-loop pass (double-buffer.c:82); it copies nothing and is recorded as a note, not a finding
SAN="-fsanitize=address,undefined,float-divide-by-zero -fno-sanitize=nonnull-attribute -fno-sanitize-recover=undefined,float-divide-by-zero"
BASE="-g -O1 -fno-omit-frame-pointer -D_GNU_SOURCE -fno-strict-aliasing -fno-delete-null-pointer-checks -ftrivial-auto-var-init=pattern -Wall -Wno-unused-function -Wno-c23-extensions"
PK="x11 x11-xcb xcb xcb-shm xcb-aux glib-2.0 gobject-2.0 vchan libpng libnotify libconfig"
INC="-I$PROTO_INC -I$SRC/include -I$H $(pkg-config --cflags $PK)"
for f in gui-daemon/trayicon.c gui-daemon/png.c gui-common/txrx-vchan.c gui-common/error.c common/list.c; do
  $CC $BASE $SAN -fsanitize=fuzzer-no-link $INC -include $H/u22_redirect.h -c $SRC/$f -o $OUT/obj/$(basename $f .c).o
done
$CC $BASE $SAN -fsanitize=fuzzer-no-link $INC -DU22_NO_ALLOC_TRACK -include $H/u22_redirect.h -c $SRC/gui-common/double-buffer.c -o $OUT/obj/double-buffer.o
$CC $BASE $SAN -fsanitize=fuzzer-no-link $INC -iquote $SRC/gui-daemon -include $H/u22_redirect.h -c $H/guid_glue.c -o $OUT/obj/guid_glue.o
for f in u22_rt.c guid_drv.c guid_mut.c; do
  $CC $BASE $SAN $INC -c $H/$f -o $OUT/obj/$(basename $f .c).o
done
$CC $BASE $SAN -fsanitize=fuzzer -o $OUT/guid_fuzz $OUT/obj/*.o $(pkg-config --libs $PK) -lXtst -lqubes-pure -lm
[ -f /work/build/stubxen.so ] || gcc -O1 -shared -fPIC -o /work/build/stubxen.so $H/stubxen.c
ls -la $OUT/guid_fuzz /work/build/stubxen.so
