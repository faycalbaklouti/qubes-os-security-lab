#!/usr/bin/python3
# usage: window3.py <t4 run dir>   (runs with d0watch-fwa-qdb.log, i.e. runs 3c, 4, 5)
import sys, os, re
D = sys.argv[1]
ev = []
for line in open(os.path.join(D, 'events.log')):
    p = line.strip().split(' ', 3)
    if len(p) >= 4 and p[2] == 'EVENT': ev.append((float(p[0]), p[3]))
def evt(prefix):
    return next((t for t, e in ev if e.startswith(prefix)), None)
add = evt('add temporary rule'); exp = int(re.search(r'expire=\+(\d+)', next(e for t, e in ev if e.startswith('add temporary rule'))).group(1))
susp = evt('systemctl suspend requested'); res = evt('dom0 reachable after resume'); wa = evt('workaround:')
import glob, datetime
for l0 in glob.glob(os.path.join(D, '*-L0.log')):
    for line in open(l0):
        m = re.match(r'(\S+Z) L0: QMP system_wakeup', line)
        if m: res_l0 = datetime.datetime.strptime(m.group(1), '%Y-%m-%dT%H:%M:%SZ').replace(tzinfo=datetime.timezone.utc).timestamp(); print('resume time taken from the QMP wake-up on L0 (%s); dom0 answered ssh %.0f s later' % (m.group(1), res - res_l0)); res = res_l0
import math
done = evt('done')
# qvm-firewall stores expire=+N as whole seconds (strftime('%s') of now+N, taken between the two events)
wall_end = math.floor(add + exp) if math.floor(add + exp) == math.floor(done + exp) else add + exp
clk = {}
for line in open(os.path.join(D, 'clocks.txt')):
    tag = line.split(' 20')[0].replace('tag=', '')
    m = re.search(r'monotonic=([\d.]+) boottime=([\d.]+)', line)
    if m: clk[tag] = float(m.group(2)) - float(m.group(1))
booked = clk.get('post-resume', 0) - clk.get('systemctl suspend requested', 0)
rew = None
wf = 'd0watch-fwa-qdb.log' if os.path.exists(os.path.join(D, 'd0watch-fwa-qdb.log')) else 'qdbwatch-e2e-u27-fwa.log'
for line in open(os.path.join(D, wf)):
    p = line.strip().split(' ', 2)
    rest = p[2].split(' ', 1)[1] if p[2].startswith('up=') else p[2]
    if float(p[0]) > add + 2 and not rest.endswith('0000=action=accept'):
        rew = (float(p[0]), rest); break
hidden = None
for line in open(os.path.join(D, 'qvm-firewall-view.log')):
    t = float(line.split(' ')[0])
    if t > add + 2 and ' - - - - - +' not in line:
        hidden = t; break
start = max(wall_end, res)
kinds = {'udp-forbidden': [], 'dns-qubes': [], 'dns-other': [], 'tcp-syn': []}
for line in open(os.path.join(D, 'sniff.log')):
    p = line.strip().split(' ')
    if len(p) < 6 or not p[1].startswith('vif'): continue
    m = p[5]
    if m.startswith('U27|e2e-u27-c1|') and m.endswith('|udp-forbidden'): kinds['udp-forbidden'].append(float(p[0]))
    elif m.startswith('DNS:q') and '.e2e-u27-c1.' in m: kinds['dns-qubes'].append(float(p[0]))
    elif m.startswith('DNS:o') and '.e2e-u27-c1.' in m: kinds['dns-other'].append(float(p[0]))
    elif p[3] == 'p6' and m.startswith('TCPSYN:'): kinds['tcp-syn'].append(float(p[0]))
forb = kinds['udp-forbidden']
after = [t for t in forb if t >= start]
print('run:', os.path.basename(os.path.normpath(D)))
vf = os.path.join(D, 'core-dom0-version.txt')
print('package: ' + (open(vf).read().split()[0] if os.path.exists(vf) else 'not recorded in this run directory, see PACKAGE-NOTE.md'))
print('sleep booked by dom0 across the suspend: %.1f s (boottime - monotonic grew by this much)' % booked)
print('rule added %.1f, expire=+%d -> wall-clock end %.1f' % (add, exp, wall_end))
print('suspend requested %.1f; resume reference %.1f' % (susp, res))
print('rule end relative to resume: %+.1f s' % (wall_end - res))
if hidden: print('dom0 view (qvm-firewall list) without the temporary rule from %+.1f s after resume' % (hidden - res))
if wa: print('workaround (qvm-firewall --reload) at resume %+.1f s' % (wa - res))
print('net qube QubesDB rule 0000 rewritten (%s) at resume %+.1f s = %+.1f s from the rule end -> %s' % ('dom0 clock' if wf.startswith('d0') else 'fwa clock', rew[0] - res, rew[0] - wall_end, rew[1][-60:]) if rew else 'net qube QubesDB rule 0000: not rewritten within the observation')
if after:
    print('forbidden UDP from c1 reaching upstream after the rule had ended (from %+.1f s after resume): n=%d, last at resume %+.1f s = %.1f s after the rule end' % (start - res, len(after), after[-1] - res, after[-1] - wall_end))
else:
    print('forbidden UDP from c1 reaching upstream after the rule had ended: n=0')
for k, ts in kinds.items():
    a = [t for t in ts if t >= start]
    print('  %-14s after the rule end: n=%d%s' % (k, len(a), (', last %.1f s after the rule end' % (a[-1] - wall_end)) if a else ''))
