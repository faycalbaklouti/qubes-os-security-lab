#!/bin/bash
set -u
V=/srv/qubes-lab/runs/completion-20261212/EXP-U67-ver
Q=$V/src/qubes-vmm-xen.git
R=/srv/qubes-lab/runs/completion-20261212
exec > >(tee $V/logs/07-xsa552-dups-n01.log) 2>&1
date -u +%FT%TZ; hostname; cat /proc/sys/kernel/random/boot_id
mkdir -p $V/logs/xsa552 && cd $V/logs/xsa552
for f in xsa552-4.19-1.patch xsa552-4.19-2.patch xsa552.meta advisory-552.txt; do
  u=https://xenbits.xen.org/xsa/$f; [ $f = advisory-552.txt ] && u=https://xenbits.xen.org/xsa/advisory-552.txt
  curl -fsS -o $f $u && echo "fetched $f $(sha256sum $f | cut -c1-64)" || echo "fetch failed $f"
done
echo "Qubes 0513: $(sha256sum $V/src/vmm-r43/0513-xsa552-4.19-1.patch | cut -c1-64)"
echo "Qubes 0514: $(sha256sum $V/src/vmm-r43/0514-xsa552-4.19-2.patch | cut -c1-64)"
cmp -s xsa552-4.19-1.patch $V/src/vmm-r43/0513-xsa552-4.19-1.patch && echo "0513 == xsa552-4.19-1 byte-for-byte" || echo "0513 DIFFERS"
cmp -s xsa552-4.19-2.patch $V/src/vmm-r43/0514-xsa552-4.19-2.patch && echo "0514 == xsa552-4.19-2 byte-for-byte" || echo "0514 DIFFERS"
grep -m3 -n -i -E "^ +Xen Security Advisory|time area|vcpu" advisory-552.txt | head -5
echo "######## N01: qubes-vmm-xen main patch list vs XSA-552"
git -C $Q ls-tree --name-only main | grep -i -E "xsa55|xsa54" ; echo "main HEAD $(git -C $Q log -1 --format='%h %cd' main)"
git -C $Q log --oneline -3 main
echo "######## D01 held item"
ls -la $R/JUDGE-QUEUE/held/XKe2e2-xen-02-vcpu-time-remote-update.md && head -12 $R/JUDGE-QUEUE/held/XKe2e2-xen-02-vcpu-time-remote-update.md
echo "######## D03 11327-09 and D04 h10-02 / Advisory 22 in the tracker"
cd /srv/qubes-lab/tracker
grep -rIl -E "11327-09" --exclude-dir=.git --exclude-dir=work . | head -5
grep -rIl -i -E "h10-02" --exclude-dir=.git --exclude-dir=work . | head -5
ls advisories/*/ 2>/dev/null | grep -E "^22-|22-" | head -3; ls advisories/*/*22-* 2>/dev/null | head -3
