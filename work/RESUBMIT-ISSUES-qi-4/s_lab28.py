import json, hashlib
R = '/srv/qubes-lab/runs/completion-20261212/GITHUB-SNAPSHOT'
idx = json.load(open(R + '/INDEX.json'))
print('taken_at', idx.get('taken_at'))
for n in range(11373, 11381):
    d = json.load(open(f'{R}/QubesOS__qubes-issues__{n}.json'))
    labels = d.get('labels') or []
    if isinstance(labels, dict): labels = labels.get('nodes', [])
    names = [l.get('name') if isinstance(l, dict) else l for l in labels]
    body = d.get('body') or ''
    com = d.get('comments') or []
    if isinstance(com, dict): com = com.get('nodes', [])
    print(n, d.get('state'), d.get('updatedAt'), 'labels=', names, 'comments=', len(com), 'body_sha256=', hashlib.sha256(body.encode()).hexdigest(), 'title=', d.get('title'))
