#!/bin/bash
# dom0: N back-to-back trials of synth-trial.sh with the same settings.
# usage: synth-batch.sh KERNEL N SECONDS CAP_PERCENT POOL LEAD_MS DELAY_MS LOGPREFIX
set -u
K=$1 N=$2 DUR=$3 CAP=$4 POOL=$5 LEAD=$6 DELAY=$7 PREFIX=$8
for i in $(seq 1 "$N"); do
    bash /root/gnttab-test/synth-trial.sh "$K" "$DUR" "$CAP" "$POOL" "$LEAD" "$DELAY" "$PREFIX-$i"
    echo "trial $i kernel=$K $(grep -h '^end cycles' "$PREFIX-$i/victim.log") $(grep -h 'gnttab WARN lines' "$PREFIX-$i/run.log")"
done
echo BATCH_DONE
