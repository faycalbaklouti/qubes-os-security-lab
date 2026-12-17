#!/bin/bash
set -u
cd /w
rpm --import keys/qubes-master-signing-key.asc keys/qubes-release-4.3-signing-key.asc
echo "== signatures"; for f in rpms/*.rpm; do rpm -K $f; done
echo "== kernel rpm content"; rpm -qlp rpms/kernel-6.18.66-2.qubes.fc41.x86_64.rpm | grep -E "vmlinuz|xen-(evtchn|gntdev|gntalloc|privcmd)|xenfs|/config-" | head
rpm -qp --requires rpms/kernel-6.18.66-2.qubes.fc41.x86_64.rpm | grep -i -E "modules" | head
for v in 4.19.6-9 4.22.0-1.18; do
  rm -rf /root/x; mkdir -p /root/x; cd /root/x
  for p in xen-libs xen-runtime xen-hypervisor xen-licenses; do rpm2cpio /w/rpms/$p-$v.fc41.x86_64.rpm | cpio -idm --quiet; done
  echo "== $v tools"; ls usr/sbin | tr '\n' ' '; echo; ls usr/lib/xen/bin 2>/dev/null | tr '\n' ' '; echo
  for b in usr/sbin/xl usr/sbin/xenstored usr/sbin/xenconsoled usr/lib/xen/bin/xen-init-dom0 usr/bin/xenstore-ls; do
    [ -e "$b" ] && LD_LIBRARY_PATH=/root/x/usr/lib64 ldd $b 2>&1 | awk '{print $1, $3}' ; done | sort -u > /w/live-deps-$v.txt
  grep "not found" /w/live-deps-$v.txt | sort -u
  cd /w
done
