import json
import os
import re
import sys

dirs = sys.argv[2:]
root = sys.argv[1]
pat = re.compile(r'proofs/(%s)/(?:README\.md)?#([A-Za-z0-9_.%%-]+)' % '|'.join(re.escape(d) for d in dirs))
hits = []
for base, _sub, files in os.walk(root):
    if '/.git' in base:
        continue
    for f in files:
        if not f.endswith(('.md', '.json', '.txt', '.html')):
            continue
        p = os.path.join(base, f)
        try:
            text = open(p, encoding='utf-8', errors='replace').read()
        except OSError:
            continue
        for m in pat.finditer(text):
            hits.append((os.path.relpath(p, root), m.group(1), m.group(2)))
for h in sorted(set(hits)):
    print('%s -> %s#%s' % h)
print('anchor links found: %d' % len(set(hits)))
