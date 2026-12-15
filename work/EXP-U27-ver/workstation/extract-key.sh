#!/bin/bash
cd /srv/qubes-lab/runs/completion-20261212/EXP-U27-ver/raw
for r in aws3/out/f1-s3-stock-1 e2e1/out/f1-s3-patched2 e2e1/out/f1-s3-reverted; do
  echo "################ $r"
  echo "--- endA endB: $(cat $r/endA) $(cat $r/endB)"
  echo "--- tick.log"; cat $r/tick.log
  echo "--- fwlistwatch.log"; cut -c1-200 $r/fwlistwatch.log
  echo "--- qdbwatch.log"; cut -c1-200 $r/qdbwatch.log
  echo "--- nftwatch.log"; cut -c1-200 $r/nftwatch.log
  echo "--- events.log"; cut -c1-200 $r/events.log
  echo "--- journal-suspend"; cut -c1-150 $r/journal-suspend.txt | grep -E "Performing|returned" 
  [ -f $r/journal-qubesd-firewall.txt ] && { echo "--- qubesd firewall lines"; cut -c1-220 $r/journal-qubesd-firewall.txt | tail -n 3; }
  [ -f $r/workaround.txt ] && { echo "--- workaround"; cat $r/workaround.txt; echo "--- qubesdb after workaround"; cat $r/qubesdb-fw-after-workaround.txt; }
done
