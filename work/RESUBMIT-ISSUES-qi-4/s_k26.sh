#!/bin/bash
R=/srv/qubes-lab/runs/completion-20261212
f=$(ls $R/JUDGE-QUEUE/items/*1017*.json $R/JUDGE-QUEUE/held/*1017* $R/JUDGE-QUEUE/done/*1017* 2>/dev/null); echo "$f"
for x in $R/JUDGE-QUEUE/items/*1017*.json; do python3 -c "import json,sys; d=json.load(open(sys.argv[1])); print({k: str(v)[:500] for k, v in d.items() if k in ('id','kind','security','notes','hold_until','not_before','title')})" "$x"; done
grep -l -E '11374' $R/SEC-KIND-XFAM/final/* $R/SEC-KIND-XFAM/*.md 2>/dev/null | head; ls $R/JUDGE-QUEUE/held/ | grep -E '1017|11374' | head
for x in $R/JUDGE-QUEUE/held/*1017*.md; do [ -f "$x" ] && { echo "== $x"; head -c 600 "$x"; echo; }; done
