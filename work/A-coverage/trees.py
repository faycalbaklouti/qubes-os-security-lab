#!/usr/bin/env python3
import json, os, sys, urllib.request, collections
tok = open('/home/user/ghub').read().strip()
org = json.load(open('/tmp/opencode/completion-20261212/qubesos-org-repos.json'))
aws = open('/tmp/opencode/completion-20261212/aws-repos.txt').read().lower()
want = [r for r in org if ('github.com/qubesos/' + r['name'].lower() + '.git') not in aws]
out = {}
def get(url):
    req = urllib.request.Request(url, headers={'Authorization': 'token ' + tok, 'Accept': 'application/vnd.github+json'})
    with urllib.request.urlopen(req, timeout=60) as r:
        return json.load(r)
for r in want:
    n = r['name']
    try:
        br = get(f"https://api.github.com/repos/QubesOS/{n}/branches?per_page=100")
        branches = {b['name']: b['commit']['sha'] for b in br}
        t = get(f"https://api.github.com/repos/QubesOS/{n}/git/trees/{r['default_branch']}?recursive=1")
    except Exception as e:
        out[n] = {'error': str(e)}
        continue
    blobs = [x for x in t.get('tree', []) if x['type'] == 'blob']
    ext = collections.Counter()
    for b in blobs:
        p = b['path']
        e = os.path.splitext(p)[1].lower() or os.path.basename(p)
        ext[e] += 1
    patches = [b['path'] for b in blobs if b['path'].endswith(('.patch', '.diff'))]
    specs = [b['path'] for b in blobs if b['path'].endswith(('.spec', '.spec.in'))]
    code_ext = ('.c', '.h', '.py', '.sh', '.rs', '.go', '.pl', '.pm', '.ml', '.js', '.cpp', '.ps1', '.bat', '.rb')
    code = [b for b in blobs if b['path'].lower().endswith(code_ext)]
    out[n] = {
        'default_branch': r['default_branch'], 'head': branches.get(r['default_branch']),
        'release4.3': branches.get('release4.3'), 'branches': sorted(branches)[:30],
        'archived': r['archived'], 'fork': r['fork'], 'pushed_at': r['pushed_at'],
        'blob_count': len(blobs), 'truncated': t.get('truncated'),
        'patches': patches[:60], 'patch_count': len(patches), 'specs': specs[:10],
        'code_files': len(code), 'code_bytes': sum(b.get('size', 0) for b in code),
        'code_sample': [b['path'] for b in code][:25],
        'top_ext': ext.most_common(8),
        'files_sample': [b['path'] for b in blobs][:40],
    }
json.dump(out, open('/tmp/opencode/completion-20261212/A/missing-trees.json', 'w'), indent=1)
print(len(out), sum(1 for v in out.values() if 'error' in v))
