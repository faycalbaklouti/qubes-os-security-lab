#!/usr/bin/env python3
"""Build new bodies: new/*.tpl -> new/*.md, replacing {{FOLD:<traces file>|<summary substring>|<new summary>}}."""
import glob
import re

P = '/tmp/opencode/JQ20-L7b/'

SCRUB = [
    ('/root/e2e/L7/runs/', 'runs/'),
    ('e2e-l7-winmgmt', 'winmgmt-test'),
    ('e2e-l7-win', 'win11'),
    ('e2e-l7-mgmt', 'fedora'),
    ('e2e-l7-net', 'test-net'),
    ('e2e-l7-tpl', 'fedora-tpl'),
    ('e2e-l7-r102basetampered', 'res-main-tampered'),
    ('e2e-l7-r102prtampered', 'res-pr-tampered'),
    ('e2e-l7-r102prreal', 'res-pr-genuine'),
    ('e2e-l7-c102ebase', 'win-err-main'),
    ('e2e-l7-c102epr', 'win-err-pr'),
    ('e2e.L7Echo', 'test.Echo'),
    ('E2E-L7B-TAMPERED', 'TEST-TAMPERED'),
]


def scrub(t):
    for a, b in SCRUB:
        t = t.replace(a, b)
    return t


def blocks(fn):
    txt = open(P + 'proofs/' + fn).read()
    out = {}
    for m in re.finditer(r'<details><summary>(.*?)</summary>\n(.*?)\n</details>', txt, re.S):
        out[m.group(1)] = m.group(2).strip('\n')
    return out


def cut_mido(body):
    lines = body.split('\n')
    try:
        a = next(i for i, l in enumerate(lines) if l.startswith('Mido - The Secure'))
        b = next(i for i, l in enumerate(lines) if l.startswith('Qubes OS supports.'))
    except StopIteration:
        return body
    n = b - a + 1
    return '\n'.join(lines[:a] + [f'[... {n} lines of mido.sh usage text cut here; full log linked above ...]'] + lines[b + 1:])


def fold(m):
    fn, sub, new = m.group(1), m.group(2), m.group(3)
    bl = blocks(fn)
    keys = [k for k in bl if sub in k]
    assert len(keys) == 1, (fn, sub, keys)
    body = bl[keys[0]]
    if 'tampered tip: main' in keys[0]:
        body = cut_mido(body)
    if new.startswith('CODE:'):
        return new[5:] + '\n\n' + scrub(body)
    return f'<details><summary>{new}</summary>\n\n{scrub(body)}\n\n</details>'


for tpl in glob.glob(P + 'new/*.tpl'):
    t = open(tpl).read()
    t = re.sub(r'\{\{FOLD:([^|]+)\|([^|]+)\|([^}]+)\}\}', fold, t)
    for bad in ('e2e-l7', 'perf2bm', 'aws4', 'L7b', 'l7b-run', '/root/e2e', ' — '):
        if bad in t:
            print('WARN', tpl, bad, [l for l in t.split('\n') if bad in l][:3])
    assert t.count('<details>') == t.count('</details>')
    open(tpl[:-4] + '.md', 'w').write(t)
    print(tpl[:-4] + '.md', len(t), 'chars,', t.count('<details>'), 'folds')
