#!/usr/bin/env python3
import re
import sys

EDIT = re.compile(r'^(DELETE|REPLACE)\s+"(.+?)"(?:\s+WITH\s+"(.*?)")?\s+because\b', re.M)

answer_path, pages = sys.argv[1], sys.argv[2:]
edits = EDIT.findall(open(answer_path).read())
texts = {p: open(p).read() for p in pages}
missing = 0
for kind, old, new in edits:
    hits = [p for p in pages if old in texts[p]]
    for p in hits:
        texts[p] = texts[p].replace(old, '' if kind == 'DELETE' else new)
    if not hits:
        missing += 1
    print(f"{kind:7} {len(hits)} file(s) {', '.join(h.split('/')[-2] if h.endswith('README.md') else h.split('/')[-1] for h in hits)} :: {old[:70]}")
for p, t in texts.items():
    open(p, 'w').write(re.sub(r'\n{3,}', '\n\n', t))
print(f"{len(edits)} edits, {missing} not found")
