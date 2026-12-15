#!/usr/bin/env python3
# usage: pr-live.py <outdir> <olddir> <n,n,...>   one anonymous API request per PR; prints the fields that show a change
import json, os, sys, urllib.request
out, old = sys.argv[1], sys.argv[2]
os.makedirs(out, exist_ok=True)
keys = ('title', 'state', 'draft', 'updated_at', 'comments', 'review_comments', 'commits', 'additions', 'deletions', 'changed_files', 'mergeable', 'mergeable_state')
for n in sys.argv[3].split(','):
    url = 'https://api.github.com/repos/QubesOS/qubes-core-admin/pulls/' + n
    req = urllib.request.Request(url, headers={'Accept': 'application/vnd.github+json', 'User-Agent': 'curl/8'})
    with urllib.request.urlopen(req, timeout=40) as r:
        d = json.load(r); rem = r.headers.get('X-RateLimit-Remaining')
    json.dump(d, open(os.path.join(out, 'pr-%s.json' % n), 'w'), indent=1)
    o = json.load(open(os.path.join(old, 'pr-%s.json' % n)))
    print('== PR', n, 'quota left', rem)
    print('   head', d['head']['sha'], 'ref', d['head']['ref'], 'base', d['base']['ref'], d['base']['sha'][:8], 'labels', [l['name'] for l in d['labels']])
    for k in keys:
        mark = '' if d.get(k) == o.get(k) else '   <-- was %r' % (o.get(k),)
        print('   %-16s %r%s' % (k, d.get(k), mark))
    if d['head']['sha'] != o['head']['sha']:
        print('   HEAD CHANGED, was', o['head']['sha'])
    if d['body'] != o['body']:
        print('   BODY CHANGED (len %d -> %d)' % (len(o['body'] or ''), len(d['body'] or '')))
