
cd /srv/lanes/XV-008S/tmp/rev
for l in 0068 0069 0070 0071 0072 0073 0074 0075 0076 0077; do
  echo "=== XF44-$l"
  python3 /srv/lanes/xenwave/ledger_check.py X44-$l XF44-$l/LEDGER.tsv 2>&1 | tail -4
  echo "-- times: lines=$(grep -c . XF44-$l/LEDGER.times) first=$(head -1 XF44-$l/LEDGER.times) last=$(tail -1 XF44-$l/LEDGER.times)"
  echo "-- clean rows: $(grep -v '^#' XF44-$l/LEDGER.tsv | grep -v '^function' | awk -F'\t' '$7=="clean"' | wc -l) of $(grep -v '^#' XF44-$l/LEDGER.tsv | grep -v '^function' | grep -c .)"
  echo "-- sample3:"; grep -v '^#' XF44-$l/LEDGER.tsv | grep -v '^function' | awk -F'\t' '$7=="clean"' | shuf -n 3 --random-source=<(yes 008S) | cut -f1-3,7
  echo "-- sample6:"; grep -v '^#' XF44-$l/LEDGER.tsv | grep -v '^function' | awk -F'\t' '$7=="clean"' | shuf -n 6 --random-source=<(yes 008S) | cut -f1-3,7
done
