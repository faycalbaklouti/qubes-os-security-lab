#!/bin/bash
# Runs every pass, retrying a pass if qubesd was restarted by another lane during it.
# usage: runall.sh <kernel-dir> <label-prefix> <boots> [reload]
cd /root/e2e/MF241; . ./probes.env
K=$1 P=$2 N=$3 R=${4:-}
waitq(){ until qvm-ls --raw-list >/dev/null 2>&1; do sleep 5; done; }
ok(){ ! grep -q -e Traceback -e "^Error" -e "START FAILED" "$1" && grep -q "^--- packets from the firewall" "$1"; }
for b in $(seq 1 $N); do
  for t in 1 2 3 4 5 6; do
    waitq; ./case.sh "$K" "$P-boot$b" - 0 $PROBES_C > /dev/null 2>&1
    ok out/$P-boot$b/run.txt && break
    echo "$(date -u +%T) $P-boot$b attempt $t failed, retrying" >> out/retries.log
  done
done
if [ -n "$R" ]; then
  for t in 1 2 3 4 5 6; do
    waitq; ./reload.sh "$P-boot$N" > /dev/null 2>&1
    ! grep -q -e Traceback -e "^Error" out/$P-boot$N/reload.txt && break
    echo "$(date -u +%T) reload attempt $t failed, retrying" >> out/retries.log
  done
fi
echo "done $P $(date -u +%T)" >> out/runall.status
