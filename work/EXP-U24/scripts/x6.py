#!/usr/bin/env python3
import json, os, re, subprocess, collections, sys
W='/srv/exp-u24'
xs=json.load(open(W+'/xsa/xsa.json'))[0]['xsas']
cm=json.load(open(W+'/out/xsa-commits.json'))
pid=json.load(open(W+'/out/xsa-patchid.json'))
pt=json.load(open(W+'/out/xen-patchtest.json'))
lpt=json.load(open(W+'/out/linux-xsa-patchtest.json'))
lml=json.load(open(W+'/out/linux-xsa-mainline.json'))
# Qubes XSA tracker
q={}; cur=None
for ln in open(W+'/yum/sec-xsa.yml'):
    m=re.match(r'^- xsa:\s*(\S+)',ln)
    if m: cur={}; q[int(m.group(1))]=cur; continue
    k=re.match(r'^\s+([a-z_]+):\s*(.*)$',ln)
    if k and cur is not None: cur[k.group(1)]=k.group(2).strip()
# subjects of RELEASE-4.19.6 history
G=['git','-C',W+'/xen.git']
subj=set(subprocess.run(G+['log','--format=%s','RELEASE-4.19.6'],capture_output=True,text=True,errors='replace').stdout.splitlines())
def subjects(path):
    try: t=open(path,errors='replace').read()
    except Exception: return []
    out=[]
    for m in re.finditer(r'^Subject: (.*(?:\n[ \t].*)*)',t,re.M):
        s=re.sub(r'\n[ \t]+',' ',m.group(1)).strip(); s=re.sub(r'^\[[^\]]*\]\s*','',s); out.append(s)
    return out
def strong(m,n): return [c for c in cm[m].get(str(n),[]) if c[3]=='strong']
def weak(m,n): return [c for c in cm[m].get(str(n),[]) if c[3]=='weak']
def ver(s):
    s=str(s)
    if 'unstable' in s: return (99,0)
    m=re.match(r'^(\d+)\.(\d+)',s); return (int(m.group(1)),int(m.group(2))) if m else None
def covers(vers,target=(4,19)):
    for r in vers or []:
        vs=[ver(x) for x in r]
        if any(v is None for v in vs): continue
        if (len(vs)==1 and vs[0]==target) or (len(vs)>1 and vs[0]<=target<=vs[-1]): return True
    return False
