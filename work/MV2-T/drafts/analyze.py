#!/usr/bin/env python3
"""Summarize MV2-T firewall case outputs: probe results, packets that left the firewall, key console lines."""
import os, re, sys, json
base = sys.argv[1]  # e2e/fw/out
res = {}
for case in sorted(os.listdir(base)):
    p = os.path.join(base, case, 'run.txt')
    if not os.path.isfile(p):
        continue
    txt = open(p, errors='replace').read()
    sec = None; probes = []; pkts = []; dns = []
    for line in txt.splitlines():
        if line.startswith('--- probes from'): sec = 'p'; continue
        if line.startswith('--- waiting'): sec = None; continue
        if line.startswith('--- packets from the firewall'): sec = 'k'; continue
        if line.startswith('--- DNS queries'): sec = 'd'; continue
        if line.startswith('--- firewall console'): sec = None; continue
        if sec == 'p' and '->' in line: probes.append(re.sub(r'\s+', ' ', line.strip()))
        elif sec == 'k' and re.match(r'^\d+\.\d+ ', line): pkts.append(line)
        elif sec == 'd' and 'dns-' in line: dns.append(line)
    flows = []
    for l in pkts:
        m = re.match(r'^\S+ \S+ (\w+) [\d.]+(?::(\d+))? > ([\d.]+)(?::(\d+))?(.*)$', l)
        if not m: continue
        proto, sp, dst, dp, rest = m.groups()
        fl = re.search(r'flags=(\w+)', rest)
        key = f"{proto} {dst}" + (f":{dp}" if dp else '') + (f" {fl.group(1)}" if fl else '')
        flows.append(key)
    uniq = []
    for k in flows:
        if k not in uniq: uniq.append(k)
    cons = os.path.join(base, case, 'fw-console.txt')
    keyl = []
    if os.path.isfile(cons):
        for l in open(cons, errors='replace'):
            if re.search(r'Ignoring rule|Could not resolve|could not resolve|No uplink interface|dropping as if|dropping the packet|No output interface', l):
                s = re.sub(r'^\[[^\]]*\] ', '', l.strip())
                s = re.sub(r'^\S+: ', '', s)
                if s not in keyl: keyl.append(s)
    res[case] = {'probes': probes, 'flows': uniq, 'n_packets': len(pkts), 'dns_log': dns, 'console': keyl[:8]}
json.dump(res, open(sys.argv[2], 'w'), indent=1)
for case, r in res.items():
    print(f"## {case}: {r['n_packets']} packets")
    for p in r['probes']: print('   probe ' + p)
    print('   left the firewall: ' + '; '.join(r['flows'][:14]) + (' ...' if len(r['flows']) > 14 else ''))
    for d in r['dns_log'][:6]: print('   dns ' + d.split(' ', 1)[1])
    for c in r['console']: print('   console ' + c[:150])
