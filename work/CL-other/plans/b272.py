import re
TARGET = ('QubesOS/qubes-builderv2', 272)
CACHE = '/tmp/opencode/CL-other/items/QubesOS__qubes-builderv2__272.md'
def transform(b, h):
    old = 'Unit tests (`116` pass, same `1` env failure as baseline) also pass.'
    assert b.count(old) == 1
    b = b.replace(old, 'Unit tests: 116 pass, with the same 1 environment failure as on the base commit.', 1)
    blocks = re.findall(r'<details>.*?</details>', b, re.S)
    after = blocks[1]
    L = after.split('\n')
    i = next(k for k, l in enumerate(L) if l.endswith('[qb] Running stages: sign'))
    j = next(k for k, l in enumerate(L) if l.startswith('gpg: Signature made'))
    n = j - i
    new_after = '\n'.join(L[:i] + [f'[... {n} lines of qb sign, re-sign and publish output omitted here; they are in the full file ...]'] + L[j:])
    b = b.replace(after, new_after, 1)
    t = re.findall(r'\[(?:stock|patched)\] Case [A-D] .*', b)
    assert len(t) == 8, t
    ex = ('```text\n' + '\n'.join(t) + '\n[patched] REGRESSION normal sign + re-sign + publish + rpmkeys --checksig: PASS\n```\n\n'
          'The publish step also prints a `metalink.py` "No such file or directory" error, with stock and with this PR alike; '
          'the test checkout lacks that mirror script, and the RPMs and `repomd.xml.asc` are still signed and verified.\n')
    intro = 'Full traces of the runs above (verbatim; lab host names removed):'
    assert b.count(intro) == 1
    b = b.replace(intro, ex + '\n' + intro, 1)
    return re.sub(r'\n{4,}', '\n\n\n', b)
