#!/bin/sh
R=/srv/qubes-lab/runs/completion-20261212
echo '=== submissions.md hits'
grep -n -i 'active_template\|deferred templ\|template change\|anon-vm\|kicksecure\|whonix' /srv/qubes-lab/tracker/docs/submissions.md | cut -c1-260 | head -40
echo '=== queue hits (items claimed done held verdicts)'
grep -l -i 'active_template\|deferred template\|EXP-U36' $R/JUDGE-QUEUE/items/*.json $R/JUDGE-QUEUE/done/* $R/JUDGE-QUEUE/held/* $R/JUDGE-QUEUE/verdicts/* 2>/dev/null | head -20
ls $R/JUDGE-QUEUE/claimed | grep -i 'U36' | head
echo '=== snapshot index hits'
python3 - <<'PY'
import json
d = json.load(open('/srv/qubes-lab/runs/completion-20261212/GITHUB-SNAPSHOT/INDEX.json'))
items = d.get('items') if isinstance(d, dict) else d
print('taken_at', d.get('taken_at') if isinstance(d, dict) else None, 'count', len(items))
import re
for it in items:
    t = (it.get('title') or '')
    if re.search(r'template|whonix|kicksecure|anon|tag', t, re.I):
        print(' ', it.get('url'), '|', it.get('type'), '|', t[:120])
PY
echo '=== tracker advisories/proofs hits'
grep -rl -i 'active_template\|deferred template' /srv/qubes-lab/tracker/advisories /srv/qubes-lab/tracker/proofs /srv/qubes-lab/tracker/docs 2>/dev/null | head -10
echo '=== ACTIONS.md hits'
grep -n -i 'active_template\|deferred templ\|U36' $R/RESUBMIT-20261214/ACTIONS.md 2>/dev/null | cut -c1-240 | head -10
