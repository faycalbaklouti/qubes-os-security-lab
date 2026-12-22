#!/usr/bin/env bash
set -euo pipefail

OUT_DIR="${1:?usage: verify_baseline.sh <aws_logs_dir>}"
mkdir -p "$OUT_DIR"

echo "=== outer lab host ===" | tee "$OUT_DIR/aws-host-info.log"
{
  echo "hostname=$(hostname)"
  echo "boot_id=$(cat /proc/sys/kernel/random/boot_id)"
  echo "kernel=$(uname -a)"
  echo "ksm_run=$(cat /sys/kernel/mm/ksm/run)"
  sh /srv/qubes-lab/tracker/ops/tools/lab-capacity.sh 10
} | tee -a "$OUT_DIR/aws-host-info.log"

run_image_baseline() {
  local vm="$1"
  local img="$2"
  local prefix="$3"

  echo "=== Starting $vm ($img release) ==="
  sh /srv/qubes-lab/tracker/ops/tools/lab-capacity.sh 10
  xenlab start "$vm" "$img" release | tee "$OUT_DIR/${prefix}-start.log"

  trap 'xenlab stop "'"$vm"'" || true' RETURN

  cp "/srv/qubes-lab/xenlab/run/$vm/info" "$OUT_DIR/${prefix}-run-info.txt"

  {
    echo "=== dom0 boot_id, ksm, uname ==="
    xenlab ssh "$vm" 'echo "dom0_hostname=$(hostname)"; echo "dom0_boot_id=$(cat /proc/sys/kernel/random/boot_id)"; echo "dom0_ksm_run=$(cat /sys/kernel/mm/ksm/run)"; uname -a' < /dev/null
    echo "=== xl info ==="
    xenlab ssh "$vm" 'xl info' < /dev/null
    echo "=== /usr/src xen release .config flags ==="
    xenlab ssh "$vm" 'grep -E "CONFIG_(HVM|SHADOW_PAGING|MEM_SHARING|XSM|DEBUG|PV)(=| is not set)" /usr/src/xen-build/release/.config || true' < /dev/null
    echo "=== stock XTF normal-use tests ==="
    for t in test-pv64-example test-hvm32-example test-hvm64-example; do
      echo "--- xtf $t ---"
      xenlab xtf "$vm" "$t"
    done
  } | tee "$OUT_DIR/${prefix}-normal-use.log"

  xenlab dmesg "$vm" > "$OUT_DIR/${prefix}-dmesg.log" 2>&1 || true
  cp "/srv/qubes-lab/xenlab/run/$vm/serial.log" "$OUT_DIR/${prefix}-serial.log"

  xenlab stop "$vm" | tee "$OUT_DIR/${prefix}-stop.log"
  trap - RETURN
}

run_image_baseline "XL-048-r44" "xen44" "xen44"
run_image_baseline "XL-048-r43" "xen43" "xen43"

echo "=== xenlab list --running ===" | tee "$OUT_DIR/xenlab-running-after.log"
xenlab list --running | tee -a "$OUT_DIR/xenlab-running-after.log"
