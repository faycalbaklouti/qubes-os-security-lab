#!/bin/bash
set -u
D0=/srv/e2e/LAB/d0
S=/root/e2e-pr49/stage
cd /srv/e2e/LAB
echo "=== run-all start $(date -u +%FT%TZ) kvm_host_boot_id=$(cat /proc/sys/kernel/random/boot_id) ksm_run=$(cat /sys/kernel/mm/ksm/run)"
for arm in base pr rev; do
  ./run-arm.sh "$arm"
  echo "=== run-arm.sh $arm exit=$? $(date -u +%FT%TZ)"
done
"$D0" bash -s <<EOF
flock /root/e2e/LOCK bash -c '
  rpm -Uvh --oldpackage --replacepkgs --noscripts --notriggers "$S/qubes-libvchan-xen-4.2.8-1.fc41.x86_64.rpm"
  echo "dom0 restored: \$(rpm -q qubes-libvchan-xen)"
  rpm -V qubes-libvchan-xen && echo "dom0 rpm -V clean after restore"
  sha256sum /usr/lib64/libvchan-xen.so.1
  echo "\$(date -u +%FT%TZ) RESTORED pr49-test stock qubes-libvchan-xen-4.2.8-1.fc41" >> /root/e2e/SWAP.log
  tail -8 /root/e2e/SWAP.log
'
EOF
echo "RUN_ALL_DONE $(date -u +%FT%TZ)"
