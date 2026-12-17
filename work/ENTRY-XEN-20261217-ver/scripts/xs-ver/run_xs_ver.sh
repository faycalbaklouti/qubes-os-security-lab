#!/bin/bash
set -euo pipefail
mkdir -p /srv/lanes/ENTRY-XEN-20261217-ver/scratch/xs-ver /srv/lanes/ENTRY-XEN-20261217-ver/scratch/logs
sed 's/harness_run_r43/ver_run_r43/g' /srv/lanes/ENTRY-XEN-20261217/scratch/xs-test/stubs_r43.c > /srv/lanes/ENTRY-XEN-20261217-ver/scratch/xs-ver/stubs_r43.c
sed 's/harness_run_r44/ver_run_r44/g' /srv/lanes/ENTRY-XEN-20261217/scratch/xs-test/stubs_r44.c > /srv/lanes/ENTRY-XEN-20261217-ver/scratch/xs-ver/stubs_r44.c

for ver in r43 r44; do
  T="/srv/lanes/ENTRY-XEN-20261217/scratch/src/$ver"
  W="/srv/lanes/ENTRY-XEN-20261217-ver/scratch/xs-ver/obj_$ver"
  rm -rf "$W" && mkdir -p "$W/inc"
  ln -s "$T/xen/include/public" "$W/inc/xen"
  cat > "$W/config.h" <<'EOC'
#define INCLUDE_ENDIAN_H <endian.h>
#define XEN_LIB_DIR "/tmp/xs-entryxenver-lib"
#define XEN_RUN_STORED "/tmp/xs-entryxenver-run"
#define XEN_RUN_DIR "/tmp/xs-entryxenver-run"
#define XENSTORED_ROOTDIR "/tmp/xs-entryxenver-run"
EOC
  CF="-g -O1 -std=gnu11 -Wall -Wno-unused-but-set-variable -Wno-unused-function -fsanitize=address,undefined -fno-omit-frame-pointer -include $W/config.h -D__XEN_TOOLS__ -I$T/tools/xenstored -I$T/tools/include -I$W/inc"
  (
    cd "$W"
    for f in watch domain transaction control lu talloc utils hashtable; do
      gcc $CF -c "$T/tools/xenstored/$f.c" -o "$f.o"
    done
    gcc $CF -c "/srv/lanes/ENTRY-XEN-20261217-ver/scratch/xs-ver/ver_$ver.c" -o core.o
    gcc $CF -c "/srv/lanes/ENTRY-XEN-20261217-ver/scratch/xs-ver/stubs_$ver.c" -o stubs.o
    gcc -fsanitize=address,undefined *.o -o "/srv/lanes/ENTRY-XEN-20261217-ver/scratch/xs-ver/ver_$ver"
  )
done

export ASAN_OPTIONS=detect_leaks=0:abort_on_error=0
export UBSAN_OPTIONS=print_stacktrace=0

echo "=== VERIFIER HARNESS RUN 1: R4.3 ==="
/srv/lanes/ENTRY-XEN-20261217-ver/scratch/xs-ver/ver_r43 > /srv/lanes/ENTRY-XEN-20261217-ver/scratch/logs/xs-ver-r43.log 2>&1
cat /srv/lanes/ENTRY-XEN-20261217-ver/scratch/logs/xs-ver-r43.log

echo "=== VERIFIER HARNESS RUN 2: R4.4 (depth=1 + plain watch + runtime chmod n0 mitigation) ==="
/srv/lanes/ENTRY-XEN-20261217-ver/scratch/xs-ver/ver_r44 watches > /srv/lanes/ENTRY-XEN-20261217-ver/scratch/logs/xs-ver-r44-watches.log 2>&1
cat /srv/lanes/ENTRY-XEN-20261217-ver/scratch/logs/xs-ver-r44-watches.log

echo "=== VERIFIER HARNESS RUN 3: R4.4 (domid_any socket NULL deref duplicate check) ==="
set +e
/srv/lanes/ENTRY-XEN-20261217-ver/scratch/xs-ver/ver_r44 domid_any_segv > /srv/lanes/ENTRY-XEN-20261217-ver/scratch/logs/xs-ver-r44-domid-any.log 2>&1
rc=$?
set -e
echo "exit_code=$rc" >> /srv/lanes/ENTRY-XEN-20261217-ver/scratch/logs/xs-ver-r44-domid-any.log
tail -n 22 /srv/lanes/ENTRY-XEN-20261217-ver/scratch/logs/xs-ver-r44-domid-any.log
rm -rf /tmp/xs-entryxenver-lib /tmp/xs-entryxenver-run
