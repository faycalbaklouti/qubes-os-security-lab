#!/usr/bin/env python3
"""Add delta since the earliest recorded pin (2026-12-02/03/04) to freshness-raw.json."""
import json, subprocess
from concurrent.futures import ThreadPoolExecutor
LANE = '/srv/qubes-lab/runs/completion-20261212/A-coverage'
MT = '/srv/qubes-lab/tracker/verification/maintainer-triage'
early = {}
for f, key in (('upstream-refs-2026-12-04-124repos.json', '2026-12-04'), ('upstream-refs-2026-12-03-47repos.json', '2026-12-03'),
               ('upstream-refs-2026-12-02.json', '2026-12-02')):
    for r in json.load(open(f'{MT}/{f}'))['repos']:
        n = r.get('repo') or r.get('name')
        s = r.get('upstream_sha')
        if n and s:
            early[n] = (s, key)  # later loop iterations = earlier dates overwrite
R = json.load(open(f'{LANE}/freshness-raw.json'))

def git(p, *a):
    return subprocess.run(['git', '-C', p] + list(a), capture_output=True, text=True, timeout=300)

def work(r):
    e = early.get(r['dir'])
    d = r.get('default') or {}
    if not e or not d.get('head'):
        return r
    sha, date = e
    p = r['path']
    ent = {'pin_date': date, 'pin_sha': sha}
    if git(p, 'cat-file', '-e', sha + '^{commit}').returncode:
        ent['status'] = 'pin-not-found'
    elif git(p, 'merge-base', '--is-ancestor', sha, d['head']).returncode:
        ent['status'] = 'diverged'
    else:
        n = int(git(p, 'rev-list', '--count', f"{sha}..{d['head']}").stdout.strip())
        ent['count'] = n
        if n:
            lg = git(p, 'log', '--no-merges', '--max-count=400', '--format=%H%x09%cI%x09%s', f"{sha}..{d['head']}").stdout
            ent['commits'] = [dict(zip(('sha', 'date', 'subject'), l.split('\t', 2))) for l in lg.split('\n') if l]
            ns = git(p, 'diff', '--numstat', f"{sha}...{d['head']}").stdout
            ent['files'] = [x.split('\t')[2] for x in ns.split('\n') if x.count('\t') == 2]
            ent['range'] = f"{sha[:12]}..{d['head'][:12]}"
    r['since_first_pin'] = ent
    return r

with ThreadPoolExecutor(6) as ex:
    R = list(ex.map(work, R))
json.dump(R, open(f'{LANE}/freshness-raw.json', 'w'), indent=1)
for r in sorted(R, key=lambda r: -(r.get('since_first_pin', {}).get('count') or 0)):
    e = r.get('since_first_pin')
    if e and (e.get('count') or e.get('status')):
        print(r['dir'], e.get('pin_date'), e.get('count'), e.get('status', ''), len(e.get('files', [])))
