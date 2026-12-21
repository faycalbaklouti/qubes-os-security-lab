#!/bin/bash
set -e
cd /srv/lanes/XV-027/tmp/rev
echo "### XF44-0255 clean=$(awk -F'\t' '$7=="clean"' XF44-0255/LEDGER.tsv | wc -l) rows=$(grep -vc '^function\|^#' XF44-0255/LEDGER.tsv)"; awk -F'\t' '$7=="clean"' XF44-0255/LEDGER.tsv | shuf -n 3 --random-source=<(yes 027) | cut -f1-3,7
echo "### XF44-0256 clean=$(awk -F'\t' '$7=="clean"' XF44-0256/LEDGER.tsv | wc -l) rows=$(grep -vc '^function\|^#' XF44-0256/LEDGER.tsv)"; awk -F'\t' '$7=="clean"' XF44-0256/LEDGER.tsv | shuf -n 3 --random-source=<(yes 027) | cut -f1-3,7
echo "### XF43-0001 clean=$(awk -F'\t' '$7=="clean"' XF43-0001/LEDGER.tsv | wc -l) rows=$(grep -vc '^function\|^#' XF43-0001/LEDGER.tsv)"; awk -F'\t' '$7=="clean"' XF43-0001/LEDGER.tsv | shuf -n 3 --random-source=<(yes 027) | cut -f1-3,7
echo "### XF43-0002 clean=$(awk -F'\t' '$7=="clean"' XF43-0002/LEDGER.tsv | wc -l) rows=$(grep -vc '^function\|^#' XF43-0002/LEDGER.tsv)"; awk -F'\t' '$7=="clean"' XF43-0002/LEDGER.tsv | shuf -n 3 --random-source=<(yes 027) | cut -f1-3,7
echo "### XF43-0003 clean=$(awk -F'\t' '$7=="clean"' XF43-0003/LEDGER.tsv | wc -l) rows=$(grep -vc '^function\|^#' XF43-0003/LEDGER.tsv)"; awk -F'\t' '$7=="clean"' XF43-0003/LEDGER.tsv | shuf -n 3 --random-source=<(yes 027) | cut -f1-3,7
echo "### XF43-0004 clean=$(awk -F'\t' '$7=="clean"' XF43-0004/LEDGER.tsv | wc -l) rows=$(grep -vc '^function\|^#' XF43-0004/LEDGER.tsv)"; awk -F'\t' '$7=="clean"' XF43-0004/LEDGER.tsv | shuf -n 3 --random-source=<(yes 027) | cut -f1-3,7
echo "### XF43-0005 clean=$(awk -F'\t' '$7=="clean"' XF43-0005/LEDGER.tsv | wc -l) rows=$(grep -vc '^function\|^#' XF43-0005/LEDGER.tsv)"; awk -F'\t' '$7=="clean"' XF43-0005/LEDGER.tsv | shuf -n 3 --random-source=<(yes 027) | cut -f1-3,7
echo "### XF43-0006 clean=$(awk -F'\t' '$7=="clean"' XF43-0006/LEDGER.tsv | wc -l) rows=$(grep -vc '^function\|^#' XF43-0006/LEDGER.tsv)"; awk -F'\t' '$7=="clean"' XF43-0006/LEDGER.tsv | shuf -n 3 --random-source=<(yes 027) | cut -f1-3,7
echo "### XF43-0007 clean=$(awk -F'\t' '$7=="clean"' XF43-0007/LEDGER.tsv | wc -l) rows=$(grep -vc '^function\|^#' XF43-0007/LEDGER.tsv)"; awk -F'\t' '$7=="clean"' XF43-0007/LEDGER.tsv | shuf -n 3 --random-source=<(yes 027) | cut -f1-3,7
echo "### XF43-0008 clean=$(awk -F'\t' '$7=="clean"' XF43-0008/LEDGER.tsv | wc -l) rows=$(grep -vc '^function\|^#' XF43-0008/LEDGER.tsv)"; awk -F'\t' '$7=="clean"' XF43-0008/LEDGER.tsv | shuf -n 3 --random-source=<(yes 027) | cut -f1-3,7
