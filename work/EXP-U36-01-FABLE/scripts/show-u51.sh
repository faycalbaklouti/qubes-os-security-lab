#!/bin/bash
R=/srv/qubes-lab/runs/completion-20261212
cd $R/JUDGE-QUEUE
ls items | grep -E "EXP-U51|EXP-U23-ver-0[14]"
for f in items/EXP-U51-01-FABLE*.json; do echo "=== $f"; python3 -c "
import json,sys
d=json.load(open(sys.argv[1]))
for k,v in d.items():
    s=json.dumps(v)
    print(k, ':', s[:1500])
" "$f"; done
echo "=== lane dir"; ls -la --time-style=long-iso $R/EXP-U51-01-FABLE/ 2>/dev/null | head -60
ls $R/EXP-U51-01-FABLE/proof-for-publish/* 2>/dev/null | head -40
for m in held done; do ls $m | grep -E "EXP-U51" ; done
