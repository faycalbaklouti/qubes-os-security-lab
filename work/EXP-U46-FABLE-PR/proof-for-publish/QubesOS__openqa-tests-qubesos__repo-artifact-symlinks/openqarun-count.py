#!/usr/bin/python3
"""Count pull requests of the QubesOS organisation that have an openQArun comment.

Anonymous GitHub search requests only.
"""

import datetime
import json
import time
import urllib.parse
import urllib.request

QUERIES = [
    ('all pull requests', 'org:QubesOS is:pr in:comments openQArun'),
    ('opened in 2026', 'org:QubesOS is:pr in:comments openQArun created:>=2026-01-01'),
    ('opened in the last 30 days', 'org:QubesOS is:pr in:comments openQArun created:>=2026-11-14'),
    ('in QubesOS/qubes-core-admin, opened in 2026',
     'repo:QubesOS/qubes-core-admin is:pr in:comments openQArun created:>=2026-01-01'),
]

print('# Collected %s UTC' % datetime.datetime.now(datetime.timezone.utc).strftime('%Y-%m-%d %H:%M'))
for label, query in QUERIES:
    url = 'https://api.github.com/search/issues?per_page=3&sort=created&order=desc&q=' + urllib.parse.quote(query)
    print('GET ' + url)
    request = urllib.request.Request(url, headers={'User-Agent': 'curl/8', 'Accept': 'application/vnd.github+json'})
    with urllib.request.urlopen(request, timeout=60) as response:
        data = json.loads(response.read())
    print('  %s: total_count %d, incomplete_results %s' % (label, data['total_count'], data['incomplete_results']))
    for item in data['items']:
        print('    newest: %s created %s' % (item['html_url'], item['created_at']))
    time.sleep(8)
