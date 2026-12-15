#!/usr/bin/env python3
import json, sys, subprocess, urllib.request, re

TOK = open('/home/user/ghub').read().strip()


def api(method, url, body=None, accept='application/vnd.github+json'):
    r = urllib.request.Request('https://api.github.com' + url, method=method,
                               headers={'Authorization': 'token ' + TOK, 'Accept': accept},
                               data=json.dumps(body).encode() if body is not None else None)
    with urllib.request.urlopen(r, timeout=60) as resp:
        return json.loads(resp.read() or b'null')


for name in sys.argv[1:]:
    repo, n = name.rsplit('_', 1)
    saved = json.load(open(f'{name}.json'))['pr']
    live = api('GET', f'/repos/QubesOS/{repo}/pulls/{n}')
    if live['state'] != 'open' or live['head']['sha'] != saved['head']['sha'] or (live['body'] or '') != (saved['body'] or ''):
        print('SKIP changed since read:', name, live['state'], live['head']['sha'][:8]); continue
    new = open(f'out/{name}.md').read()
    api('PATCH', f'/repos/QubesOS/{repo}/pulls/{n}', {'body': new})
    chk = api('GET', f'/repos/QubesOS/{repo}/pulls/{n}', accept='application/vnd.github.full+json')
    ok = chk['body'].replace('\r\n', '\n').strip() == new.strip()
    html = chk['body_html']
    print(name, 'patched', 'match' if ok else 'MISMATCH', 'html details', html.count('<details'), '/', html.count('</details>'),
          'tables', html.count('<table'), 'len', len(chk['body']), 'last:', chk['body'].strip().splitlines()[-1])
    subprocess.run(['/tmp/opencode/completion-20261212/log_action.sh',
                    f'JQ22-L4: edited PR body in place QubesOS/{repo}#{n} (Tested section with live before/after table, verbatim lines, folds, proof permalink)'])
