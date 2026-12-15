#!/bin/sh
R=/srv/qubes-lab/runs/completion-20261212
for L in EXP-U35-F07-FABLE EXP-U32-11407-FABLE EXP-U33-F01-FABLE; do
  echo "=================== $L"
  ls -la $R/$L 2>/dev/null | head -40
  cat $R/$L/STATUS 2>/dev/null
done
echo '=== queue items by these lanes'
ls $R/JUDGE-QUEUE/items $R/JUDGE-QUEUE/done $R/JUDGE-QUEUE/held $R/JUDGE-QUEUE/claimed 2>/dev/null | grep -i 'U35-F07\|U32-11407\|U33-F01' | head
for f in $R/JUDGE-QUEUE/items/EXP-U35-F07-FABLE*.json $R/JUDGE-QUEUE/items/EXP-U32-11407-FABLE*.json; do
  [ -f "$f" ] || continue
  echo "--- $f"
  python3 - "$f" <<'PY'
import json, sys
d = json.load(open(sys.argv[1]))
for k, v in d.items():
    s = v if isinstance(v, str) else json.dumps(v)
    print(' ', k, ':', s[:900])
PY
done
