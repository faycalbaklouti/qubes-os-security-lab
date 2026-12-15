#!/usr/bin/env python3
"""Clarity-lane edit helper.
usage: python3 edit.py <plan.py> [--post]
plan.py defines TARGET = ('owner/repo', n) or ('owner/repo', 'c<comment_id>'), CACHE (path of cached body),
and transform(body, h) -> new body.  h gives helpers: h.tf(sha, path), h.run(...), h.block(...).
"""
import json, re, subprocess, sys, urllib.request, difflib, runpy

TOK = open('/home/user/ghub').read().strip()
H = {'Authorization': f'token {TOK}', 'Accept': 'application/vnd.github+json'}
TRK = 'https://github.com/faycalbaklouti/qubes-os-security-lab'


def api(method, url, body=None):
    req = urllib.request.Request('https://api.github.com' + url, method=method, headers=H,
                                 data=json.dumps(body).encode() if body is not None else None)
    with urllib.request.urlopen(req, timeout=60) as r:
        return json.loads(r.read() or b'null')


_cache = {}


def tf(sha, path):
    k = (sha, path)
    if k not in _cache:
        out = subprocess.run(['ssh', '-o', 'BatchMode=yes', '-o', 'ControlMaster=no', '-o', 'ControlPath=none', 'aws',
                              f'git -C /srv/qubes-lab/tracker show {sha}:{path}'], check=True, capture_output=True,
                             timeout=120)
        _cache[k] = out.stdout.decode('utf-8', 'replace')
    return _cache[k]


def link(sha, path):
    return f'{TRK}/blob/{sha}/{path}'


def part(sha, path, cut=None):
    """One run inside a block: verbatim text (optionally cut before marker) + full-file link."""
    t = tf(sha, path).rstrip('\n')
    note = ''
    if cut and cut in t:
        t = t.split(cut, 1)[0].rstrip('\n')
        note = f' (the firewall console lines after `{cut}` are in the full file)'
    fence = '````' if '```' in t else '```'
    return f'{fence}text\n{t}\n{fence}\n\nFull file{note}: {link(sha, path)}\n'


def block(summary, parts):
    return f'<details><summary>{summary}</summary>\n\n' + '\n'.join(parts) + '\n</details>\n'


class Hh:
    pass


h = Hh()
h.tf, h.link, h.part, h.block = tf, link, part, block


def check(b):
    assert b.count('<details') == b.count('</details>'), 'unbalanced details'
    assert b.count('```') % 2 == 0 or '````' in b, 'odd fences'
    assert len(b) < 65000, len(b)


def main():
    plan = runpy.run_path(sys.argv[1])
    repo, n = plan['TARGET']
    if isinstance(n, str) and n.startswith('c'):
        url = f'/repos/{repo}/issues/comments/{n[1:]}'
    else:
        url = f'/repos/{repo}/issues/{n}'
    live = (api('GET', url)['body'] or '').replace('\r\n', '\n')
    cached = open(plan['CACHE'], newline='').read().replace('\r\n', '\n')
    if live != cached:
        print('LIVE BODY CHANGED since cache; diff:')
        sys.stdout.writelines(difflib.unified_diff(cached.splitlines(1), live.splitlines(1), n=1))
        sys.exit(2)
    new = plan['transform'](live, h)
    check(new)
    disc = 'Written with AI assistance.'
    if live.rstrip().endswith(disc):
        assert new.rstrip().endswith(disc), 'disclosure lost'
    out = plan['CACHE'].replace('.md', '.new.md')
    open(out, 'w', newline='').write(new)
    print(f'{repo}#{n}: {len(live)} -> {len(new)} chars, details {live.count("<details")} -> {new.count("<details")}; wrote {out}')
    if '--post' in sys.argv:
        r = api('PATCH', url, {'body': new})
        import time
        for _ in range(6):
            time.sleep(4)
            again = (api('GET', url)['body'] or '').replace('\r\n', '\n')
            if again == new:
                break
        assert again == new, 'post mismatch'
        open(plan['CACHE'], 'w', newline='').write(new)
        print('POSTED', r.get('html_url'))


if __name__ == '__main__':
    main()
