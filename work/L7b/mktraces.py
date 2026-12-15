#!/usr/bin/env python3
"""mktraces.py <out.md> <summary>=<file> ...: collapsed trace blocks for a PR body"""
import sys, re
out = sys.argv[1]
parts = []
for arg in sys.argv[2:]:
    summ, path = arg.split('=', 1)
    txt = open(path, errors='replace').read()
    txt = re.sub(r'\x1b\[[0-9;]*m', '', txt).rstrip()
    for bad in ('perf2bm', 'aws4', '44.255', '54.145'):
        if bad in txt:
            raise SystemExit(f'{path}: contains {bad}')
    parts.append(f'<details><summary>{summ}</summary>\n\n```text\n{txt}\n```\n\n</details>\n')
open(out, 'w').write('\n'.join(parts))
print(out, sum(len(p) for p in parts), 'chars')
