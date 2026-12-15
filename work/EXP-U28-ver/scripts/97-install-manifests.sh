#!/bin/bash
set -u
Q=/srv/qubes-lab/runs/completion-20261212/JUDGE-QUEUE; V=/srv/qubes-lab/runs/completion-20261212/EXP-U28-ver
if ls -d $Q/claimed/EXP-U28* $Q/done/EXP-U28* $Q/held/EXP-U28* >/dev/null 2>&1; then echo "ABORT: a judge already took an EXP-U28 item:"; ls -d $Q/claimed/EXP-U28* $Q/done/EXP-U28* $Q/held/EXP-U28* 2>/dev/null; exit 3; fi
for f in $V/manifests/EXP-U28-*.json; do
  python3 -c "import json,sys; d=json.load(open(sys.argv[1])); assert d['id'] and d['kind']=='new-pr' and 'not_before' in d and d['proof'].startswith('https://github.com/'); print(d['id'], '|', d['kind_priority'], '|', d['verdict'], '| not_before=' + repr(d['not_before']), '| planned files:', sum(1 for p in d['planned'] if p.startswith('/')))" "$f" || exit 4
  for p in $(python3 -c "import json,sys; print(' '.join(p for p in json.load(open(sys.argv[1]))['planned'] if p.startswith('/')))" "$f"); do [ -s "$p" ] || { echo "MISSING planned file $p"; exit 5; }; done
  cp "$f" $Q/items/$(basename $f)
done
ls -la $Q/items/EXP-U28-*.json | cut -c1-140
python3 - <<'PY'
import json, glob, datetime
for f in sorted(glob.glob('/srv/qubes-lab/runs/completion-20261212/JUDGE-QUEUE/items/EXP-U28-*.json'), key=lambda p: json.load(open(p))['not_before']):
    d = json.load(open(f)); print('%-28s %-9s %s' % (d['not_before'] or '(now)', d['kind_priority'], d['title'] or 'HELD: ' + d['id']))
PY
