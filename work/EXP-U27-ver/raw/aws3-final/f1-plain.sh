#!/bin/bash
# EXP-U27-ver: no-suspend run of the temporary-rule test. usage: f1-plain.sh NAME TA TB
set -u
NAME=$1; W=/srv/qubes-lab/runs/EXP-U27-ver; OUT=$W/out/$NAME; mkdir -p $OUT; D0=/srv/e2e/u27v/d0
CALL="bash /root/completion-20261212/EXP-U27-ver/tools/call.sh"
exec >> $OUT/L0.log 2>&1
echo "== $(date -u +%FT%T.%3NZ) L0 $(hostname) boot_id $(cat /proc/sys/kernel/random/boot_id) KSM run=$(cat /sys/kernel/mm/ksm/run) (nested lab, KSM on at L0) test=$NAME (no suspend) TA=$2 TB=$3"
timeout 900 $D0 "$CALL f1_plain $NAME $2 $3" < /dev/null
timeout 300 $D0 "tar -C /root/completion-20261212/EXP-U27-ver/runs -cf - $NAME" < /dev/null | tar -C $W/out -xf -
echo "$(date -u +%FT%T.%3NZ) L0: DONE $NAME; files: $(ls $OUT | wc -l)"
