#!/bin/bash
# Driver: for each arm, swap dom0's qubes-libvchan-xen under /root/e2e/LOCK only for
# the dom0 arm and restore the stock package right after (other lanes share this
# host); the VM arms then run with stock dom0, since they test the qube's library.
set -u
D=/root/e2e/RV3V49
S=$D/stage
cd "$D"
echo "=== run-all start $(date -u +%FT%TZ) boot_id=$(cat /proc/sys/kernel/random/boot_id) ksm_run=$(cat /sys/kernel/mm/ksm/run 2>/dev/null || echo n/a)"
swap() {
  local pkg=$1 note=$2
  flock /root/e2e/LOCK bash -c "
    rpm -Uvh --oldpackage --replacepkgs --noscripts --notriggers '$S/$pkg' >/dev/null
    echo \"dom0 now: \$(rpm -q qubes-libvchan-xen) sha256=\$(sha256sum /usr/lib64/libvchan-xen.so.1 | cut -c1-16)\"
    echo \"\$(date -u +%FT%TZ) RESUBMIT-V3-core-vchan-xen SWAP $note -> \$(rpm -q qubes-libvchan-xen) (boot_id \$(cat /proc/sys/kernel/random/boot_id))\" >> /root/e2e/SWAP.log
  "
}
for arm in base pr rev; do
  swap "qubes-libvchan-xen-4.2.8-1.fc41.rv3$arm.x86_64.rpm" "arm=$arm"
  ./run-dom0-arm.sh "$arm"
  swap qubes-libvchan-xen-4.2.8-1.fc41.x86_64.rpm "restore stock after arm=$arm"
  rpm -V qubes-libvchan-xen && echo "dom0 rpm -V clean after restore"
done
for arm in base pr prrfc rev; do
  ./run-vm-arm.sh "$arm"
done
echo "RUN_ALL_DONE $(date -u +%FT%TZ)"
