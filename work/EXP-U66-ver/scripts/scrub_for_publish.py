#!/usr/bin/env python3
import re
import sys

RULES = [
    (re.compile(r' \(finder item U66-06: [^)]*\)'), ''),
    (re.compile(r'qubes-lab-aws2'), 'analysis-host'),
    (re.compile(r'/srv/lanes/EXP-U66-ver/work/drop2'), './work'),
    (re.compile(r'/srv/lanes/EXP-U66-ver/work/qbg'), './qubes-bsd-guests'),
    (re.compile(r'/srv/lanes/EXP-U66-ver/work/scripts'), './scripts'),
    (re.compile(r'/srv/lanes/EXP-U66-ver/work'), '.'),
    (re.compile(r'/root/completion-20261212/exp-u66-ver'), '/root/work'),
    (re.compile(r'EXP-U66-ver ?'), ''),
    (re.compile(r'e2e-exp-u66-ver-'), 'test-'),
    (re.compile(r'\b[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}\b'), '<boot-id removed>'),
]

src, dst = sys.argv[1], sys.argv[2]
text = open(src, encoding='utf-8', errors='replace').read()
for pattern, repl in RULES:
    text = pattern.sub(repl, text)
open(dst, 'w', encoding='utf-8').write(text)
leftover = re.findall(r'aws\d|e2e1|lab\d|u66|EXP-|/srv/', text, re.I)
print(f'{dst}: {len(text)} bytes, leftover markers: {sorted(set(leftover))}')
