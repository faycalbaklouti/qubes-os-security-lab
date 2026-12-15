#!/bin/bash
# usage: wave.sh <wave-name> <build:target:seconds:cpu>...
U=${EXPU47_ROOT:-/srv/e2e/u47}
W=$1
shift
mkdir -p "$U/logs"
echo "== wave $W start $(date -u +%FT%TZ) host=$(hostname) boot_id=$(cat /proc/sys/kernel/random/boot_id) load=$(cut -d' ' -f1-3 /proc/loadavg) jobs=$*" >> "$U/logs/waves.log"
for j in "$@"; do
  IFS=: read -r b t s c <<< "$j"
  "$U/harness/run-target.sh" "$b" "$t" "$s" "$c" &
done
wait
echo "== wave $W end $(date -u +%FT%TZ) load=$(cut -d' ' -f1-3 /proc/loadavg)" >> "$U/logs/waves.log"
