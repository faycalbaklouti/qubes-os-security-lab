#!/usr/bin/python3
# Exact totals from the E4 fuzz logs and the E3 log (no estimates).
import re, glob, collections
tot = collections.Counter(); acc = collections.Counter(); viol = 0; runs = 0
for f in sorted(glob.glob('e4-fuzz-seed*.log')):
    for line in open(f, errors='replace'):
        m = re.match(r'(lead|sighdr|mainhdr|payload)\s+mutations\s+(\d+)\s+accepted\s+(\d+)', line)
        if m:
            tot[m.group(1)] += int(m.group(2)); acc[m.group(1)] += int(m.group(3))
        m = re.match(r'ACCEPTED-BUT-DIFFERENT \(invariant violations\): (\d+)', line)
        if m:
            viol += int(m.group(1)); runs += 1
        if 'Traceback' in line or line.startswith('NOTE') or (line.startswith('other outcomes') and '{}' not in line):
            print('UNEXPECTED', f, line.strip()[:200])
print('package runs:', runs)
for r in ('lead', 'sighdr', 'mainhdr', 'payload'):
    print(f'{r:8} mutations {tot[r]:6} accepted {acc[r]:4}')
print('total mutations', sum(tot.values()), 'accepted-but-different outputs', viol)
e0 = []
n = 0
for line in open('e3.log'):
    p = line.split()
    if len(p) >= 5 and re.match(r'\d+:', p[1]) and re.match(r'\d+:', p[2]):
        n += 1
        if p[1].startswith('0:'):
            e0.append(p[0])
print('E3 rows:', n, ' Qubes-signed packages with epoch 0 that share a name with Fedora:', len(e0))
print(', '.join(e0))
