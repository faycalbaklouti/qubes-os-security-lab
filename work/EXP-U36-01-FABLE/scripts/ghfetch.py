#!/usr/bin/env python3
import json, sys, time, urllib.request, urllib.error, os
out = sys.argv[1]
os.makedirs(out, exist_ok=True)
for line in open(sys.argv[2]):
    line = line.strip()
    if not line or line.startswith('#'):
        continue
    name, path = line.split(None, 1)
    req = urllib.request.Request('https://api.github.com/' + path, headers={'Accept': 'application/vnd.github+json', 'User-Agent': 'curl'})
    try:
        with urllib.request.urlopen(req, timeout=40) as r:
            data = r.read()
            rem = r.headers.get('X-RateLimit-Remaining')
    except urllib.error.HTTPError as e:
        data = json.dumps({'http_error': e.code, 'body': e.read().decode(errors='replace')[:500]}).encode()
        rem = e.headers.get('X-RateLimit-Remaining')
    open(os.path.join(out, name + '.json'), 'wb').write(data)
    print(name, len(data), 'remaining', rem, flush=True)
    time.sleep(7 if path.startswith('search/') else 0.3)
