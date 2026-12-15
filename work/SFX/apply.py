import json, time, urllib.request, urllib.error, re, os
tok = open('/home/user/ghub').read().strip()
H = {'Authorization': 'token ' + tok, 'Accept': 'application/vnd.github+json', 'Content-Type': 'application/json'}
rows = json.load(open('decisions.json'))
done = json.load(open('done.json')) if os.path.exists('done.json') else []
seen = {d['key'] for d in done if d['status'] in ('patched', 'skipped')}

def req(method, url, data=None):
    r = urllib.request.Request(url, headers=H, method=method, data=json.dumps(data).encode() if data else None)
    with urllib.request.urlopen(r, timeout=60) as f:
        return json.load(f)

for r in rows:
    if r['key'] in seen:
        continue
    repo, num = r['key'].rsplit('#', 1)
    api = f'https://api.github.com/repos/{repo}/issues/{num}'
    entry = dict(key=r['key'], url=r['url'], old=r['old'], new=r['new'], kind=r['kind'], prio=r['prio'])
    if r['old'] == r['new']:
        entry['status'] = 'skipped'; done.append(entry)
        json.dump(done, open('done.json', 'w'), indent=1); continue
    for attempt in range(6):
        try:
            cur = req('GET', api)
            if cur['state'] != 'open':
                entry['status'] = 'not-open'; break
            if cur['title'] != r['old']:
                entry['status'] = 'title-changed-upstream'; entry['current'] = cur['title']; break
            res = req('PATCH', api, {'title': r['new']})
            entry['status'] = 'patched' if res['title'] == r['new'] else 'mismatch'
            break
        except urllib.error.HTTPError as e:
            body = e.read().decode(errors='replace')[:300]
            if e.code in (403, 429) or 'rate limit' in body.lower():
                wait = 60 * (attempt + 1)
                print('rate limited', r['key'], e.code, 'waiting', wait, flush=True)
                time.sleep(wait); continue
            entry['status'] = f'error {e.code}: {body}'; break
        except Exception as e:
            entry['status'] = f'error {e}'; time.sleep(10)
    done.append(entry)
    json.dump(done, open('done.json', 'w'), indent=1)
    print(entry['status'], r['key'], flush=True)
    time.sleep(4)
print('FINISHED', flush=True)
