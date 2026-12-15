#!/usr/bin/python3
# EXP-U27 finding-01: post-resume window of a t4 run dir.
# Forbidden = c1 packets other than udp-allowed. ICMP is listed separately: established ICMP flows survive
# any rule tightening (covered: tracker advisory 07-MEDIUM, QubesOS/qubes-issues#11321).
import sys, os
D = sys.argv[1]
ev = {}
for line in open(os.path.join(D, 'events.log')):
    p = line.strip().split(' ', 3)
    if len(p) >= 4 and p[2] == 'EVENT':
        ev.setdefault(p[3], float(p[0]))
def evt(prefix):
    return next((v for k, v in ev.items() if k.startswith(prefix)), None)
res = evt('dom0 reachable after resume'); wa = evt('workaround:')
rew = None
for line in open(os.path.join(D, 'qdbwatch-e2e-u27-fwa.log')):
    t, iso, val = line.strip().split(' ', 2)
    if res and float(t) > res - 30 and val != '0000=action=accept':
        rew = (float(t), iso, val); break
arr = {k: [] for k in ('udp-forbidden', 'dns-qubes', 'dns-other', 'tcp-forbidden', 'icmp')}
for line in open(os.path.join(D, 'sniff.log')):
    p = line.strip().split(' ')
    if len(p) < 6 or not p[1].startswith('vif'):
        continue
    t, mark = float(p[0]), ' '.join(p[5:])
    if mark.startswith('U27|e2e-u27-c1|'):
        kind = mark.split('|')[4]
    elif mark.startswith('DNS:') and '.e2e-u27-c1.' in mark:
        kind = 'dns-qubes' if mark[4] == 'q' else 'dns-other'
    elif mark.startswith('TCPSYN'):
        kind = 'tcp-forbidden'
    else:
        continue
    if kind in arr:
        arr[kind].append(t)
print('run:', os.path.basename(os.path.normpath(D)))
print('resume (dom0 reachable): %.3f' % res)
if wa: print('workaround (qvm-firewall --reload) at resume +%.1f s' % (wa - res))
if rew: print('fwa QubesDB rule 0000 changed at %s (resume %+.1f s): %s' % (rew[1], rew[0] - res, rew[2][:70]))
else: print('fwa QubesDB rule 0000: no change after resume within the observation')
for k, ts in arr.items():
    post = [t for t in ts if t >= res]
    print('  %-14s after resume: n=%-5d' % (k, len(post)) + ('  first +%.1f s  last +%.1f s' % (post[0] - res, post[-1] - res) if post else ''))
