#!/usr/bin/env bash
set -euo pipefail
R=/srv/qubes-lab/runs/completion-20261212/XL-011
IMG="${1:?usage: run_normal_checks.sh xen44|xen43}"
VM="XL-011-${IMG}-norm"

sh /srv/qubes-lab/tracker/ops/tools/lab-capacity.sh 10
xenlab stop "$VM" >/dev/null 2>&1 || true
trap 'xenlab stop "$VM" >/dev/null 2>&1 || true' EXIT

xenlab start "$VM" "$IMG" release
xenlab copy "$VM" "$R/scripts/xl011-gnttab-normal" /opt/xtf/tests/xl011-gnttab-normal
xenlab copy "$VM" "$R/scripts/dom0_acquire_normal.c" /root/dom0_acquire_normal.c

xenlab ssh "$VM" '
  set -e
  echo "dom0_boot_id=$(cat /proc/sys/kernel/random/boot_id)"
  echo "dom0_ksm=$(cat /sys/kernel/mm/ksm/run)"
  make -C /opt/xtf TESTS=tests/xl011-gnttab-normal -j4
  gcc -O2 -Wall -Wextra /root/dom0_acquire_normal.c -lxenforeignmemory -o /root/dom0_acquire_normal
  for run in 1 2 3; do
    echo "=== Run $run ==="
    /opt/xtf/xtf-runner --results-mode=logfile test-pv64-xl011-gnttab-normal
    /opt/xtf/xtf-runner --results-mode=logfile test-hvm64-xl011-gnttab-normal
    xl create -p /opt/xtf/tests/example/test-hvm64-example.cfg
    DOMID=$(xl domid test-hvm64-example)
    /root/dom0_acquire_normal "$DOMID"
    xl destroy "$DOMID"
  done
' < /dev/null
cp "/srv/qubes-lab/xenlab/run/${VM}/serial.log" "$R/logs/${IMG}-normal-suite-serial.log"
xenlab stop "$VM"
trap - EXIT
