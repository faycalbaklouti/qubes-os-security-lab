#!/bin/bash
R=/srv/qubes-lab/runs/completion-20261212
python3 - <<'PY'
import json
d = json.load(open('/srv/qubes-lab/runs/completion-20261212/RESUBMIT-ATTRIB/attribution.json'))
for a in d['attribution']:
    if any(str(n) in a.get('url','') for n in range(11373, 11381)):
        print(a.get('url')); print('  steps:', json.dumps(a.get('steps'))[:900]); print('  unknown:', a.get('unknown')); print('  line:', a.get('line'))
PY
echo "== JUDGE-QUEUE README (kinds)"; grep -n -i -E 'issue-edit|body-edit|"kind"|planned|council' $R/JUDGE-QUEUE/README.md | head -40
echo "== sibling body-edit items"; ls -t $R/JUDGE-QUEUE/items/ $R/JUDGE-QUEUE/done/ 2>/dev/null | grep -E 'RESUBMIT-ISSUES' | head -20
f=$(ls -t $R/JUDGE-QUEUE/done/RESUBMIT-ISSUES-qi-*.json $R/JUDGE-QUEUE/items/RESUBMIT-ISSUES-qi-*.json 2>/dev/null | head -1); echo "== newest sibling item: $f"; cat "$f"
echo "== queue items naming our PRs"; grep -l -E 'core-admin#1016|core-admin/pull/1016|admin-linux#253|qubesdb#89|agent-linux#71[01]|qrexec#26[12]|usb-proxy#65|usb-proxy/pull/65|companion#48' $R/JUDGE-QUEUE/items/*.json $R/JUDGE-QUEUE/held/*.json $R/JUDGE-QUEUE/claimed/*.json 2>/dev/null | head
echo "== usb-proxy: v4.3.8 vs main for core3ext.py"; cd /srv/qubes-lab/repos/qubes-app-linux-usb-proxy && git fetch -q origin 2>/dev/null; git log -1 --format='%H %cd' origin/main; git diff --stat v4.3.8 origin/main -- qubesusbproxy/core3ext.py; git diff fbe494a2~1 origin/main -- qubesusbproxy/core3ext.py | head -20