ANN={ # post-4.19.6 Xen XSAs: (status, where, note)
 509:('NOT-INCLUDED','DoS-only','host memory leak by an HVM qube with a PCI device (default sys-net/sys-usb); stable-4.19 5dd29d6c94'),
 510:('NOT-INCLUDED','DoS-only','host BUG() from an HVM qube whose PCI device has an I/O-port BAR; stable-4.19 aabdb184bb'),
 511:('NOT-INCLUDED','not applicable to Qubes config','only defeats xsm=silo + scrub-domheap setups with PV guests; Qubes builds without XSM; stable-4.19 6dd278418c'),
 512:('NOT-INCLUDED','not applicable to Qubes config','oxenstored only; Qubes builds without OCaml and runs C xenstored'),
 515:('INCLUDED-QUEUE','stable','Qubes patch 0500 since 4.19.6-2 (identical to stable-4.19 d3dbd1d604)'),
 516:('NOT-INCLUDED','not applicable to Qubes config','needs RAM above 5 TiB and a 64-bit PV guest; stable-4.19 5d6c8688e9'),
 517:('NOT-INCLUDED','not applicable to Qubes config','needs grant table v2; Qubes patch 1015 sets max version 1 (xl info: gnttab-v1 only); stable-4.19 6199bad871'),
 518:('NOT-INCLUDED','DoS-only','guest userspace can crash its own guest on Intel; no cross-qube effect; stable-4.19 cae3bfeb1e'),
 519:('NOT-INCLUDED','not applicable to Qubes config','Arm only per advisory'),
 520:('NOT-INCLUDED','DoS-only','page reference leak via GNTTABOP_cache_flush (x86, 4.5-4.20); stable-4.19 3fce8895d9'),
 523:('INCLUDED-QUEUE','stable','Qubes patches 0501-0502 since 4.19.6-3 (QSB-121)'),
 524:('INCLUDED-QUEUE','stable','Qubes patch 0503 since 4.19.6-4, updated in -5; tree identical to stable-4.19 db213afe22+392c0df218 (QSB-123)'),
 525:('INCLUDED-QUEUE','stable','Qubes patches 0504-0506 since 4.19.6-4 (QSB-123)'),
 535:('PENDING','security-testing','Qubes patches 0507-0509 in 4.19.6-6/-7; stable repo still has 4.19.6-5 (QSB-125)'),
 542:('NOT-INCLUDED','DoS-only','guest can crash Xen through emulated VCVTPS2PH; stable-4.19 4f277b418b'),
 543:('PENDING','security-testing','Qubes patch 0510 in 4.19.6-7; stable repo still has 4.19.6-5 (QSB-126)'),
 548:('NOT-INCLUDED','DoS-only','HVM guest crashes host via soft reset (libvirt performs soft resets); stable-4.19 1d0012de0d'),
 549:('NOT-INCLUDED','DoS-only','HVM guest crashes host via vIO-APIC MMIO access; stable-4.19 37d0932fff'),
 550:('NOT-INCLUDED','DoS-only','HVM/PVH guest in 32-bit mode hits BUG(); stable-4.19 272fc1e923'),
 551:('NOT-INCLUDED','DoS-only','PV guest (dom0/stubdomain in Qubes) NULL dereference; stable-4.19 43da705865'),
}
LIN={ # post-6.18-base Linux XSAs: status for kernel 6.18 (stable 6.18.64-1 / testing 6.18.66-2)
 482:('INCLUDED','stable','in 6.18.20; note Qubes VM kernels boot with xen_privcmd.unrestricted'),
 485:('INCLUDED','stable','in 6.18.26'), 487:('INCLUDED','stable','in 6.18.26'),
 522:('INCLUDED','stable','in 6.18.56'),
 526:('INCLUDED','stable','in 6.18.62'), 527:('INCLUDED','stable','in 6.18.62'), 528:('INCLUDED','stable','in 6.18.62'),
 531:('INCLUDED','stable','in 6.18.63'), 532:('INCLUDED','stable','in 6.18.63'),
 544:('PENDING','security-testing','Qubes patches xsa544-linux-1/2 in 6.18.66-2; stable repo has 6.18.64-1 (QSB-129)'),
 545:('NOT-INCLUDED','limited','no stable release yet; needs a PCI device outside PCI segment 0 passed to a PV domain (stubdomain)'),
 546:('PENDING','security-testing','Qubes patch xsa546-linux in 6.18.66-2; stable repo has 6.18.64-1 (QSB-129)'),
 547:('NOT-INCLUDED','DoS-only','no stable release yet; guest crashes the kernel running netback (the net qube)'),
}
OTHER_TITLE=re.compile(r'xapi|xenopsd|tapdisk|varstored|winpv|rbac',re.I)
OLD={ # manual reading of the advisory for rows without a machine match
 1:('INCLUDED-BASE','T4 2011 advisory, no patch file on xenbits; fix predates Xen 4.2'),
 2:('INCLUDED-BASE','T4 2011 advisory, no patch file on xenbits; fix predates Xen 4.2'),
 3:('INCLUDED-BASE','T4 2011 advisory, no patch file on xenbits; fix predates Xen 4.2'),
 4:('N/A','advisory: only Xen 3.3 and earlier'),
 5:('INCLUDED-BASE','T4 advisory: fixed in xen-unstable changeset 23762 (2011)'),
 8:('INCLUDED-BASE','T4 2012 fix shipped together with XSA-7'),
 10:('INCLUDED-BASE','T4 2012 fix, raw diff without subject'),
 11:('N/A','advisory: only Xen 4.0 and 4.1'),
 13:('N/A','advisory: only Xen 4.1'),
 21:('N/A','advisory: only Xen 4.1'),
 28:('N/A','advisory: only Xen 4.1'),
 34:('N/A','advisory: only the 32-bit Xen 4.2 hypervisor'),
 50:('N/A','advisory: only Xen 4.0 and 4.1'),
 124:('N/A','advisory only, no software fix'),
 188:('N/A','advisory: only Xen 4.4'),
 315:('N/A','advisory only (LVI), no patch'),
 366:('N/A','advisory: only the 4.11 backport of XSA-321'),
 387:('N/A','advisory: only Xen 4.13 and older'),
 440:('N/A','advisory: only Xen 4.17 and older (4.18+ not vulnerable)'),
 466:('N/A','fix is in the guest kernel; the Xen-side patch was published for xen-unstable only'),
}
rows=[]
for e in xs:
    n=int(e['xsa']); date=e['public_time'][:10]
    row={'xsa':n,'date':date,'title':e.get('title',''),'cve':e.get('cve',[]),'qubes_affected':q.get(n,{}).get('affected'),'qsb':q.get(n,{}).get('qsb'),'in_qubes_tracker':n in q}
    if e.get('deallocated') or e.get('withdrawn') or n==283 or row['title'].upper().startswith('WITHDRAWN'):
        row.update(component='-',status='UNUSED',evidence='number deallocated/withdrawn',note=''); rows.append(row); continue
    if e.get('cve')==['embargoed'] or 'title' not in e:
        row.update(component='?',status='EMBARGOED',evidence='public '+e['public_time'],note='check after the embargo ends'); rows.append(row); continue
    files=e.get('files',[])
    projs=collections.Counter((f.get('project') or f.get('upstream') or 'other') for f in files)
    t=row['title']
    xen_files=[f for f in files if f.get('project')=='xen']
    has_linux=str(n) in lpt or re.search(r'linux|netback|blkback|pciback|netfront',t,re.I) is not None and not xen_files
    has_qemu=any('qemu' in (f.get('project') or '').lower() for f in files) or re.search(r'qemu',t,re.I) is not None
    parts=[]
    # --- Xen part
    sb=strong('base',n); wb=weak('base',n); pm=pid.get(str(n),{}).get('matched_base',[])
    tt=pt.get(str(n),{}).get('res',{})
    if n in ANN:
        st,where,note=ANN[n]; parts.append(('Xen',st,where,note))
    elif n in OLD:
        st,note=OLD[n]; parts.append(('Xen',st,'4.19.6 tarball' if st!='N/A' else 'not applicable to 4.19',note))
    elif sb or pm or xen_files or (not has_linux and not has_qemu and not OTHER_TITLE.search(t)):
        ev=None
        if tt.get('q-v4.19.6-7','').startswith('present'): ev='T1 patch content reverse-applies on the 4.19.6 tree'
        elif sb: ev='T2 commit tagged XSA-%d in RELEASE-4.19.6 history (%s)'%(n,sb[0][0]) + (' + patch-id' if pm else '')
        elif pm: ev='T2 patch-id identical to commit %s'%pm[0][1][0]
        else:
            sj=[s for f in files for s in subjects(W+'/xsa/files/'+f['name'])]
            hit=[s for s in sj if s in subj]
            if hit: ev='T3 same subject as a commit in RELEASE-4.19.6 history'
            elif wb: ev='T3 XSA number mentioned by commit %s'%wb[0][0]
        if ev: parts.append(('Xen','INCLUDED-BASE','4.19.6 tarball',ev))
        elif xen_files and n>=458 and not any(covers(f.get('versions')) for f in xen_files):
            parts.append(('Xen','N/A','newer branches only','no patch for 4.19: '+','.join(sorted(set('/'.join('-'.join(map(str,v)) for v in (f.get('versions') or [])) for f in xen_files)))))
        elif date<'2024-07-29':
            parts.append(('Xen','INCLUDED-BASE','4.19.6 tarball','T4 advisory predates the 4.19 branch (2024); no machine match'))
        elif not files:
            parts.append(('Xen','N/A','no patch','advisory without patches'))
    # --- Linux part
    if has_linux:
        if n in LIN:
            st,where,note=LIN[n]; parts.append(('Linux',st,where,note))
        else:
            ml=lml.get(str(n),[]); cont=lpt.get(str(n),{}).get('res',{}).get('q66-2','')
            if ml and all(r[2] and all(x[2]=='in-v6.18' for x in r[2]) for r in ml):
                parts.append(('Linux','INCLUDED-BASE','6.18 base',('T1 content present; ' if cont.startswith('present') else '')+'T3 mainline commits with the patch subjects are ancestors of v6.18'))
            elif cont.startswith('present'):
                parts.append(('Linux','INCLUDED-BASE','6.18 base','T1 patch content reverse-applies on the 6.18.66-2 tree'))
            else:
                parts.append(('Linux','INCLUDED-BASE','6.18 base','T4 advisory predates v6.18; no machine match'))
    # --- QEMU part
    if has_qemu:
        qp=[(f.get('project') or '') for f in files]
        if qp and all(p=='qemu-xen-traditional' for p in qp):
            parts.append(('QEMU','N/A','qemu-traditional not built','build_qemutrad 0'))
        else:
            parts.append(('QEMU','INCLUDED-BASE','stubdomain QEMU 9.0.2','T4 advisory (<=2020) predates QEMU 9.0.2 (2024); not content-matched'))
    # --- other products
    if not parts:
        parts.append(('other','N/A','not shipped by Qubes',','.join(sorted(k for k in projs)) or 'XAPI/tapdisk/varstored/WinPV or advisory only'))
    order={'NOT-INCLUDED':0,'PENDING':1,'INCLUDED-QUEUE':2,'INCLUDED-BASE':3,'INCLUDED':3,'N/A':4}
    parts.sort(key=lambda p:order[p[1]])
    aff='-'
    for p in parts:
        if p[0]!='Xen': continue
        if p[1]=='N/A': aff='no'
        elif n in ANN: aff='yes'
        elif strong('r4190',n) or date<'2024-07-30': aff='no (fixed before 4.19.0)'
        else: aff='yes (fixed in 4.19.1-4.19.6)'
    row['affects_419']=aff
    row['parts']=parts
    row['component']='+'.join(p[0] for p in parts)
    row['status']=parts[0][1]
    row['where']='; '.join('%s: %s'%(p[0],p[2]) for p in parts)
    row['evidence']=' | '.join('%s: %s'%(p[0],p[3]) for p in parts)
    rows.append(row)
