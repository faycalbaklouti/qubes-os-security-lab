#!/bin/bash
# H2 lane, read-only: compare the MTRR record Xen saves for a running HVM qube
# (xen-hvmctx = XEN_DOMCTL_gethvmcontext -> hvm_save_mtrr_msr) with what the
# guest itself sees in /proc/mtrr. Nothing is changed.
echo "== versions"; rpm -q xen-hypervisor xen-runtime 2>&1; xl info | grep -E '^xen_(version|extra)'
X=$(ls /usr/lib/xen/bin/xen-hvmctx /usr/lib64/xen/bin/xen-hvmctx /usr/sbin/xen-hvmctx /usr/bin/xen-hvmctx 2>/dev/null | head -1)
echo "xen-hvmctx: ${X:-not found}"
for d in sys-net sys-usb; do
  id=$(xl domid $d 2>/dev/null) || continue
  echo "== $d domid=$id type=$(xl list -l $d 2>/dev/null | grep -m1 '\"type\"')"
  echo "-- saved HVM context (MTRR record):"
  [ -n "$X" ] && timeout 20 $X $id 2>&1 | grep -i -A12 'mtrr' | head -30
  echo "-- guest view (/proc/mtrr):"
  timeout 30 qvm-run -p --no-gui --user root $d 'cat /proc/mtrr; grep -m1 "model name" /proc/cpuinfo' 2>&1 | head -12
done
echo "== hvmloader lines in guest console logs"
grep -h "var MTRRs" /var/log/xen/console/guest-sys-net*.log /var/log/xen/console/guest-sys-usb*.log 2>/dev/null | tail -4
