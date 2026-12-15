#!/bin/sh
R=/srv/qubes-lab/runs/completion-20261212
cd $R/JUDGE-QUEUE
python3 - <<'PY'
import json, re
for f in ('items/EXP-U23-ver-01-default-dispvm.json', 'items/EXP-U23-ver-04-backup-restore-tags.json'):
    d = json.load(open(f))
    print('=====', f)
    for k, v in d.items():
        s = json.dumps(v) if not isinstance(v, str) else v
        print(' ', k, ':', s[:1500])
PY
echo '=== publish_and_push.py'
ls -la /srv/qubes-lab/tracker/ops/tools/ 2>/dev/null | head -40
find /srv/qubes-lab -maxdepth 4 -name 'publish_and_push.py' 2>/dev/null | head
