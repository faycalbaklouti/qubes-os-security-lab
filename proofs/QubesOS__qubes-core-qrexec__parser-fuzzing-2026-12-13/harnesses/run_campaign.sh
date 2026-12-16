#!/bin/bash
# qrexec-fuzz campaign launcher: run_campaign.sh NAME CORE SECONDS BINARY MAXLEN SEEDDIR [extra libFuzzer flags...]
set -eu
name=$1 core=$2 secs=$3 bin=$4 maxlen=$5 seeds=$6
shift 6
C=/srv/audit/qrexec-fuzz/work/camp
mkdir -p "$C/corpus/$name" "$C/crashes/$name" "$C/logs"
log="$C/logs/$name.log"
{
  echo "# qrexec-fuzz campaign $name host=$(hostname) boot_id=$(cat /proc/sys/kernel/random/boot_id)"
  echo "# start=$(date -u +%FT%TZ) core=$core secs=$secs bin=$bin sha256=$(sha256sum "$bin" | cut -d' ' -f1)"
  echo "# flags: -fork=1 -ignore_crashes=1 -ignore_timeouts=1 -ignore_ooms=1 -max_len=$maxlen -timeout=20 -rss_limit_mb=4096 $*"
} > "$log"
cd "$C/crashes/$name"
setsid nohup taskset -c "$core" "$bin" -fork=1 -ignore_crashes=1 -ignore_timeouts=1 -ignore_ooms=1 \
  -max_total_time="$secs" -max_len="$maxlen" -timeout=20 -rss_limit_mb=4096 -print_final_stats=1 \
  -artifact_prefix="$C/crashes/$name/" "$@" "$C/corpus/$name" "$seeds" >> "$log" 2>&1 < /dev/null &
echo "$name pid=$! core=$core"
