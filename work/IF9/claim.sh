#!/bin/bash
set -e
F=/srv/qubes-lab/runs/completion-20261212/ISSUE-FIX-CLAIMS.txt
now=$(date -u +%FT%TZ)
for n in 10688 11050 10465 8225; do
  if grep -q "QubesOS/qubes-issues#$n " "$F"; then echo "ALREADY_CLAIMED $n: $(grep "QubesOS/qubes-issues#$n " "$F")"; else echo "QubesOS/qubes-issues#$n IF9 $now" >> "$F"; echo "CLAIMED $n"; fi
done
tail -6 "$F"
