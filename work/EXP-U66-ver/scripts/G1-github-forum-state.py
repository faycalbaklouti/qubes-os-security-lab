#!/usr/bin/env python3
import json
import re
import socket
import subprocess
import time
import urllib.request

API = 'https://api.github.com/repos/Nio692001/qubes-bsd-guests'
FORUM = 'https://forum.qubes-os.org/t/44607'
TERMS = re.compile(r'syspatch|errata|ssh|pf\.conf|inbound|update.check|updates.proxy|qvhci|doas|root|security', re.I)


def get(url):
    req = urllib.request.Request(url, headers={'Accept': 'application/vnd.github+json', 'User-Agent': 'u66-ver'})
    with urllib.request.urlopen(req, timeout=30) as r:
        return json.load(r)


print('host', socket.gethostname(), 'boot_id', open('/proc/sys/kernel/random/boot_id').read().strip())
print('date', time.strftime('%Y-%m-%dT%H:%M:%SZ', time.gmtime()))
for path in ('issues?state=all&per_page=100', 'pulls?state=all&per_page=100', 'security-advisories',
             'private-vulnerability-reporting', 'commits?per_page=3', 'tags'):
    d = get(f'{API}/{path}')
    if isinstance(d, list):
        rows = [{k: x.get(k) for k in ('number', 'title', 'state', 'name', 'sha') if k in x} for x in d]
        print(f'GET {path}: {len(d)} entries {json.dumps(rows)[:600]}')
    else:
        print(f'GET {path}: {json.dumps(d)[:300]}')

topic = get(f'{FORUM}.json')
print('forum topic:', topic.get('title'), '| posts_count', topic.get('posts_count'), '| last_posted_at', topic.get('last_posted_at'))
ids = topic['post_stream']['stream']
posts = []
for i in range(0, len(ids), 20):
    chunk = '&'.join(f'post_ids[]={p}' for p in ids[i:i + 20])
    posts += get(f'{FORUM}/posts.json?{chunk}')['post_stream']['posts']
for p in posts:
    text = re.sub(r'<[^>]+>', ' ', p.get('cooked', ''))
    hits = sorted({m.group(0).lower() for m in TERMS.finditer(text)})
    print(f"post {p['post_number']:>3} {p['created_at'][:16]} {p['username']:<18} terms={hits}")
