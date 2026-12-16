#!/bin/bash
# Remove everything setup.sh and the arms created; leave dom0's stock package.
set -u
for q in $(qvm-ls --raw-list --tags rv3v49 2>/dev/null); do
  qvm-kill "$q" 2>/dev/null || true
  qvm-remove -f "$q" && echo "removed $q"
done
rm -f /etc/qubes/policy.d/20-rv3v49.policy
for k in 6.18.64-1.fc41-rv3ioctl 6.18.64-1.fc41-rv3ioctl-r 6.18.64-1.fc41-rv3-r; do
  rm -rf "/var/lib/qubes/vm-kernels/$k" && echo "removed kernel dir $k"
done
echo "left tagged qubes: $(qvm-ls --raw-list --tags rv3v49 2>/dev/null | wc -l); dom0 $(rpm -q qubes-libvchan-xen); $(rpm -V qubes-libvchan-xen && echo rpm -V clean)"
echo "$(date -u +%FT%TZ) RESUBMIT-V3-core-vchan-xen END: removed qubes rv3v49-*, kernel dirs 6.18.64-1.fc41-rv3*, policy 20-rv3v49.policy; dom0 $(rpm -q qubes-libvchan-xen) (boot_id $(cat /proc/sys/kernel/random/boot_id))" >> /root/e2e/SWAP.log
