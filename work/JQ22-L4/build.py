#!/usr/bin/env python3
"""Build new PR bodies from tpl/<repo>_<n>.md, pulling trace blocks from proof/<dir>/traces.md.

Placeholder syntax (own line):  @@FOLD <proofdir> | <summary prefix in traces.md> | <new summary>@@
Placeholder for a proof link:   @@PROOF <proofdir>@@  -> README permalink
"""
import re, sys, os, json

SHAS = {
    'QubesOS__qubes-core-admin__997': '96ebb97936247408b6c9b046cd33b8de439a3790',
    'QubesOS__qubes-core-admin__999': 'ff0aa22d5a7c5e353633dd0a1e071cc5b27d59d7',
    'QubesOS__qubes-core-admin__1000': 'f6515d33d66fd6cc8967e0c3789ef486ec9d4463',
    'QubesOS__qubes-core-admin__1011': '3b7df6851104cfac038f3d70ed2baee8dc825422',
    'QubesOS__qubes-core-admin__1015': '746360e143b384d4eac136cd1883124e0c865d82',
    'QubesOS__qubes-core-agent-linux__703': 'eceb2105240e03d545037b34fd298424d7b021b6',
    'QubesOS__qubes-core-agent-linux__704': 'd47653634b869a7b2feed68804ae33acbd801bfe',
    'QubesOS__qubes-core-agent-linux__705': '2f62d357427cafe4b8283f1458affb3e3011b54a',
    'QubesOS__qubes-core-agent-linux__706': '0b76d743eef51cda9650b83d8362fd463b2e44bc',
    'QubesOS__qubes-core-agent-linux__709': '50e99ad3d62f9957575f96ec7b649424de2fda17',
    'QubesOS__qubes-core-agent-linux__710': '93dc0d123fed1a986d58c7b78d8b26780d1f90ff',
    'QubesOS__qubes-core-agent-linux__711': '45bb8ffe83c50a19f3171df1a3eb1cefc30ea542',
}
TRK = 'https://github.com/faycalbaklouti/qubes-os-security-lab/blob'
SCRUB = [('e2e-l4-', 'test-'), ('e2el4', 'testcnt'), ('.l4pr', '.pr'), ('br-l4', 'br-test'),
         ('l4tag', 'newtag'), ('l4-ok', 'test-ok')]
BAD = re.compile(r'e2e|l4pr|perf3bm|\blane|aws|lab2|lab3|e2e1|<local-dispvm>', re.I)


def scrub(s):
    for a, b in SCRUB:
        s = s.replace(a, b)
    return s


def blocks(d):
    t = open(f'proof/{d}/traces.md').read()
    out = []
    for m in re.finditer(r'<details><summary>(.*?)</summary>\n(.*?)</details>', t, re.S):
        out.append((m.group(1), m.group(2)))
    return out


def fold(d, prefix, newsum):
    if ' + ' in prefix:
        parts = []
        for pre in prefix.split(' + '):
            f = fold(d, pre, 'x')
            parts.append(f.split('</summary>\n\n', 1)[1].rsplit('\n\n</details>', 1)[0])
        return f'<details><summary>{newsum}</summary>\n\n' + '\n\n'.join(parts) + '\n\n</details>'
    for s, body in blocks(d):
        if s.startswith(prefix):
            def fl(m):
                p = m.group(1)
                return f'Full log: [{p.split("/")[-1]}]({TRK}/{SHAS[d]}/proofs/{d}/{p})'
            body = re.sub(r'Full log: `([^`]+)`', fl, body)
            body = scrub(body).strip('\n')
            return f'<details><summary>{newsum}</summary>\n\n{body.lstrip()}\n\n</details>'
    raise SystemExit(f'no block {prefix!r} in {d}')


def build(name):
    tpl = open(f'tpl/{name}.md').read()
    def rep_fold(m):
        d, pre, ns = [x.strip() for x in m.group(1).split('|')]
        return fold(d, pre, ns)
    tpl = re.sub(r'^@@FOLD (.*?)@@$', rep_fold, tpl, flags=re.M)
    tpl = re.sub(r'@@PROOF (\S+)@@', lambda m: f'{TRK}/{SHAS[m.group(1)]}/proofs/{m.group(1)}/README.md', tpl)
    tpl = re.sub(r'@@LOG (\S+) (\S+)@@', lambda m: f'{TRK}/{SHAS[m.group(1)]}/proofs/{m.group(1)}/{m.group(2)}', tpl)
    body = tpl.rstrip('\n') + '\n'
    # checks
    assert body.rstrip().endswith('Written with AI assistance.'), name
    assert body.count('<details>') == body.count('</details>'), name
    assert body.count('```') % 2 == 0, name
    assert len(body) < 65000, (name, len(body))
    nofold = re.sub(r'https?://\S+', '', body)
    bad = BAD.findall(nofold)
    if bad:
        print('WARN internal names', name, set(bad))
    assert '—' not in body, name
    os.makedirs('out', exist_ok=True)
    open(f'out/{name}.md', 'w').write(body)
    above = body.split('<details>')[0]
    print(f'{name}: {len(body)} chars, folds={body.count("<details>")}, above-fold lines={above.count(chr(10))}')


if __name__ == '__main__':
    for n in sys.argv[1:]:
        build(n)
