#!/bin/bash
set -u
cd /srv/lanes/RESUBMIT-ISSUES-qi-7 || exit 1
R=/srv/qubes-lab/runs/completion-20261212
for n in 11399 11400 11401 11402 11403 11404 11405 11406; do
  c="/srv/lanes/council/RESUBMIT-ISSUES-qi-7-$n"
  for r in "$c"/round-*; do
    [ -f "$r/RESPONSES.md" ] || continue
    ssh -n -o BatchMode=yes -o ConnectTimeout=20 aws "mkdir -p $R/COUNCIL/RESUBMIT-ISSUES-qi-7-$n/$(basename "$r")"
    scp -q -o BatchMode=yes "$r/RESPONSES.md" "aws:$R/COUNCIL/RESUBMIT-ISSUES-qi-7-$n/$(basename "$r")/RESPONSES.md"
  done
done
tar czf - --exclude='./out.jsonl' --exclude='./attempt-*' --exclude='./tmp' --exclude='./snap' --exclude='./snap2' --exclude='./STATUS' --exclude='./err.log' \
  --exclude='*/plan-round-1-partial/inputs' --exclude='*/plan-round-1-partial/work-*' --exclude='./plans6/council-abandoned-plans/round-1/inputs' . |
  ssh -o BatchMode=yes -o ConnectTimeout=20 aws "mkdir -p $R/RESUBMIT-ISSUES-qi-7 && tar xzf - -C $R/RESUBMIT-ISSUES-qi-7 && ls $R/RESUBMIT-ISSUES-qi-7 | wc -l"
