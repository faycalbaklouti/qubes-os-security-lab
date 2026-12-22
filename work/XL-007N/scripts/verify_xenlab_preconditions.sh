#!/bin/bash
# Benign xenlab verification of compiled binary preconditions and XTF normal-use
# checks for X44-0039-02 and X44-0040-02 across xen44 (release/debug) and xen43.
# Does not generate or execute any hypervisor crash or UAF trigger.
set -euo pipefail

OUT_DIR=${1:-/srv/qubes-lab/runs/completion-20261212/XL-007N/logs}
mkdir -p "$OUT_DIR"

sh /srv/qubes-lab/tracker/ops/tools/lab-capacity.sh 12

run_check() {
  local vm="$1" image="$2" build="$3" log="$4"
  trap 'xenlab stop "$vm" >/dev/null 2>&1 || true' RETURN
  xenlab start "$vm" "$image" "$build"
  {
    cat "/srv/qubes-lab/xenlab/run/$vm/info"
    cat "/srv/qubes-lab/xenlab/run/$vm/boot"
    xenlab ssh "$vm" 'echo "dom0_boot_id=$(cat /proc/sys/kernel/random/boot_id)"; echo "dom0_ksm_run=$(cat /sys/kernel/mm/ksm/run)"; xl info; xl dmesg | grep -iE "Xen version|Command line|I/O virtualisation"' < /dev/null
    xenlab xtf "$vm" test-hvm64-example
    xenlab xtf "$vm" test-pv64-example
  } > "$OUT_DIR/$log" 2>&1
  xenlab stop "$vm"
  trap - RETURN
}

run_check XL-007N-r44    xen44 release xen44-xenlab-recheck.log
run_check XL-007N-r44dbg xen44 debug   xen44-debug-xenlab-recheck.log
run_check XL-007N-r43    xen43 release xen43-xenlab-recheck.log
