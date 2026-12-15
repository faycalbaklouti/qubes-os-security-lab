#!/usr/bin/env python3
import json
import re
import sys

out_dir, fills_path = sys.argv[1], sys.argv[2]
fills = json.load(open(fills_path, encoding='utf-8'))
head = open(f'{out_dir}/SUMMARY.md', encoding='utf-8').read()
body = open(f'{out_dir}/SUMMARY-body.md', encoding='utf-8').read()
tail = open(f'{out_dir}/SUMMARY-tail.md', encoding='utf-8').read()
text = head.rstrip('\n') + '\n' + body.rstrip('\n') + '\n' + tail
for token, value in fills.items():
    text = text.replace(token, value)
left = sorted(set(re.findall(r'\b(?:LIVE_[A-Z0-9_]+|INSTALL_[A-Z]+|MODEL_COUNT|CLEANUP_[A-Z]+)\b', text)))
if left:
    sys.exit(f'unfilled tokens: {left}')
open(f'{out_dir}/SUMMARY.md', 'w', encoding='utf-8').write(text)
print('SUMMARY.md assembled:', len(text.splitlines()), 'lines')
