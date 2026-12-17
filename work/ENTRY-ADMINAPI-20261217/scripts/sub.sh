
cd /srv/qubes-lab/runs/completion-20261212
echo "#### submissions.md hits"; grep -n -iE 'default_dispvm|backup-restore|sys-gui|11323|11416|guivm|admin-local|limited gui|device.*backend|pci' /srv/qubes-lab/tracker/docs/submissions.md | head -40
echo "#### snapshot INDEX hits"; python3 - <<'PY'
import json
d=json.load(open('GITHUB-SNAPSHOT/INDEX.json'))
items=d.get('items', d) if isinstance(d,dict) else d
print('taken_at', d.get('taken_at') if isinstance(d,dict) else None, 'n', len(items))
import re
for it in items:
    t=(it.get('title') or '')
    if re.search(r'default_dispvm|backup.?restore|sys-gui|GUI domain|guivm|device|limited|disposable template', t, re.I):
        print(it.get('type'), it.get('url'), '|', t, '|', it.get('state'), it.get('updatedAt'))
PY
echo "#### JUDGE-QUEUE status of EXP-U23-ver-01/04"; for d in items claimed done held; do ls JUDGE-QUEUE/$d 2>/dev/null | grep -E 'EXP-U23-ver-0(1|4)' | sed "s|^|$d/|"; done
