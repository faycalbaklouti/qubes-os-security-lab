#!/bin/bash
# usage: build.sh <xen-tree> <outbin>
set -e
T=$(realpath "$1"); OUT=$(realpath -m "$2"); H=$(dirname "$(realpath "$0")")
W=$(mktemp -d "$H/obj.XXXX")
mkdir -p "$W/inc"
ln -s "$T/xen/include/public" "$W/inc/xen"
cat > "$W/config.h" <<'EOF'
#define INCLUDE_ENDIAN_H <endian.h>
#define XEN_LIB_DIR "/tmp/xs-harness-lib"
#define XEN_RUN_STORED "/tmp/xs-harness-run"
#define XEN_RUN_DIR "/tmp/xs-harness-run"
#define XENSTORED_ROOTDIR "/tmp/xs-harness-run"
EOF
CF="-g -O1 -std=gnu11 -Wall -Werror -Wno-unused-but-set-variable -Wno-unused-function -fsanitize=address,undefined -fno-omit-frame-pointer \
 -include $W/config.h -D__XEN_TOOLS__ -DNO_SOCKETS \
 -I$T/tools/xenstored -I$T/tools/include -I$W/inc"
cd "$W"
for f in watch domain transaction control lu talloc utils hashtable; do
  extra=""; [ $f = core ] && extra="-Dmain=xenstored_main"
  gcc $CF $extra -c "$T/tools/xenstored/$f.c" -o $f.o
done
gcc $CF -Dmain=xenstored_main -c "$H/core_wrap.c" -o core.o
gcc $CF -c "$H/stubs.c" -o stubs.o
gcc $CF -c "$H/test.c" -o test.o
gcc -fsanitize=address,undefined *.o -o "$OUT"
cd "$H"; rm -rf "$W"
echo "built $OUT from $(git -C "$T" log -1 --format='%h %s')"
