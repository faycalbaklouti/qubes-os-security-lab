#!/bin/bash
# gui-fuzz: one qubes-guid fuzz worker (inside its own container).
# usage: run-guid-worker2.sh <id> <tag> <deadline-epoch> <slice-seconds> <variant> [variant...]
# environment: U22_CORPUS (corpus name, default tag), U22_BUILD_KIND (r43|main, default tag), U22_WM
ID=$1; TAG=$2; DEADLINE=$3; SLICE=$4; shift 4
VARIANTS=("$@")
. /work/harness/worker-common.sh
CT=${U22_CORPUS:-$TAG}
export U22_BUILD=${U22_BUILD_KIND:-$TAG} U22_LEAK_LOG=/out/logs/leaks-$TAG-$ID.log
mkdir -p /out/corpus-$CT
n=0
while [ $(date +%s) -lt $DEADLINE ]; do
  VAR=${VARIANTS[$((n % ${#VARIANTS[@]}))]}; n=$((n + 1))
  set_variant $VAR
  start_x
  left=$((DEADLINE - $(date +%s))); [ $left -lt 5 ] && { stop_x; break; }
  t=$SLICE; [ $left -lt $t ] && t=$left
  echo "$(date -u +%FT%TZ) start id=$ID tag=$TAG variant=$VAR slice=$t wm=${U22_WM:-0}" >> /out/logs/worker-$ID.events
  /work/build/$TAG/guid_fuzz /out/corpus-$CT /work/seeds -max_len=12000 -timeout=10 -rss_limit_mb=6000 \
     -detect_leaks=0 -max_total_time=$t -close_fd_mask=3 -reload=1 -print_final_stats=1 \
     -artifact_prefix=/out/crashes/$TAG-$VAR-$ID- >> /out/logs/fuzz-$TAG-$ID.log 2>&1
  rc=$?
  echo "$(date -u +%FT%TZ) end id=$ID tag=$TAG variant=$VAR rc=$rc" >> /out/logs/worker-$ID.events
  stop_x
done
echo "$(date -u +%FT%TZ) worker $ID done" >> /out/logs/worker-$ID.events
