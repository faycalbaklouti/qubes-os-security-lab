#!/bin/bash
B=/srv/qubes-lab/runs/XEN-KITS-PUBLIC
O=$B/runs-out/w2; mkdir -p $O
echo "WORKING: XEN-KITS-PUBLIC - wave2 e1b61f9f54f7 stock and prototype arms $(date -u +%FT%TZ) host=$(hostname -s) host_boot_id=$(cat /proc/sys/kernel/random/boot_id)" > $O/wave.log
$B/scripts/vpic_run2.sh vpic_stockn 22721 stock-debugn $O 6 > $O/vpic_stockn.out 2>&1 &
$B/scripts/vpic_run2.sh vpic_fixn 22722 vpic-debugn $O 8 > $O/vpic_fixn.out 2>&1 &
sleep 20
$B/scripts/far_run.sh far_stockn 22723 stock-debugn $O > $O/far_stockn.out 2>&1 &
$B/scripts/far_run.sh far_fixn 22724 stime2tsc-debugn $O > $O/far_fixn.out 2>&1 &
sleep 20
$B/scripts/ioreq_run.sh ioreq_fixn 22725 ioreq-debugn $O > $O/ioreq_fixn.out 2>&1 &
$B/scripts/time_uaf.sh time_stocky 22726 stock-debugy none $O 300 > $O/time_stocky.out 2>&1 &
$B/scripts/time_uaf.sh time_stockn 22727 stock-debugn none $O 300 > $O/time_stockn.out 2>&1 &
wait
echo "WAVE2_DONE $(date -u +%FT%TZ)" >> $O/wave.log
