#!/usr/bin/env python3
import sys

path = sys.argv[1]
keep_prefixes = tuple(sys.argv[2:])
kept, keep = [], True
for line in open(path, encoding='utf-8').read().splitlines():
    if line.startswith('### '):
        keep = line[4:].startswith(keep_prefixes)
    if keep:
        kept.append(line)
open(path, 'w', encoding='utf-8').write('\n'.join(kept) + '\n')
print('kept sections:', [l[4:60] for l in kept if l.startswith('### ')])
