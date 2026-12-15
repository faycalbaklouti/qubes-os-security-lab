#!/bin/sh
cd /srv/qubes-lab/runs/completion-20261212 || exit 1
echo "== dirs starting with P"; ls -d P* 2>/dev/null | head -20
echo "== who has the antievilmaid e2e files"; find . -maxdepth 4 -name 'bootdrive.py' -not -path './TRACKER-DOCS*' -not -path './T3/*' -printf '%TY-%Tm-%Td %TH:%TM  %p\n' 2>/dev/null | sort | head -5
echo "== P-fix-prs summary head"; head -12 P-fix-prs/SUMMARY.md 2>/dev/null | cut -c1-300
echo "== sdwdate replay patch origin"; find . -maxdepth 6 -name 'sdwdate-replay-floor-clamp.patch' -printf '%TY-%Tm-%Td %TH:%TM  %p\n' 2>/dev/null | sort | head -5
find . -maxdepth 6 -name 'test_f07.py' -printf '%TY-%Tm-%Td %TH:%TM  %p\n' 2>/dev/null | sort | head -5
echo "== attribution mentions of lane P"; python3 - <<'PY'
import json
d = json.load(open('RESUBMIT-ATTRIB/attribution.json'))
seen = {}
for x in d['attribution']:
    for step, lst in x.get('steps', {}).items():
        if not isinstance(lst, list): continue
        for e in lst:
            if isinstance(e, dict):
                l = str(e.get('session_or_lane')).split(' [')[0]
                if l.startswith('P') or 'aem' in l.lower() or 'antievil' in l.lower() or l.startswith('B2') or l.startswith('L4') or l.startswith('J4') or l.startswith('K4') or l.startswith('L1c'):
                    seen.setdefault(l, set()).add((e.get('model'), e.get('share')))
for l in sorted(seen): print('  ', l, sorted(seen[l], key=str))
PY
