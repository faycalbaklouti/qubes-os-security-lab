
import json
d = json.load(open('/srv/qubes-lab/runs/completion-20261212/GITHUB-SNAPSHOT/INDEX.json'))
print('taken_at', d.get('taken_at'))
f = '/srv/qubes-lab/runs/completion-20261212/GITHUB-SNAPSHOT/QubesOS__qubes-core-admin-client__541.json'
p = json.load(open(f))
keys = list(p.keys())
print('keys', keys)
for k in ('state','updatedAt','headRefOid','headRefName','mergeable','mergeStateStatus','title'):
    if k in p: print(k, p[k])
cs = p.get('comments') or []
cs = cs.get('nodes', cs) if isinstance(cs, dict) else cs
for c in cs:
    a = c.get('author') or {}
    print('comment', c.get('createdAt'), a.get('login') if isinstance(a, dict) else a, (c.get('body') or '')[:80].replace('\n',' '))
rv = p.get('reviews') or []
rv = rv.get('nodes', rv) if isinstance(rv, dict) else rv
print('reviews', len(rv))
cm = p.get('commits') or []
cm = cm.get('nodes', cm) if isinstance(cm, dict) else cm
print('commits', [ (x.get('oid') or (x.get('commit') or {}).get('oid') or '')[:7] for x in cm])