json.dump(rows,open(W+'/out/xsa-table.json','w'),indent=1)
cnt=collections.Counter(r['status'] for r in rows)
print('total rows',len(rows)); print(cnt)
tier=collections.Counter()
for r in rows:
    for p in r.get('parts',[]):
        m=re.match(r'^(T\d)',p[3]); tier[(p[0],p[1],m.group(1) if m else '-')]+=1
for k in sorted(tier): print('  ',k,tier[k])
print('affects_419:',collections.Counter(r.get('affects_419','-') for r in rows))
print('T4 Xen rows:',[r['xsa'] for r in rows if any(p[0]=='Xen' and p[3].startswith('T4') for p in r.get('parts',[]))])
print('N/A rows:',[(r['xsa'],r['component']) for r in rows if r['status']=='N/A'])
print('not in Qubes tracker (published XSAs):',[r['xsa'] for r in rows if not r['in_qubes_tracker'] and r['status'] not in ('EMBARGOED',)])
print('Qubes says affected=yes but status not included/pending:',[(r['xsa'],r['status']) for r in rows if r['qubes_affected']=='yes' and r['status'] in ('NOT-INCLUDED','N/A')])
print('Qubes tracker tba:',[r['xsa'] for r in rows if r['qubes_affected']=='tba'])
# markdown
def esc(s): return str(s).replace('|','/').replace('\n',' ')
with open(W+'/out/xsa-table.md','w') as f:
    f.write('| XSA | Published | Title | Component | Affects Xen 4.19.x | Status | Where | Evidence | Qubes tracker |\n|---|---|---|---|---|---|---|---|---|\n')
    for r in rows:
        qa=(r['qubes_affected'] or 'not listed')+((' (QSB-'+r['qsb']+')') if r.get('qsb') else '')
        f.write('| %d | %s | %s | %s | %s | %s | %s | %s | %s |\n'%(r['xsa'],r['date'],esc(r['title'])[:80],r['component'],r.get('affects_419','-'),r['status'],esc(r.get('where','')),esc(r['evidence'])[:200],qa))
summary={'rows':len(rows),'status':dict(cnt),'tiers':{'%s/%s/%s'%k:v for k,v in tier.items()},'affects_419':dict(collections.Counter(r.get('affects_419','-') for r in rows))}
json.dump(summary,open(W+'/out/xsa-table-summary.json','w'),indent=1)
print('wrote', W+'/out/xsa-table.md', os.path.getsize(W+'/out/xsa-table.md'))
