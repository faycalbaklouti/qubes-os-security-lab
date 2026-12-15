#!/bin/bash
R=/srv/qubes-lab/runs/completion-20261212
cd $R/JUDGE-QUEUE
echo "== kinds"; grep -h -o '"kind": *"[a-z-]*"' items/*.json | sort | uniq -c
echo "== items mentioning a dependency on another item or an issue number placeholder"
grep -l -i -E "depends_on|after_item|ISSUE_NUMBER|ISSUE_URL|<ISSUE|issue number|finalize" items/*.json | head -20
echo "== new-issue items on qubes-issues"
grep -l '"kind": *"new-issue"' items/*.json | xargs grep -l "qubes-issues" | tail -12
