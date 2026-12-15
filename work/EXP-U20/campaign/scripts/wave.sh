#!/bin/bash
# usage: wave.sh <wave-name> <seconds> <variant:target>...  (all jobs share cores 0-7)
D=/srv/qubes-lab/runs/completion-20261212/EXP-U20
W=$1 SECS=$2
shift 2
echo "== wave $W start $(date -u +%FT%TZ) secs=$SECS jobs=$*" >> "$D/logs/waves.log"
for vt in "$@"; do
  "$D/run-target.sh" "${vt%%:*}" "${vt#*:}" "$SECS" &
done
wait
echo "== wave $W end $(date -u +%FT%TZ)" >> "$D/logs/waves.log"
