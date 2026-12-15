#!/usr/bin/env python3
"""Find tracker / run-dir documents that mention each repo name."""
import json, os, re, sys, subprocess
from collections import defaultdict

LANE = '/srv/qubes-lab/runs/completion-20261212/A-coverage'
TRACKER = '/srv/qubes-lab/tracker'
RUNS = '/srv/qubes-lab/runs'

org = json.load(open(f'{LANE}/../qubesos-org-repos.json'))
names = {}
for r in org:
    names[r['name']] = 'org'
for fn, b in (('aws-repos.txt', 'repos'), ('aws-community-repos.txt', 'community')):
    for line in open(f'{LANE}/{fn}'):
        line = line.strip()
        if not line:
            continue
        d, u, h = line.split('|')
        names.setdefault(d, b)
        # also bare repo name from URL
        base = u.rstrip('/').removesuffix('.git').split('/')[-1]
        names.setdefault(base, b)

GENERIC = {'xen', 'vhost', 'rust-vmm', '.github', 'qubes-issues', 'qubes-doc', 'build-logs',
           'qubes-builder', 'qubes-rpm', 'qubes-hcl', 'qubes-posts', 'uwt', 'rads', 'qubes-dbus',
           'qubes-gcc', 'qubes-zlib', 'qubes-dnf', 'qubes-architecture', 'qubes-roadmap',
           'qubes-translated', 'qubes-diagrams', 'qubesos.github.io', 'qubes-attachment',
           'qubes-secpack', 'Contents', 'qubes-linux-kernel', 'qubes-vmm-xen'}
pats = {}
for n in names:
    e = re.escape(n)
    if n in GENERIC:
        pats[n] = re.compile(r'(?i)QubesOS/' + e + r'(?![\w-])')
    else:
        pats[n] = re.compile(r'(?<![\w.-])' + e + r'(?![\w-])')

files = []
for root, dirs, fs in os.walk(TRACKER):
    dirs[:] = [d for d in dirs if d not in ('.git', '__pycache__')]
    for f in fs:
        p = os.path.join(root, f)
        try:
            if os.path.getsize(p) < 3_000_000:
                files.append(p)
        except OSError:
            pass
out = subprocess.run(['find', RUNS, '-maxdepth', '4', '(', '-name', '*.md', '-o', '-name', 'REPORT*', '-o', '-name', '*.json', ')',
                      '-size', '-3M', '-not', '-path', f'{LANE}*', '-not', '-path', '*/node_modules/*'],
                     capture_output=True, text=True, timeout=300).stdout.split('\n')
files += [p for p in out if p and not p.startswith(LANE)]

hits = defaultdict(list)
for p in files:
    try:
        with open(p, 'rb') as fh:
            data = fh.read()
        if b'\0' in data[:4096]:
            continue
        t = data.decode('utf-8', 'replace')
    except OSError:
        continue
    for n, pat in pats.items():
        c = len(pat.findall(t))
        if c:
            hits[n].append((p.replace('/srv/qubes-lab/', ''), c))

res = {n: sorted(hits.get(n, []), key=lambda x: -x[1]) for n in names}
json.dump({'names': names, 'hits': res, 'file_count': len(files)}, open(f'{LANE}/doc-hits.json', 'w'), indent=0)
print('files', len(files), 'names', len(names), 'nohit', sum(1 for n in res if not res[n]))
