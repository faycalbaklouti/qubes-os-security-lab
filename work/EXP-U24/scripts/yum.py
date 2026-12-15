#!/usr/bin/env python3
import urllib.request, re, gzip, io, subprocess, sys, datetime, os, json
import xml.etree.ElementTree as ET
BASE='https://yum.qubes-os.org/r4.3/%s/dom0/fc41/'
NS={'r':'http://linux.duke.edu/metadata/repo','c':'http://linux.duke.edu/metadata/common','rpm':'http://linux.duke.edu/metadata/rpm'}
want=re.compile(r'^(xen|xen-hypervisor|xen-libs|xen-runtime|kernel|kernel-latest|kernel-qubes-vm|kernel-latest-qubes-vm|kernel-612|kernel-612-qubes-vm|xen-hvm-stubdom-linux|xen-hvm-stubdom-linux-full|qubes-core-dom0-linux|qubes-core-dom0|grub2-xen|grub2-common|grub2-tools|python3-xen|qubes-release|libvirt|libvirt-daemon-xen)$')
def get(u):
    req=urllib.request.Request(u,headers={'User-Agent':'curl/8.5.0'})
    return urllib.request.urlopen(req,timeout=120).read()
out={}
os.makedirs('/srv/exp-u24/yum',exist_ok=True)
for repo in ('current','security-testing','current-testing'):
    base=BASE%repo
    try:
        md=get(base+'repodata/repomd.xml')
    except Exception as ex:
        print(repo,'ERR',ex); continue
    open('/srv/exp-u24/yum/%s-repomd.xml'%repo,'wb').write(md)
    root=ET.fromstring(md)
    rev=root.find('r:revision',NS)
    loc=None
    for d in root.findall('r:data',NS):
        if d.get('type')=='primary':
            loc=d.find('r:location',NS).get('href'); ts=d.find('r:timestamp',NS).text
    raw=get(base+loc)
    fn='/srv/exp-u24/yum/%s-%s'%(repo,os.path.basename(loc))
    open(fn,'wb').write(raw)
    if loc.endswith('.gz'): data=gzip.decompress(raw)
    elif loc.endswith('.zst'): data=subprocess.run(['zstd','-dc',fn],capture_output=True).stdout
    elif loc.endswith('.xz'): data=subprocess.run(['xz','-dc',fn],capture_output=True).stdout
    else: data=raw
    r2=ET.fromstring(data)
    rows=[]
    for p in r2.findall('c:package',NS):
        name=p.find('c:name',NS).text
        if not want.match(name): continue
        v=p.find('c:version',NS); t=p.find('c:time',NS)
        arch=p.find('c:arch',NS).text
        bt=datetime.datetime.utcfromtimestamp(int(t.get('build'))).strftime('%Y-%m-%d %H:%M')
        ft=datetime.datetime.utcfromtimestamp(int(t.get('file'))).strftime('%Y-%m-%d %H:%M')
        rows.append((name,v.get('ver')+'-'+v.get('rel'),arch,bt,ft))
    rows.sort()
    print('=== %s  (repomd revision %s, primary ts %s, %d pkgs total)'%(repo, rev.text if rev is not None else '?', datetime.datetime.utcfromtimestamp(int(float(ts))).strftime('%Y-%m-%d %H:%M'), len(r2.findall('c:package',NS))))
    for r in rows: print('   %-28s %-28s %-7s build %s  file %s'%r)
    out[repo]=rows
json.dump(out,open('/srv/exp-u24/yum/summary.json','w'),indent=1)
