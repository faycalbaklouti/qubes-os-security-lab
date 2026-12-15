#!/bin/bash
set -euo pipefail
W=/srv/qubes-lab/runs/EXP-U25-ver
BASE=/srv/e2e/u25vu/vm/u25vu.qcow2
[ -f "$BASE" ] || { echo "missing $BASE"; exit 1; }

for LAB in u25vu-a1 u25vu-a2; do
  VM=/srv/e2e/$LAB/vm
  mkdir -p "$VM"
  rm -f "$VM/$LAB.qcow2"
  qemu-img create -q -f qcow2 -b "$BASE" -F qcow2 "$VM/$LAB.qcow2"
done

LAB_SMP=6 LAB_MEM=12288 $W/bin/run-lab.sh u25vu-a1 > $W/logs/u25vu-a1-boot1.txt 2>&1 &
P1=$!
LAB_SMP=6 LAB_MEM=12288 $W/bin/run-lab.sh u25vu-a2 > $W/logs/u25vu-a2-boot1.txt 2>&1 &
P2=$!

RC1=0; wait $P1 || RC1=$?
RC2=0; wait $P2 || RC2=$?
echo "BOTH_U25VU_BOOTED a1_rc=$RC1 a2_rc=$RC2 date=$(date -u +%FT%TZ)"
tail -n 5 $W/logs/u25vu-a1-boot1.txt $W/logs/u25vu-a2-boot1.txt
