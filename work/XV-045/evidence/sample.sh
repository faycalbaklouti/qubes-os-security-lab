#!/bin/bash
cd /srv/lanes/XV-045/scratch/lanes
for l in XF44-0344 XF44-0345 XF44-0346 XF44-0348 XF44-0349 XF44-0350 XF44-0351 XF44-0352 XF44-0353 XF44-0354; do
  awk -F'\t' '!/^function\t/ && !/^#/ && NF>=8 && $7=="clean"' $l/LEDGER.tsv > /srv/lanes/XV-045/scratch/sample-$l-clean.tsv
  awk -F'\t' '!/^function\t/ && !/^#/ && NF>=8 && $7=="unreachable"' $l/LEDGER.tsv > /srv/lanes/XV-045/scratch/sample-$l-unreach.tsv
  nc=$(wc -l < /srv/lanes/XV-045/scratch/sample-$l-clean.tsv); nu=$(wc -l < /srv/lanes/XV-045/scratch/sample-$l-unreach.tsv)
  shuf -n 3 --random-source=<(yes 045) /srv/lanes/XV-045/scratch/sample-$l-clean.tsv > /srv/lanes/XV-045/scratch/pick-$l-step3.tsv
  grep -v -x -F -f /srv/lanes/XV-045/scratch/pick-$l-step3.tsv /srv/lanes/XV-045/scratch/sample-$l-clean.tsv > /srv/lanes/XV-045/scratch/rest-$l.tsv 2>/dev/null || true
  [ -s /srv/lanes/XV-045/scratch/pick-$l-step3.tsv ] || : > /srv/lanes/XV-045/scratch/rest-$l.tsv
  shuf -n 3 --random-source=<(yes 045) /srv/lanes/XV-045/scratch/rest-$l.tsv > /srv/lanes/XV-045/scratch/pick-$l-step4.tsv
  picked=$(( $(wc -l < /srv/lanes/XV-045/scratch/pick-$l-step3.tsv) + $(wc -l < /srv/lanes/XV-045/scratch/pick-$l-step4.tsv) ))
  need=$(( 3 - picked )); [ $need -lt 0 ] && need=0
  shuf -n $need --random-source=<(yes 045) /srv/lanes/XV-045/scratch/sample-$l-unreach.tsv > /srv/lanes/XV-045/scratch/pick-$l-extra.tsv
  echo "== $l clean=$nc unreachable=$nu"
  for k in step3 step4 extra; do awk -F'\t' -v k=$k '{print "  " k ": " $1 " (" $2 "-" $3 ") verdict=" $7}' /srv/lanes/XV-045/scratch/pick-$l-$k.tsv; done
done
