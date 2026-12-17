#!/bin/bash
set -u
V=/srv/qubes-lab/runs/completion-20261212/EXP-U67-ver
exec >> $V/logs/07-xsa552-dups-n01.log 2>&1
echo; echo "######## XSA-552 patch files named in the advisory (second attempt)"
cd $V/logs/xsa552
rm -f xsa552-4.19-1.patch xsa552-4.19-2.patch xsa552.meta
grep -n -E "xsa552[-/][^ ]*" advisory-552.txt | head -20
for f in $(grep -o -E "xsa552[-/][A-Za-z0-9._/-]*\.patch" advisory-552.txt | sort -u); do
  curl -fsS -o $(basename $f) https://xenbits.xen.org/xsa/$f && echo "fetched $f $(sha256sum $(basename $f) | cut -c1-64)" || echo "fetch failed $f"
done
for q in 0513-xsa552-4.19-1.patch 0514-xsa552-4.19-2.patch; do
  for x in $(ls *.patch 2>/dev/null); do cmp -s $x $V/src/vmm-r43/$q && echo "$q == xenbits $x byte-for-byte"; done
done
