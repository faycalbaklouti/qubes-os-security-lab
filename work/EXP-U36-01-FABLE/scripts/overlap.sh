#!/bin/sh
R=/srv/qubes-lab/runs/completion-20261212
echo '=== CT item'
python3 - <<'PY'
import json
d = json.load(open('/srv/qubes-lab/runs/completion-20261212/JUDGE-QUEUE/items/CT-20261214-QubesOS-qubes-issues-10558.json'))
for k, v in d.items():
    s = v if isinstance(v, str) else json.dumps(v)
    print(' ', k, ':', s[:700])
PY
echo '=== our open core-admin PR diffs touching appvm.py / dispvm.py / tests/vm/appvm.py'
cd $R/GITHUB-SNAPSHOT
for f in QubesOS__qubes-core-admin__*.diff; do
  hits=$(grep -c '^diff --git a/qubes/vm/appvm.py\|^diff --git a/qubes/vm/dispvm.py\|^diff --git a/qubes/tests/vm/appvm.py' "$f")
  if [ "$hits" != "0" ]; then echo "--- $f"; grep '^diff --git' "$f" | cut -c1-120; grep -n '^@@' "$f" | head -40 | cut -c1-160; fi
done
