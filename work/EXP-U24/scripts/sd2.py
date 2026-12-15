#!/usr/bin/env python3
# Lead only: kernel CVEs whose 6.6.y fix is newer than 6.6.44 in the stubdomain's packet-forwarding path.
import json, glob, re, collections
W='/srv/exp-u24'
groups={'net/bridge/':'bridge','drivers/net/tun.c':'tun','drivers/net/tap.c':'tap','drivers/net/xen-netfront.c':'netfront','net/core/skbuff.c':'skbuff','net/core/dev.c':'net core dev','net/core/gro.c':'gro','net/packet/':'af_packet','net/ethernet/':'ethernet','net/llc/':'llc','net/802/':'802 (stp/garp)'}
rows=[]
for f in glob.glob(W+'/vulns/cve/published/*/*.json'):
    try: d=json.load(open(f))
    except Exception: continue
    c=d['containers']['cna']; files=set(); fix=None
    for a in c.get('affected',[]):
        for pf in a.get('programFiles',[]) or []: files.add(pf)
        for v in a.get('versions',[]):
            if v.get('status')=='unaffected' and v.get('lessThanOrEqual')=='6.6.*': fix=v.get('version')
    if not fix: continue
    m=re.match(r'^6\.6\.(\d+)$',fix)
    if not m or int(m.group(1))<=44: continue
    g=sorted(set(lbl for p,lbl in groups.items() for x in files if x.startswith(p)))
    if g: rows.append((int(m.group(1)),d['cveMetadata']['cveId'],','.join(g),c.get('title','')))
rows.sort()
cnt=collections.Counter()
for r in rows:
    for g in r[2].split(','): cnt[g]+=1
print('kernel CVEs with a 6.6.y fix after 6.6.44, by area (not reviewed for reachability or config):')
for k,v in cnt.most_common(): print('  %-18s %d'%(k,v))
print('total distinct CVEs:',len(rows))
print('== bridge, tun/tap, netfront, af_packet entries')
for r in rows:
    if any(k in r[2] for k in ('bridge','tun','tap','netfront','af_packet','llc','802')): print('  6.6.%-4d %-16s %-18s %s'%(r[0],r[1],r[2],r[3][:95]))
json.dump(rows,open(W+'/out/stubdom-netpath-cves-lead.json','w'),indent=1)
