#!/bin/bash
B=/srv/qubes-lab/runs/XEN-KITS-PUBLIC
O=$B/runs-out/w3; mkdir -p $O
echo "WORKING: XEN-KITS-PUBLIC - wave3 vcpu-time pinned e1b61f9f54f7 $(date -u +%FT%TZ) host=$(hostname -s) host_boot_id=$(cat /proc/sys/kernel/random/boot_id)" > $O/wave.log
$B/scripts/time_uaf.sh time_stocky_pin 22731 stock-debugy 20,21 $O 400 > $O/time_stocky_pin.out 2>&1 &
$B/scripts/time_uaf.sh time_stockn_pin 22732 stock-debugn 22,23 $O 400 > $O/time_stockn_pin.out 2>&1 &
wait
echo "WAVE3_DONE $(date -u +%FT%TZ)" >> $O/wave.log
