#!/usr/bin/python3
# E3: which Qubes-signed packages installed in dom0 share a name with a Fedora 41 package,
# and would dom0's "dnf upgrade" prefer the Fedora-signed build (higher EVR)?
import subprocess, rpm, collections
qubes = {}
for l in open('/work/dom0-pkgs.txt'):
    n, e, v, r, a, srpm, sig = l.rstrip('\n').split('|')
    if sig.endswith('1c3d9b627f3fada4'):
        qubes[n] = (e, v, r, a, srpm)
names = sorted(qubes)
out = subprocess.run(['dnf', '-q', 'repoquery', '--repo=fedora', '--repo=updates', '--repo=updates-testing',
                      '--qf', '%{name}|%{epoch}|%{version}|%{release}|%{arch}|%{repoid}\n'] + names,
                     capture_output=True, text=True)
fed = collections.defaultdict(list)
for l in out.stdout.splitlines():
    p = l.split('|')
    if len(p) == 6 and p[4] in ('x86_64', 'noarch'):
        fed[p[0]].append(p[1:])
print(f"Qubes-signed packages installed in dom0: {len(names)}; of these also present in Fedora 41 repos: {len(fed)}")
print(f"{'package':38} {'dom0 (Qubes-signed)':34} {'best Fedora 41 build':34} repo            dnf prefers")
higher = []
for n in names:
    if n not in fed: continue
    qe, qv, qr, qa, _ = qubes[n]
    best = max(fed[n], key=lambda f: __import__('functools').cmp_to_key(rpm.labelCompare)((f[0], f[1], f[2])))
    c = rpm.labelCompare((best[0], best[1], best[2]), (qe, qv, qr))
    verdict = 'FEDORA (higher EVR)' if c > 0 else ('same' if c == 0 else 'Qubes')
    if c > 0: higher.append(n)
    print(f"{n:38} {qe+':'+qv+'-'+qr:34} {best[0]+':'+best[1]+'-'+best[2]:34} {best[4]:15} {verdict}")
print("\nFedora-signed build has the higher EVR for:", ', '.join(higher) or 'none')
