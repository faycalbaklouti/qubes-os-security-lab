#!/usr/bin/env bash
set -euo pipefail

XENLAB=/srv/qubes-lab/xenlab/bin/xenlab
R=/srv/qubes-lab/runs/completion-20261212/XL-037
VM="XL-037-r43"

mkdir -p "$R/logs" "$R/scripts"

{
  echo "utc=$(date -u +%Y-%m-%dT%H:%M:%SZ)"
  echo "hostname=$(hostname)"
  echo "aws_boot_id=$(cat /proc/sys/kernel/random/boot_id)"
  echo "aws_ksm_run=$(cat /sys/kernel/mm/ksm/run)"
  sh /srv/qubes-lab/tracker/ops/tools/lab-capacity.sh 10
} | tee "$R/logs/host-info.log"

grep -q "CAPACITY OK" "$R/logs/host-info.log"

$XENLAB stop "$VM" >/dev/null 2>&1 || true
trap '$XENLAB stop "$VM" >/dev/null 2>&1 || true' EXIT

PORT=$($XENLAB start "$VM" xen43 release)
echo "started $VM on port $PORT"

$XENLAB copy "$VM" "$R/scripts/xl037-gnttab-normal" /opt/xtf/tests/

$XENLAB ssh "$VM" '
  set -euo pipefail
  echo "=== DOM0 RELEASE INFO ==="
  echo "utc=$(date -u +%Y-%m-%dT%H:%M:%SZ)"
  echo "hostname=$(hostname)"
  echo "dom0_boot_id=$(cat /proc/sys/kernel/random/boot_id)"
  echo "dom0_ksm_run=$(cat /sys/kernel/mm/ksm/run)"
  echo "uname=$(uname -a)"
  echo "=== xl info ==="
  xl info
  echo "=== /boot and /usr/lib/debug ==="
  ls -la /boot/xen* /usr/lib/debug/xen-syms*
  echo "=== release .config flags ==="
  grep -E "CONFIG_(DEBUG|INIT_STACK|CC_HAS_AUTO_VAR_INIT|PV=|PV32|SHADOW|GRANT_TABLE|GCC_VERSION)" /usr/src/xen-build/release/.config || true
  echo "=== debug .config flags ==="
  grep -E "CONFIG_(DEBUG|INIT_STACK|CC_HAS_AUTO_VAR_INIT|PV=|PV32|SHADOW|GRANT_TABLE|GCC_VERSION)" /usr/src/xen-build/debug/.config || true
' < /dev/null | tee "$R/logs/xen43-release-info.log"

$XENLAB ssh "$VM" '
  set -euo pipefail
  echo "=== r43 release xen-syms: gnttab_unmap_grant_ref ==="
  objdump -d --disassemble=gnttab_unmap_grant_ref /usr/lib/debug/xen-syms-4.19.6 | awk "NR<=95"
  echo "=== r43 release xen-syms: gnttab_unmap_and_replace ==="
  objdump -d --disassemble=gnttab_unmap_and_replace /usr/lib/debug/xen-syms-4.19.6 | awk "NR<=95"
  echo "=== r43 release xen-syms: unmap_common.constprop.0 (entry) ==="
  objdump -d --disassemble=unmap_common.constprop.0 /usr/lib/debug/xen-syms-4.19.6 | awk "NR<=55"
  echo "=== r43 release xen-syms: unmap_common.constprop.0.cold ==="
  objdump -d --disassemble=unmap_common.constprop.0.cold /usr/lib/debug/xen-syms-4.19.6
  echo "=== r43 debug xen-syms: gnttab_unmap_grant_ref ==="
  objdump -d --disassemble=gnttab_unmap_grant_ref /usr/lib/debug/xen-syms-4.19.6~debug | awk "NR<=95"
  echo "=== r43 debug xen-syms: gnttab_unmap_and_replace ==="
  objdump -d --disassemble=gnttab_unmap_and_replace /usr/lib/debug/xen-syms-4.19.6~debug | awk "NR<=95"
  echo "=== r43 debug xen-syms: unmap_common symbols ==="
  for sym in $(nm /usr/lib/debug/xen-syms-4.19.6~debug | awk "\$3 ~ /^unmap_common(\\.|\$)/ {print \$3}"); do
    echo "--- $sym ---"
    objdump -d --disassemble="$sym" /usr/lib/debug/xen-syms-4.19.6~debug | awk "NR<=90"
  done
' < /dev/null | tee "$R/logs/xen43-xen-syms-codegen.log"

$XENLAB ssh "$VM" '
  set -euo pipefail
  make -C /opt/xtf TESTS=tests/xl037-gnttab-normal -j4
  echo "=== Baseline XTF example ==="
  /opt/xtf/xtf-runner --results-mode=logfile test-pv64-example
  /opt/xtf/xtf-runner --results-mode=logfile test-hvm64-example
  for run in 1 2 3; do
    echo "=== Normal-use run $run (xen43 release) ==="
    /opt/xtf/xtf-runner --results-mode=logfile test-pv64-xl037-gnttab-normal
    /opt/xtf/xtf-runner --results-mode=logfile test-hvm64-xl037-gnttab-normal
  done
' < /dev/null | tee "$R/logs/xen43-release-normal-xtf.log"

$XENLAB dmesg "$VM" > "$R/logs/xen43-release-dmesg.log" || true
cp "/srv/qubes-lab/xenlab/run/${VM}/serial.log" "$R/logs/xen43-release-serial.log"

$XENLAB stop "$VM"
trap - EXIT

{
  echo "utc=$(date -u +%Y-%m-%dT%H:%M:%SZ)"
  $XENLAB list --running
  echo "leftover_disks:"
  ls -la "/srv/qubes-lab/xenlab/run/${VM}/disk.qcow2" 2>&1 || true
  echo "leftover_qemu:"
  pgrep -af "XL-037" || echo "none"
} | tee "$R/logs/cleanup-verify.log"
