#!/usr/bin/env python3
"""mk_traces.py <proofdir> "<summary>|<relative file>" ... [--ci "<text>"]  -> writes <proofdir>/traces.md"""
import sys, os, re
d = sys.argv[1]; args = sys.argv[2:]
ci = None
if '--ci' in args:
    i = args.index('--ci'); ci = args[i + 1]; args = args[:i] + args[i + 2:]
out = []
for a in args:
    summ, f = a.split('|', 1)
    t = open(os.path.join(d, f), errors='replace').read().rstrip('\n')
    t = re.sub(r'\n{3,}', '\n\n', t)
    t = '\n'.join(l for l in t.split('\n') if not re.fullmatch(r'#+', l.strip()))
    fence = '````' if '```' in t else '```'
    out.append(f'<details><summary>{summ}</summary>\n\n{fence}\n{t}\n{fence}\n\nFull log: `{f}`\n</details>\n')
if ci:
    out.append(f'<details><summary>Unit tests / CI</summary>\n\n{ci}\n</details>\n')
open(os.path.join(d, 'traces.md'), 'w').write('\n'.join(out))
print(os.path.join(d, 'traces.md'), sum(len(x) for x in out), 'chars')
