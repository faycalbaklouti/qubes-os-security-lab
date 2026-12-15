#!/bin/bash
set -u
BIN="$1"
NAME="$2"
SECS="$3"
FORKS="$4"
DRV="$5"
DIR="/srv/lanes/EXP-U35/fz/runs/$NAME"
mkdir -p "$DIR/corpus" "$DIR/artifacts" "/srv/lanes/EXP-U35/tmp"
for s in /srv/lanes/EXP-U35/fz/drm/seeds/*; do
  [ -f "$s" ] && cp -n "$s" "$DIR/corpus/"
done
{
  echo "WORKING: EXP-U35 - fuzz $NAME"
  echo "host=$(hostname) boot_id=$(cat /proc/sys/kernel/random/boot_id) ksm_run=$(cat /sys/kernel/mm/ksm/run 2>/dev/null) start=$(date -u +%FT%TZ)"
  echo "binary=$BIN driver=$DRV forks=$FORKS max_total_time=$SECS sha256=$(sha256sum "$BIN" | cut -c1-16)"
} > "$DIR/meta.txt"
TMPDIR="/srv/lanes/EXP-U35/tmp" ASAN_OPTIONS="detect_leaks=0:allocator_may_return_null=1" UBSAN_OPTIONS="print_stacktrace=1:halt_on_error=1" FUZZ_DRM_DRIVER="$DRV" \
  nice -n 10 "$BIN" "$DIR/corpus" \
  -fork="$FORKS" -ignore_crashes=1 -ignore_timeouts=1 -ignore_ooms=1 \
  -timeout=5 -rss_limit_mb=1024 -max_len=2048 \
  -artifact_prefix="$DIR/artifacts/" \
  -max_total_time="$SECS" -print_final_stats=1 > "$DIR/fuzz.log" 2>&1
rc=$?
echo "end=$(date -u +%FT%TZ) rc=$rc" >> "$DIR/meta.txt"
exit 0
