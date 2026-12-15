#!/usr/bin/env python3
"""Freshness: compare audited commit to origin/<default> and origin/release4.3 for every lab repo."""
import json, os, re, subprocess, sys
from concurrent.futures import ThreadPoolExecutor

LANE = '/srv/qubes-lab/runs/completion-20261212/A-coverage'
LAB = '/srv/qubes-lab'
SHA_RE = re.compile(r'(?<![0-9a-fA-F])[0-9a-f]{7,40}(?![0-9a-fA-F])')

def git(repo, *args, check=False):
    r = subprocess.run(['git', '-C', repo] + list(args), capture_output=True, text=True, timeout=300)
    if check and r.returncode:
        raise RuntimeError(r.stderr)
    return r

# repos
repos = []
for fn, bucket in (('aws-repos.txt', 'repos'), ('aws-community-repos.txt', 'community-repos')):
    for line in open(f'{LANE}/{fn}'):
        line = line.strip()
        if line:
            d, u, h = line.split('|')
            repos.append({'dir': d, 'bucket': bucket, 'path': f'{LAB}/{bucket}/{d}', 'origin_url': u, 'local_head': h})

pins = {}
for f in ('upstream-refs-2026-12-09-204repos.json', 'community-repos-2026-12-09-34repos.json'):
    j = json.load(open(f'{LAB}/tracker/verification/maintainer-triage/{f}'))
    for r in j['repos']:
        pins[r.get('repo') or r.get('name') or r.get('dir')] = r
census = {r['name']: r for r in json.load(open(f'{LAB}/tracker/verification/full-tcb-proof-2026-12-10/census_238_repos.json'))['repos']}

# documents with recorded audit commits
DOC_ROOTS = [f'{LAB}/tracker']
RUN_DIRS = ['master-completion-20261211', 'expansion-20261209', 'saturation-20261204', 'full-tcb-proof-20261210',
            'wave1-core-python', 'wave2-extra-31', 'wave2-userspace-c', 'wave3-linux-kernel', 'wave4-xen-qemu',
            'adv-review-wave1', 'adv-review-wave2', 'adv-review-wave3', 'adv-review-wave4', 'frontiers-20261203',
            'post-sat-20261204', 'fable-vchan-audit-20261211', 'vchan-factcheck-20261211', 'check-second-pass',
            'reverify-second-pass', 'community-wg-devuan-20261211']
docs = []
for root in DOC_ROOTS:
    for dp, dn, fn in os.walk(root):
        dn[:] = [x for x in dn if x not in ('.git', '__pycache__')]
        docs += [os.path.join(dp, x) for x in fn if x.endswith('.md')]
for rd in RUN_DIRS:
    out = subprocess.run(['find', f'{LAB}/runs/{rd}', '-maxdepth', '4', '-name', '*.md', '-size', '-2M'],
                         capture_output=True, text=True, timeout=300).stdout.split()
    docs += out
doc_lines = []
for p in docs:
    try:
        t = open(p, encoding='utf-8', errors='replace').read()
    except OSError:
        continue
    for ln in t.split('\n'):
        if SHA_RE.search(ln):
            doc_lines.append((p, ln))
print('doc lines with shas', len(doc_lines), file=sys.stderr)

def name_pat(n):
    return re.compile(r'(?<![\w.-])' + re.escape(n) + r'(?![\w-])')

def default_ref(path):
    r = git(path, 'symbolic-ref', '-q', '--short', 'refs/remotes/origin/HEAD')
    if r.returncode == 0 and r.stdout.strip():
        return r.stdout.strip()
    for b in ('main', 'master', 'trunk', 'devel'):
        if git(path, 'rev-parse', '-q', '--verify', f'refs/remotes/origin/{b}').returncode == 0:
            return f'origin/{b}'
    return None

def rev(path, ref):
    r = git(path, 'rev-parse', '-q', '--verify', ref + '^{commit}')
    return r.stdout.strip() if r.returncode == 0 else None

