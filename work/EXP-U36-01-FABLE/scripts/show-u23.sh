#!/bin/sh
R=/srv/qubes-lab/runs/completion-20261212
echo '=== done note for EXP-U23-ver-04'
cat $R/JUDGE-QUEUE/done/EXP-U23-ver-04-backup-restore-tags.md 2>/dev/null | head -60
echo '=== patch header f04'
sed -n 1,40p $R/EXP-U23-ver/f04/0001-ext-admin-let-only-dom0-change-backup-restore-tags.patch 2>/dev/null
echo '=== pr-body f04 (first 40 lines)'
sed -n 1,40p $R/EXP-U23-ver/f04/pr-body.md 2>/dev/null | cut -c1-400
echo '=== snapshot PR 1032 commits + body head'
python3 - <<'PY'
import json
d = json.load(open('/srv/qubes-lab/runs/completion-20261212/GITHUB-SNAPSHOT/QubesOS__qubes-core-admin__1032.json'))
print('title:', d.get('title'))
print('body head:', (d.get('body') or '')[:1500])
c = d.get('commits')
if isinstance(c, dict): c = c.get('nodes') or c.get('items') or []
for x in c or []:
    cm = x.get('commit', x)
    print('--- commit', (cm.get('oid') or cm.get('sha') or '')[:12])
    print(cm.get('message') or cm.get('messageHeadline'))
    print(cm.get('messageBody') or '')
PY
