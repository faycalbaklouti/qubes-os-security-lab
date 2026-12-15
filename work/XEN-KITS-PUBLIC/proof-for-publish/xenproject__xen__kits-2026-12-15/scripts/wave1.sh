#!/bin/bash
B=/srv/qubes-lab/runs/XEN-KITS-PUBLIC
O=$B/runs-out/w1; mkdir -p $O
echo "WORKING: XEN-KITS-PUBLIC - wave1 stock release e1b61f9f54f7 $(date -u +%FT%TZ)" > $O/wave.log
$B/scripts/sshot_run.sh  sshot_pv_stockn 22711 stock-debugn pv64 $O > $O/sshot_pv_stockn.out 2>&1 &
$B/scripts/vpic_stock.sh vpic_stockn     22712 stock-debugn none $O 4 > $O/vpic_stockn.out 2>&1 &
$B/scripts/ioreq_run.sh  ioreq_stockn    22713 stock-debugn $O > $O/ioreq_stockn.out 2>&1 &
wait
echo "WAVE1_DONE $(date -u +%FT%TZ)" >> $O/wave.log
