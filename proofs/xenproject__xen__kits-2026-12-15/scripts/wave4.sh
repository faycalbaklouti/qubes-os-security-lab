#!/bin/bash
B=/srv/qubes-lab/runs/XEN-KITS-PUBLIC
O=$B/runs-out/w4; mkdir -p $O
echo "WORKING: XEN-KITS-PUBLIC - wave4 vcpu-time prototype pinned $(date -u +%FT%TZ) host=$(hostname -s) host_boot_id=$(cat /proc/sys/kernel/random/boot_id)" > $O/wave.log
$B/scripts/time_uaf.sh time_fixy_pin 22741 vcpu-time-debugy 20,21 $O 400 > $O/time_fixy_pin.out 2>&1 &
$B/scripts/time_uaf.sh time_stocky_pin2 22742 stock-debugy 22,23 $O 400 > $O/time_stocky_pin2.out 2>&1 &
wait
echo "WAVE4_DONE $(date -u +%FT%TZ)" >> $O/wave.log
