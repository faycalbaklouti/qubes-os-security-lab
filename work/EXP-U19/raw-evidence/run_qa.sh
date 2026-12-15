#!/bin/bash
set -euo pipefail
BASE=/srv/qubes-lab/runs/completion-20261212/EXP-U19
RO_VM=/srv/qubes-lab/runs/completion-20261212/XK-e2e/vm
LOGS="$BASE/logs"
PORT=22961
SSH="ssh -i $RO_VM/vmkey -o BatchMode=yes -o StrictHostKeyChecking=no -o UserKnownHostsFile=/dev/null -o ConnectTimeout=5 -p $PORT root@127.0.0.1"
HOST_INFO="host=$(hostname) host_boot_id=$(cat /proc/sys/kernel/random/boot_id) host_ksm=$(cat /sys/kernel/mm/ksm/run 2>/dev/null || echo 0)"
CMDLINE="dom0_mem=1536M,max:1536M dom0_max_vcpus=4 console=com1 com1=115200,8n1 loglvl=info guest_loglvl=all iommu=1,verbose noreboot"

cleanup() {
  for v in qa_patched_debugn qa_patched_debugy; do
    "$BASE/vm_ctl.sh" stop "$v" 2>/dev/null || true
  done
}
trap cleanup EXIT

run_variant() {
  local xentag="$1"
  local inst="qa_${xentag//-/_}"
  "$BASE/vm_ctl.sh" start "$inst" "$PORT" "$xentag" "$CMDLINE" 4096

  tar -C "$BASE/xtf" -cf - tests/expu19-stubdom-qa tests/expu19-timer-qa tests/selftest | \
    $SSH "mkdir -p /root/expu19/xtf && tar -C /root/expu19/xtf -xf -"
  scp -i "$RO_VM/vmkey" -o BatchMode=yes -o StrictHostKeyChecking=no -o UserKnownHostsFile=/dev/null -P "$PORT" \
    "$BASE/expu19_set_target" root@127.0.0.1:/root/expu19/expu19_set_target >/dev/null

  echo "$HOST_INFO" > "$LOGS/${xentag}-dom0.log"
  $SSH 'bash -s' << 'DOM0' >> "$LOGS/${xentag}-dom0.log" 2>&1
set -euo pipefail
echo "dom0_hostname=$(hostname) dom0_boot_id=$(cat /proc/sys/kernel/random/boot_id) dom0_ksm=$(cat /sys/kernel/mm/ksm/run 2>/dev/null || echo 0)"
xl info | grep -E "xen_version|xen_changeset|xen_commandline|cc_compiler|virt_caps" || true

echo "=== 1. Non-control PV64 stubdomain QA against HVM target ==="
cat << 'CFG' > /tmp/u19-target.cfg
name = "u19-hvm-target"
type = "hvm"
vcpus = 1
memory = 128
vga = "none"
nographic = 1
CFG
xl create -p /tmp/u19-target.cfg
TDOM=$(xl domid u19-hvm-target)
echo "Created paused HVM target u19-hvm-target domid=$TDOM"

cat << CFG > /tmp/u19-stub.cfg
name = "u19-pv-stub"
type = "pv"
vcpus = 1
memory = 64
kernel = "/root/expu19/xtf/tests/expu19-stubdom-qa/test-pv64-expu19-stubdom-qa"
extra = "target=$TDOM"
on_reboot = "destroy"
on_poweroff = "destroy"
on_crash = "destroy"
CFG
xl create -p /tmp/u19-stub.cfg
SDOM=$(xl domid u19-pv-stub)
/root/expu19/expu19_set_target "$SDOM" "$TDOM"
( sleep 0.2; xl unpause "$SDOM" ) &
timeout 15 xl console "$SDOM" </dev/null || true
wait || true
xl destroy "$SDOM" 2>/dev/null || true
xl destroy "$TDOM" 2>/dev/null || true

echo "=== 2. HVM64 timer saturation & LAPIC TSC-deadline regression QA ==="
sed -E "s|/srv/qubes-lab/runs/completion-20261212/[^/]+/xtf|/root/expu19/xtf|g" \
  /root/expu19/xtf/tests/expu19-timer-qa/test-hvm64-expu19-timer-qa.cfg > /tmp/u19-timer.cfg
xl create -c /tmp/u19-timer.cfg </dev/null

echo "=== 3. Standard XTF hvm64 selftest regression ==="
sed -E "s|/srv/qubes-lab/runs/completion-20261212/[^/]+/xtf|/root/expu19/xtf|g" \
  /root/expu19/xtf/tests/selftest/test-hvm64-selftest.cfg > /tmp/u19-hvm-selftest.cfg
xl create -c /tmp/u19-hvm-selftest.cfg </dev/null

echo "=== 4. Standard XTF pv64 selftest regression ==="
sed -E "s|/srv/qubes-lab/runs/completion-20261212/[^/]+/xtf|/root/expu19/xtf|g" \
  /root/expu19/xtf/tests/selftest/test-pv64-selftest.cfg > /tmp/u19-pv-selftest.cfg
xl create -c /tmp/u19-pv-selftest.cfg </dev/null

echo "ALL_DOM0_CHECKS_DONE"
DOM0

  cp "$BASE/vm/runs/$inst/serial.log" "$LOGS/${xentag}-serial.log"
  "$BASE/vm_ctl.sh" stop "$inst"
  echo "FINISHED $xentag"
}

run_variant patched-debugn
run_variant patched-debugy
echo "QA_SUITE_COMPLETE"
