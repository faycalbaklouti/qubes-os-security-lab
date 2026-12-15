#!/usr/bin/env python3
"""Build (and optionally post) clarity-edited PR bodies for qubes-gui-daemon PRs.
Usage: python3 build.py N [--post]
Reads new/N.head.md (visible text) and new/N.folds.json ([{"summary":..,"paths":[..],"pre":md}], "sha").
Checks the live body still equals N.body.md (saved copy) before PATCHing."""
import json, subprocess, sys, urllib.request

TOK = open('/home/user/ghub').read().strip()
H = {'Authorization': f'token {TOK}', 'Accept': 'application/vnd.github+json'}
TRK = 'https://github.com/faycalbaklouti/qubes-os-security-lab'
REPO = 'QubesOS/qubes-gui-daemon'
DISC = 'Written with AI assistance.'


def api(method, url, body=None):
    req = urllib.request.Request('https://api.github.com' + url, method=method, headers=H,
                                 data=json.dumps(body).encode() if body is not None else None)
    with urllib.request.urlopen(req, timeout=60) as r:
        return json.loads(r.read() or b'null')


def tracker_file(sha, path):
    out = subprocess.run(['ssh', '-o', 'BatchMode=yes', '-o', 'ControlMaster=no', '-o', 'ControlPath=none', 'aws',
                          f'git -C /srv/qubes-lab/tracker show {sha}:{path}'],
                         check=True, capture_output=True, timeout=120)
    return out.stdout.decode('utf-8', 'replace').rstrip('\n')


def main():
    n = sys.argv[1]
    post = '--post' in sys.argv
    head = open(f'new/{n}.head.md').read().strip()
    spec = json.load(open(f'new/{n}.folds.json'))
    sha = spec['sha']
    parts = [head, '', 'Full traces of the live run (verbatim console output; lab host names removed):', '']
    for f in spec['folds']:
        inner = []
        if f.get('pre'):
            inner.append(f['pre'].strip() + '\n')
        for p in f['paths']:
            text = tracker_file(sha, p)
            fence = '````' if '```' in text else '```'
            inner.append(f'{fence}text\n{text}\n{fence}\n\nFull file: {TRK}/blob/{sha}/{p}\n')
        parts.append(f'<details><summary>{f["summary"]}</summary>\n\n' + '\n'.join(inner) + '\n</details>\n')
    new = '\n'.join(parts).rstrip('\n') + '\n\n' + DISC + '\n'
    assert new.count('<details>') == new.count('</details>')
    assert len(new) < 65000, len(new)
    saved = open(f'{n}.body.md').read().replace('\r\n', '\n')
    print(f'#{n}: old {len(saved)} new {len(new)} folds {new.count("<details>")}')
    open(f'new/{n}.full.md', 'w').write(new)
    if not post:
        return
    live = api('GET', f'/repos/{REPO}/issues/{n}')['body'].replace('\r\n', '\n')
    if live != saved:
        raise SystemExit('live body changed since it was read; re-run')
    api('PATCH', f'/repos/{REPO}/issues/{n}', {'body': new})
    back = api('GET', f'/repos/{REPO}/issues/{n}')['body'].replace('\r\n', '\n')
    print('updated' if back.strip() == new.strip() else 'MISMATCH after update')


if __name__ == '__main__':
    main()
