#!/bin/bash
set -u
W=/srv/qubes-lab/runs/EXP-U25-ver; B=$W/bin; L=$W/logs
echo "CHAIN a2 start $(date -u +%FT%TZ) host_boot_id=$(cat /proc/sys/kernel/random/boot_id)"
$B/d0bg.sh start u25vu-a2 vu10 $B/vu-10-arm4-patched-again.sh | tail -1
$B/d0bg.sh wait u25vu-a2 vu10 1500
$B/reboot-lab.sh u25vu-a2 > $L/u25vu-a2-reboot3.txt 2>&1; echo "CHAIN a2 reboot3 rc=$? $(tail -1 $L/u25vu-a2-reboot3.txt)"
$B/d0bg.sh start u25vu-a2 vu11 $B/vu-11-regress.sh | tail -1
$B/d0bg.sh wait u25vu-a2 vu11 2700
$B/d0bg.sh start u25vu-a2 vu09 $B/vu-09-a2.sh | tail -1
$B/d0bg.sh wait u25vu-a2 vu09 2700
echo "CHAIN_A2_DONE $(date -u +%FT%TZ)"
