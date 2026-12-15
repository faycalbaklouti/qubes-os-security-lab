#!/bin/bash
R=/srv/qubes-lab/runs/completion-20261212
cd $R/RESUBMIT-ISSUES-qi-4 2>/dev/null && { echo "== lane dir"; find . -maxdepth 3 -newer $R/RESUBMIT-ISSUES-qi-4 -o -maxdepth 3 -print | sort | head -150; }
echo "== queue items naming 1137[3-9] or 11380"
grep -l -E '1137[3-9]|11380' $R/JUDGE-QUEUE/items/*.json $R/JUDGE-QUEUE/claimed/*.json $R/JUDGE-QUEUE/done/*.json $R/JUDGE-QUEUE/held/*.json 2>/dev/null | head -40
echo "== snapshot time"; python3 -c "import json;d=json.load(open('$R/GITHUB-SNAPSHOT/INDEX.json'));print(d.get('taken_at'))"
