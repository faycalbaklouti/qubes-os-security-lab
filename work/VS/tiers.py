import os,re,glob
os.chdir('/srv/qubes-lab/tracker/proofs')
for d in sorted(glob.glob('*/')):
    d=d.rstrip('/')
    fs=glob.glob(d+'/README.md')+glob.glob(d+'/*/README.md')
    t=' '.join(open(f,encoding='utf-8',errors='replace').read() for f in fs)
    low=t.lower()
    if re.search(r'real hardware|bare[- ]metal',low): tier='bare-metal live'
    elif re.search(r'nested qubes|nested-kvm qubes|nested lab|nested .*qubes os 4\.3|lab dom0',low): tier='nested-lab live'
    elif re.search(r'kvm (vm|guest)|guest kernel|booted .*(kvm|qemu)|nested host|freebsd|windows .*vm|debian 13\.\d+ kvm',low): tier='real other-OS or VM live'
    elif re.search(r'harness|unit test|asan|pytest|container|namespace',low): tier='harness or unit only'
    else: tier='unclear'
    title=(t.split('\n',1)[0])[:120]
    print(f"{d}\t{tier}\t{title}")
