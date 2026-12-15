#!/usr/bin/env python3
# usage: issue-state.py <n,n,...>   anonymous API: state, update time and every commenter of each qubes-issues issue
import json, sys, urllib.request


def get(url):
    req = urllib.request.Request(url, headers={'Accept': 'application/vnd.github+json', 'User-Agent': 'curl/8'})
    with urllib.request.urlopen(req, timeout=40) as r:
        return json.load(r), r.headers.get('X-RateLimit-Remaining')


for n in sys.argv[1].split(','):
    d, rem = get('https://api.github.com/repos/QubesOS/qubes-issues/issues/' + n)
    print('== issue', n, 'quota left', rem)
    print('   state', d['state'], 'updated_at', d['updated_at'], 'comments', d['comments'], 'author', d['user']['login'])
    print('   title', d['title'])
    print('   labels', [l['name'] for l in d['labels']])
    if d['comments']:
        cs, _ = get(d['comments_url'] + '?per_page=100')
        for c in cs:
            print('   comment', c['user']['login'], c['created_at'], 'updated', c['updated_at'])
