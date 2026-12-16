#!/bin/bash
# gui-fuzz: build the gui-agent fuzz target.  usage: build-agent.sh <src-dir> <tag> <protocol-include-dir>
set -e
SRC=$1; TAG=$2; PROTO_INC=$3
H=/work/harness
OUT=/work/build/$TAG
mkdir -p $OUT/obj
CC=clang
SAN="-fsanitize=address,undefined,float-divide-by-zero -fno-sanitize=nonnull-attribute -fno-sanitize-recover=undefined,float-divide-by-zero"
BASE="-g -O1 -fno-omit-frame-pointer -D_GNU_SOURCE -fno-strict-aliasing -ftrivial-auto-var-init=pattern -Wall -Wno-unused-function -Wno-c23-extensions -DU22_AGENT"
PK="x11 xdamage xcomposite xcursor xfixes glib-2.0 gobject-2.0 vchan libpng"
INC="-I$PROTO_INC -I$SRC/include -I$H $(pkg-config --cflags $PK)"
DEFS=""
grep -q supported_cursors $SRC/gui-agent/vmside.c && DEFS="$DEFS -DU22_AGENT_HAS_CURSORS"
grep -q incr_send_data $SRC/gui-agent/vmside.c && DEFS="$DEFS -DU22_AGENT_HAS_IMAGE"
grep -q get_xconf_and_run_x $SRC/gui-agent/vmside.c && DEFS="$DEFS -DU22_AGENT_XCONF_SEPARATE"
FILES="gui-agent/txrx-vchan.c gui-agent/error.c gui-agent/list.c gui-agent/encoding.c"
[ -f $SRC/gui-agent/clipboard-png.c ] && FILES="$FILES gui-agent/clipboard-png.c"
for f in $FILES; do
  $CC $BASE $SAN -fsanitize=fuzzer-no-link $INC -include $H/u22_redirect_agent.h -c $SRC/$f -o $OUT/obj/$(basename $f .c).o
done
$CC $BASE $SAN -fsanitize-ignorelist=$H/ubsan-ignore-agent.txt -fsanitize=fuzzer-no-link $INC $DEFS -iquote $SRC/gui-agent -include $H/u22_redirect_agent.h -c $H/agent_glue.c -o $OUT/obj/agent_glue.o
for f in u22_rt.c agent_drv.c guid_mut.c; do
  $CC $BASE $SAN $INC -c $H/$f -o $OUT/obj/$(basename $f .c).o
done
$CC $BASE $SAN -fsanitize=fuzzer -o $OUT/agent_fuzz $OUT/obj/*.o $(pkg-config --libs $PK) -lunistring -lm
echo "built $OUT/agent_fuzz defs:$DEFS"
