#!/usr/bin/env bash
# Benign baseline & normal-use verification script for XL-056 (X44-0248R-03).
# Collects Xen versions, KSM state, C xenstored default hard/soft quotas,
# and normal-use XTF test-pv64-example output on xen44 (r44) and xen43 (r43),
# then removes all throwaway xenlab VMs.
set -euo pipefail

LANE_DIR="/srv/qubes-lab/runs/completion-20261212/XL-056"
mkdir -p "$LANE_DIR/logs"

for tag in r44 r43; do
  img="xen${tag#r}"
  vm="XL-056-${tag}"
  sh /srv/qubes-lab/tracker/ops/tools/lab-capacity.sh 10
  xenlab start "$vm" "$img" release
  xenlab ssh "$vm" '
    hostname
    cat /proc/sys/kernel/random/boot_id
    cat /sys/kernel/mm/ksm/run
    uname -a
    xl info
    ps -ef | grep "[x]enstored"
    xenstore-control quota
    xenstore-control quota-soft
  ' < /dev/null
  xenlab xtf "$vm" test-pv64-example
  xenlab stop "$vm"
done

xenlab list --running
