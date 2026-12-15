#!/usr/bin/env python3
"""Check a PR as rendered: folds balanced, links answer 200, commit verified. Usage: check.py <kit>"""
import json
import os
import re
import sys
import urllib.request

HERE = os.path.dirname(os.path.abspath(__file__))
TOK = open('/home/user/ghub').read().strip()
s = json.load(open(os.path.join(HERE, 'state.json')))[sys.argv[1]]
owner_repo = s['url'].split('github.com/')[1].split('/pull/')[0]
req = urllib.request.Request(f'https://api.github.com/repos/{owner_repo}/pulls/{s["number"]}',
                             headers={'Authorization': f'token {TOK}', 'Accept': 'application/vnd.github.full+json'})
pr = json.load(urllib.request.urlopen(req))
body, html = pr['body'], pr['body_html']
print(pr['html_url'], pr['state'], pr['title'])
print('details open/close (md):', body.count('<details>'), body.count('</details>'),
      ' (html):', html.count('<details'), html.count('</details>'))
print('fences even:', body.count('```') % 2 == 0, ' tables in html:', html.count('<table'))
req = urllib.request.Request(f'https://api.github.com/repos/{owner_repo}/commits/{pr["head"]["sha"]}',
                             headers={'Authorization': f'token {TOK}'})
c = json.load(urllib.request.urlopen(req))
print('commit verified:', c['commit']['verification']['verified'], c['commit']['verification']['reason'])
links = sorted(set(re.findall(r'https?://[^\s)<>"`]+', body)))
for u in links:
    try:
        r = urllib.request.urlopen(urllib.request.Request(u, method='HEAD', headers={'User-Agent': 'curl'}), timeout=30)
        print(r.status, u)
    except Exception as e:
        print('FAIL', e, u)
