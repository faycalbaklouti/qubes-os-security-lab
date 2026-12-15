#!/usr/bin/env python3
# mktraces.py <proof_dir> <out> <summary>=<log path relative to proof_dir> ...
import re, sys
ansi = re.compile(r'\x1b\[[0-9;]*[A-Za-z]')
proof, out = sys.argv[1], sys.argv[2]
parts = ['Full verbatim logs of the runs (terminal color codes removed). Raw files are in `logs/` next to this file.', '']
for arg in sys.argv[3:]:
    summary, rel = arg.split('=', 1)
    text = ansi.sub('', open(f'{proof}/{rel}', encoding='utf-8', errors='replace').read()).replace('\r', '').rstrip('\n')
    parts += ['<details><summary>' + summary + '</summary>', '', '```', text, '```', '', '</details>', '']
open(out, 'w').write('\n'.join(parts))
print(out, len('\n'.join(parts)), 'chars')
