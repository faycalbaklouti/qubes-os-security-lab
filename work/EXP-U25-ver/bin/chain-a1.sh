#!/bin/bash
set -u
W=/srv/qubes-lab/runs/EXP-U25-ver; B=$W/bin; L=$W/logs
echo "CHAIN a1 start $(date -u +%FT%TZ) host_boot_id=$(cat /proc/sys/kernel/random/boot_id)"
$B/reboot-lab.sh u25vu-a1 > $L/u25vu-a1-reboot3.txt 2>&1; echo "CHAIN a1 reboot3 rc=$? $(tail -1 $L/u25vu-a1-reboot3.txt)"
$B/d0bg.sh start u25vu-a1 vu08 $B/vu-08-stock-normal-use.sh | tail -1
$B/d0bg.sh wait u25vu-a1 vu08 2700
$B/reboot-lab.sh u25vu-a1 > $L/u25vu-a1-reboot4.txt 2>&1; echo "CHAIN a1 reboot4 rc=$? $(tail -1 $L/u25vu-a1-reboot4.txt)"
$B/d0bg.sh start u25vu-a1 vu09 $B/vu-09-a1.sh | tail -1
$B/d0bg.sh wait u25vu-a1 vu09 2700
echo "CHAIN_A1_DONE $(date -u +%FT%TZ)"
