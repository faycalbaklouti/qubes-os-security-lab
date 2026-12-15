#!/usr/bin/python3
# EXP-U27 finding-01: clock-independent post-resume window. The probe in c1 sends one round (all kinds) every
# 0.1 s and numbers the rounds. While the lab is suspended c1 is paused, so the rounds stop; the arrival gap at
# the upstream qube marks suspend and resume no matter how far the qubes' clocks lag after resume.
# Rounds after the gap that still delivered a forbidden UDP packet = how long the temporary rule outlived resume.
import sys, os
D = sys.argv[1]
rows = []  # (arrival_time_up_clock, seq, kind)
for line in open(os.path.join(D, 'sniff.log')):
    p = line.strip().split(' ')
    if len(p) < 6 or not p[1].startswith('vif'): continue
    m = ' '.join(p[5:])
    if m.startswith('U27|e2e-u27-c1|'):
        f = m.split('|'); rows.append((float(p[0]), int(f[2]), f[4]))
rows.sort()
allowed = [r for r in rows if r[2] == 'udp-allowed']
gap = max(((b[0] - a[0], a, b) for a, b in zip(allowed, allowed[1:])), default=None)
g, before, after = gap
print('run:', os.path.basename(os.path.normpath(D)))
print('largest arrival gap of the allowed flow (suspend): %.1f s by the upstream qube clock; last round before %d, first round after %d' % (g, before[1], after[1]))
forb = sorted(r[1] for r in rows if r[2] == 'udp-forbidden' and r[1] >= after[1])
allow_post = sorted(r[1] for r in allowed if r[1] >= after[1])
if forb:
    print('forbidden UDP rounds after resume: %d (rounds %d..%d) = about %.1f s of sending at 10 rounds/s' % (len(forb), forb[0], forb[-1], (forb[-1] - after[1] + 1) / 10.0))
else:
    print('forbidden UDP rounds after resume: 0')
print('allowed UDP rounds after resume: %d (rounds %d..%d)' % (len(allow_post), allow_post[0], allow_post[-1]) if allow_post else 'allowed rounds after resume: 0')
