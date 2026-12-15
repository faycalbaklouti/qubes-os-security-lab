#!/bin/bash
# H2 lane, read-only: guest view of the MTRRs of the HVM qube sys-net,
# to compare with the record returned by xen-hvmctx (hvm_save_mtrr_msr).
for d in sys-net sys-usb; do
  echo "== $d: /proc/mtrr inside the guest"
  timeout 40 qvm-run -p --no-gui -u root $d 'cat /proc/mtrr' 2>&1 | head -10
done
echo "== hvmloader output in console logs"
ls /var/log/xen/console/ 2>/dev/null | grep -E 'sys-(net|usb)' | head
grep -h -a "var MTRRs" /var/log/xen/console/*sys-net* /var/log/xen/console/*sys-usb* 2>/dev/null | tail -4
