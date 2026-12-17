#!/bin/bash
set -u
B=/srv/lanes/EXP-U67-ver/build
mkdir -p $B/shipped && cd $B/shipped
exec > >(tee $B/shipped/extract.log) 2>&1
date -u +%FT%TZ; hostname; cat /proc/sys/kernel/random/boot_id
which rpm2cpio bsdtar zstd unzstd xz 2>/dev/null
scp -q aws:/srv/qubes-lab/runs/completion-20261212/EXP-U67-ver/shipped/xen-hypervisor-4.19.6-9.fc41.x86_64.rpm .
sha256sum xen-hypervisor-4.19.6-9.fc41.x86_64.rpm
rm -rf root && mkdir root && cd root
if which rpm2cpio >/dev/null 2>&1; then rpm2cpio ../xen-hypervisor-4.19.6-9.fc41.x86_64.rpm | cpio -idm --quiet; elif which bsdtar >/dev/null 2>&1; then bsdtar -xf ../xen-hypervisor-4.19.6-9.fc41.x86_64.rpm; fi
find . -type f | head -20
cd $B/shipped
echo "--- repodata check (current-testing)"
base=https://yum.qubes-os.org/r4.3/current-testing/dom0/fc41
curl -fsS --max-time 60 $base/repodata/repomd.xml -o repomd.xml && grep -o -E 'repodata/[^"]*primary\.xml[^"]*' repomd.xml | head -1 > primary.path
p=$(cat primary.path); echo "primary: $p"
curl -fsS --max-time 300 $base/$p -o primary.xml.compressed && file primary.xml.compressed
case "$p" in *.zst) zstd -dc primary.xml.compressed > primary.xml ;; *.gz) gzip -dc primary.xml.compressed > primary.xml ;; *.xz) xz -dc primary.xml.compressed > primary.xml ;; esac
python3 - <<'PY'
import re
x=open('primary.xml',encoding='utf-8',errors='replace').read()
for m in re.finditer(r'<package type="rpm">.*?</package>', x, re.S):
    s=m.group(0)
    if 'xen-hypervisor-4.19.6-9.fc41.x86_64.rpm' in s:
        c=re.search(r'<checksum type="([^"]+)" pkgid="YES">([0-9a-f]+)</checksum>', s)
        print("repodata", c.group(1), c.group(2))
PY
