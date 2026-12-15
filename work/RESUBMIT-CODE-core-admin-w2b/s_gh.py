import json, os, sys, time, urllib.request
out = sys.argv[1]
os.makedirs(out, exist_ok=True)
def get(url, name):
    path = os.path.join(out, name)
    if os.path.exists(path) and os.path.getsize(path) > 2 and '--force' not in sys.argv:
        return json.load(open(path))
    req = urllib.request.Request(url, headers={'Accept': 'application/vnd.github+json', 'User-Agent': 'curl/8'})
    try:
        with urllib.request.urlopen(req, timeout=40) as r:
            data = json.load(r)
            rem = r.headers.get('X-RateLimit-Remaining')
    except Exception as e:
        print('ERR', url, e)
        return None
    json.dump(data, open(path, 'w'), indent=1)
    print('ok', name, 'remaining', rem)
    return data
base = 'https://api.github.com/repos/QubesOS/qubes-core-admin'
for n in sys.argv[2].split(','):
    get(f'{base}/pulls/{n}', f'pr-{n}.json')
    get(f'{base}/issues/{n}/comments?per_page=100', f'pr-{n}-comments.json')
    get(f'{base}/pulls/{n}/reviews?per_page=100', f'pr-{n}-reviews.json')
    get(f'{base}/pulls/{n}/comments?per_page=100', f'pr-{n}-review-comments.json')
