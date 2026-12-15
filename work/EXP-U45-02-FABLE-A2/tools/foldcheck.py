import os
import re
import sys

body_path, proof_dir = sys.argv[1], sys.argv[2]
body = open(body_path).read()
blocks = re.findall(r'```\n(.*?)\n```', body, re.S)
corpus = []
for root, _, files in os.walk(proof_dir):
    for name in files:
        if name.endswith(('.png', '.rpm', '.gz', '.bundle')):
            continue
        try:
            corpus.append(open(os.path.join(root, name), errors='replace').read())
        except OSError:
            pass
text = '\n'.join(corpus)
total = found = 0
missing = []
for block in blocks:
    for line in block.split('\n'):
        if not line.strip():
            continue
        total += 1
        if line in text or line.strip() in text:
            found += 1
        else:
            missing.append(line)
print(f'code blocks {len(blocks)}, non-empty lines {total}, verbatim in the proof folder {found}, not found {len(missing)}')
for line in missing:
    print('  NOT FOUND:', line[:160])