def is_anc(path, a, b):
    return git(path, 'merge-base', '--is-ancestor', a, b).returncode == 0

def count(path, a, b):
    r = git(path, 'rev-list', '--count', f'{a}..{b}')
    return int(r.stdout.strip()) if r.returncode == 0 else None

def commits(path, a, b, limit=400):
    r = git(path, 'log', '--no-merges', f'--max-count={limit}', '--format=%H%x09%cI%x09%an%x09%s', f'{a}..{b}')
    out = []
    for ln in r.stdout.split('\n'):
        if ln:
            h, d, an, s = ln.split('\t', 3)
            out.append({'sha': h, 'date': d, 'author': an, 'subject': s})
    return out

def files(path, a, b):
    r = git(path, 'diff', '--stat=200', '--numstat', f'{a}...{b}')
    fl = []
    for ln in r.stdout.split('\n'):
        p = ln.split('\t')
        if len(p) == 3:
            fl.append({'path': p[2], 'add': p[0], 'del': p[1]})
    return fl

def work(rp):
    path = rp['path']
    d = rp['dir']
    bare = rp['origin_url'].rstrip('/').removesuffix('.git').split('/')[-1]
    res = dict(rp)
    dref = default_ref(path)
    res['default_ref'] = dref
    heads = {}
    if dref:
        heads['default'] = rev(path, dref)
    r43 = rev(path, 'refs/remotes/origin/release4.3')
    if r43:
        heads['release4.3'] = r43
    res['upstream_heads'] = heads
    cands = []
    p = pins.get(d)
    if p:
        for k in ('origin_head', 'origin_release4_3'):
            if p.get(k):
                cands.append((p[k], f'pin-2026-12-09:{k}'))
    c = census.get(d)
    if c and c.get('origin_head'):
        cands.append((c['origin_head'], 'census-2026-12-10'))
    pats = [name_pat(d)] + ([name_pat(bare)] if bare != d else [])
    seen = set()
    for fp, ln in doc_lines:
        if any(pt.search(ln) for pt in pats):
            for s in SHA_RE.findall(ln):
                if (s, fp) in seen:
                    continue
                seen.add((s, fp))
                cands.append((s, fp.replace(LAB + '/', '')))
    resolved = []
    for s, src in cands:
        full = rev(path, s) if len(s) >= 7 else None
        if full:
            resolved.append((full, src))
    res['candidate_count'] = len(resolved)
    for key, head in heads.items():
        if not head:
            continue
        best = None
        for full, src in resolved:
            if is_anc(path, full, head):
                n = count(path, full, head)
                if best is None or n < best[2]:
                    best = (full, src, n)
        entry = {'head': head}
        if best is None:
            # nothing recorded is an ancestor: fall back to local HEAD merge-base
            lh = rev(path, 'HEAD')
            mb = git(path, 'merge-base', lh, head).stdout.strip() if lh else ''
            entry.update({'audited_commit': mb or None, 'audited_source': 'merge-base(local HEAD)' if mb else 'none',
                          'new_commit_count': count(path, mb, head) if mb else None})
        else:
            entry.update({'audited_commit': best[0], 'audited_source': best[1], 'new_commit_count': best[2]})
        ac = entry['audited_commit']
        if ac and entry['new_commit_count']:
            entry['commits'] = commits(path, ac, head)
            entry['files'] = files(path, ac, head)
            entry['range'] = f'{ac[:12]}..{head[:12]}'
        res[key] = entry
    return res

with ThreadPoolExecutor(6) as ex:
    results = list(ex.map(work, repos))
json.dump(results, open(f'{LANE}/freshness-raw.json', 'w'), indent=1)
stale = [(r['dir'], r.get('default', {}).get('new_commit_count'), r.get('release4.3', {}).get('new_commit_count')) for r in results]
stale = [s for s in stale if (s[1] or 0) or (s[2] or 0)]
print(len(results), 'repos;', len(stale), 'with new commits')
for s in sorted(stale, key=lambda x: -(x[1] or 0)):
    print(*s)
