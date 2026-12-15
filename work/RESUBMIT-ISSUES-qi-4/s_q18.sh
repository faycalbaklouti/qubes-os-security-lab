#!/bin/bash
R=/srv/qubes-lab/runs/completion-20261212
echo "== README"; sed -n 1,80p $R/JUDGE-QUEUE/README.md
echo "== done/claimed/held RESUBMIT-ISSUES items"; ls -la --time-style=+%m-%dT%H:%M $R/JUDGE-QUEUE/done/ $R/JUDGE-QUEUE/claimed/ $R/JUDGE-QUEUE/held/ 2>/dev/null | grep -E 'RESUBMIT-ISSUES|qi-4|1137[3-9]|11380' | head -30
for f in $R/JUDGE-QUEUE/done/RESUBMIT-ISSUES-qi-1-*.json; do [ -f "$f" ] && python3 -c "import json,sys; d=json.load(open(sys.argv[1])); print(sys.argv[1].split('/')[-1], d.get('kind'), d.get('status') or d.get('result') or '', str(d.get('posted') or d.get('executed') or '')[:200])" "$f"; done
echo "== w2b 1016"; python3 -c "import json; d=json.load(open('$R/JUDGE-QUEUE/items/RESUBMIT-CODE-core-admin-w2b-1016.json')); print(json.dumps({k:(str(v)[:600]) for k,v in d.items()}, indent=1))"
echo "== w2b 711"; python3 -c "import json; d=json.load(open('$R/JUDGE-QUEUE/items/RESUBMIT-CODE-core-agent-linux-w2b-711.json')); print(json.dumps({k:(str(v)[:600]) for k,v in d.items()}, indent=1))"
echo "== SEC-KIND-XFAM final"; ls $R/SEC-KIND-XFAM/final/ 2>&1 | head; grep -l -E '1137[3-9]|11380|agent-linux.71[01]|qrexec.26[12]' $R/SEC-KIND-XFAM/final/* 2>/dev/null | head
echo "== ACTIONS"; grep -n -E 'qubes-issues.(issues/)?#?1137[3-9]|qubes-issues.(issues/)?#?11380|issues/1137[3-9]|issues/11380' $R/RESUBMIT-20261214/ACTIONS.md | head -40
