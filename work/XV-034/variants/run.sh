#!/bin/bash
X=/srv/lanes/xenwave
OUT=/srv/lanes/XV-034/tmp/variants
export XENIDX_THREADS=4
while IFS=$'\t' read -r lid fn q1 q2; do
  {
    echo "### $lid similar $fn"; $X/venv/bin/python $X/xenidx.py similar "$fn" -k 10 2>&1
    echo "### $lid query r43: $q1"; $X/venv/bin/python $X/xenidx.py query --tree r43 "$q1" -k 10 2>&1
    echo "### $lid query r43: $q2"; $X/venv/bin/python $X/xenidx.py query --tree r43 "$q2" -k 10 2>&1
  } > "$OUT/$lid.txt"
  echo "$lid done $(date -u +%T)"
done < "$OUT/spec.tsv"
echo ALLDONE
