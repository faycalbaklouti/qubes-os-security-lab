#!/bin/bash
cd /srv/qubes-lab/runs/completion-20261212/COUNCIL || exit 1
for d in RESUBMIT-ISSUES-qi-*; do
  [ -d "$d" ] || continue
  for rd in "$d"/round-*; do
    res=$(grep -h RESULT "$rd/SUMMARY.md" 2>/dev/null | head -1)
    resp=no; [ -f "$rd/RESPONSES.md" ] && resp=yes
    echo "$rd: $res | responses: $resp"
  done
done
