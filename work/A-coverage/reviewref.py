#!/usr/bin/env python3
"""For each lab repo, find review documents (not inventories) that cite the audited commit."""
import json, os, re, subprocess
LANE = '/srv/qubes-lab/runs/completion-20261212/A-coverage'
LAB = '/srv/qubes-lab'
R = json.load(open(f'{LANE}/freshness-raw.json'))
want = {}
for r in R:
    for k in ('default', 'release4.3'):
        ac = (r.get(k) or {}).get('audited_commit')
        if ac:
            want.setdefault(ac[:7], set()).add(r['dir'])
SKIP = ('upstream-refs-', 'census_238', 'community-repos-2026-12-09', 'all-238-repos-head', 'completion-20261212')
files = []
for dp, dn, fn in os.walk(f'{LAB}/tracker'):
    dn[:] = [x for x in dn if x not in ('.git', '__pycache__')]
    files += [os.path.join(dp, x) for x in fn if x.endswith(('.md', '.json', '.txt'))]
out = subprocess.run(['find', f'{LAB}/runs', '-maxdepth', '4', '(', '-name', '*.md', '-o', '-name', '*.json', ')', '-size', '-3M'],
                     capture_output=True, text=True, timeout=600).stdout.split()
files += out
pat = re.compile(r'(?<![0-9a-f])([0-9a-f]{7})[0-9a-f]{0,33}(?![0-9a-f])')
refs = {}
for p in files:
    if any(s in p for s in SKIP):
        continue
    try:
        if os.path.getsize(p) > 3_000_000:
            continue
        t = open(p, encoding='utf-8', errors='replace').read()
    except OSError:
        continue
    for m in set(pat.findall(t)):
        if m in want:
            refs.setdefault(m, []).append(p.replace(LAB + '/', ''))
res = {}
for r in R:
    for k in ('default', 'release4.3'):
        ac = (r.get(k) or {}).get('audited_commit')
        if ac:
            res[f"{r['dir']}|{k}"] = sorted(refs.get(ac[:7], []))[:12]
json.dump(res, open(f'{LANE}/review-refs.json', 'w'), indent=1)
print(sum(1 for v in res.values() if not v), 'of', len(res), 'audited commits cited by no review doc')
for k, v in res.items():
    if not v:
        print('  ', k)
