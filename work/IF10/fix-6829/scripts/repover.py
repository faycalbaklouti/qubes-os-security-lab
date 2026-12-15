import gzip, re, sys, urllib.request, xml.etree.ElementTree as ET
NS={'r':'http://linux.duke.edu/metadata/repo','c':'http://linux.duke.edu/metadata/common'}
want=['qubes-core-dom0','qubes-core-dom0-linux','xen-runtime','xen-libs','xen-hvm-stubdom-linux','xen-hvm-stubdom-linux-full','libvirt-daemon-driver-libxl','qubes-core-admin-client','kernel-qubes-vm','kernel','qubes-core-agent']
for repo in ['current','security-testing','current-testing']:
    base='https://yum.qubes-os.org/r4.3/%s/host/fc41/'%repo
    rm=ET.fromstring(urllib.request.urlopen(base+'repodata/repomd.xml',timeout=60).read())
    loc=[d.find('r:location',NS).get('href') for d in rm.findall('r:data',NS) if d.get('type')=='primary'][0]
    data=gzip.decompress(urllib.request.urlopen(base+loc,timeout=120).read()) if loc.endswith('.gz') else None
    if data is None:
        import subprocess
        raw=urllib.request.urlopen(base+loc,timeout=120).read()
        data=subprocess.run(['zstd','-dc'] if loc.endswith('.zst') else ['xz','-dc'],input=raw,capture_output=True,check=True).stdout
    root=ET.fromstring(data)
    best={}
    for p in root.findall('c:package',NS):
        n=p.find('c:name',NS).text
        if n not in want: continue
        v=p.find('c:version',NS); s='%s-%s'%(v.get('ver'),v.get('rel'))
        best.setdefault(n,[]).append(s)
    print('==',repo, loc)
    for n in want:
        if n in best:
            vs=sorted(set(best[n]), key=lambda x:[int(t) if t.isdigit() else t for t in re.split(r'[.-]',x)])
            print('  %-30s %s'%(n, ' '.join(vs[-3:])))
