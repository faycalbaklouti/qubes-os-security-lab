#!/bin/bash
set -e
BASE=$(pwd)
for ver in r44 r43; do
  T="$BASE/scratch/src/$ver"
  W="$BASE/scratch/xs-test/obj_$ver"
  rm -rf "$W" && mkdir -p "$W/inc"
  ln -s "$T/xen/include/public" "$W/inc/xen"
  cat > "$W/config.h" <<'EOF'
#define INCLUDE_ENDIAN_H <endian.h>
#define XEN_LIB_DIR "/tmp/xs-entryxen-lib"
#define XEN_RUN_STORED "/tmp/xs-entryxen-run"
#define XEN_RUN_DIR "/tmp/xs-entryxen-run"
#define XENSTORED_ROOTDIR "/tmp/xs-entryxen-run"
EOF
  CF="-g -O1 -std=gnu11 -Wall -Wno-unused-but-set-variable -Wno-unused-function -fsanitize=address,undefined -fno-omit-frame-pointer -include $W/config.h -D__XEN_TOOLS__ -I$T/tools/xenstored -I$T/tools/include -I$W/inc"
  (
    cd "$W"
    for f in watch domain transaction control lu talloc utils hashtable; do
      gcc $CF -c "$T/tools/xenstored/$f.c" -o "$f.o"
    done
    gcc $CF -c "$BASE/scratch/xs-test/core_wrap_$ver.c" -o core.o
    gcc $CF -c "$BASE/scratch/xs-test/stubs_$ver.c" -o stubs.o
    gcc -fsanitize=address,undefined *.o -o "$BASE/scratch/xs-test/xs_$ver"
  )
  echo "BUILT xs_$ver"
done

export ASAN_OPTIONS=detect_leaks=0:abort_on_error=0
export UBSAN_OPTIONS=print_stacktrace=0

echo "=== RUN 1: R4.3 @releaseDomain watch from unprivileged dom10 ==="
"$BASE/scratch/xs-test/xs_r43" > "$BASE/scratch/logs/xs-r43-releaseDomain.log" 2>&1 || true
cat "$BASE/scratch/logs/xs-r43-releaseDomain.log"

echo "=== RUN 2: R4.4 @releaseDomain watch (depth=1) from unprivileged dom10 ==="
"$BASE/scratch/xs-test/xs_r44" release > "$BASE/scratch/logs/xs-r44-releaseDomain.log" 2>&1 || true
cat "$BASE/scratch/logs/xs-r44-releaseDomain.log"

echo "=== RUN 3: R4.4 XS_SET_PERMS with DOMID_ANY from dom0 socket conn ==="
set +e
"$BASE/scratch/xs-test/xs_r44" domid_any > "$BASE/scratch/logs/xs-r44-domid-any-segv.log" 2>&1
rc=$?
set -e
echo "exit_code=$rc" >> "$BASE/scratch/logs/xs-r44-domid-any-segv.log"
cat "$BASE/scratch/logs/xs-r44-domid-any-segv.log"
