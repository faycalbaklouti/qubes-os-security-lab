#!/bin/bash
set -euo pipefail
BASE=/srv/qubes-lab/runs/completion-20261212/EXP-U19-ver
RO_VM=/srv/qubes-lab/runs/completion-20261212/XK-e2e/vm
LOGS="$BASE/logs"
PORT=22973
SSH="ssh -i $RO_VM/vmkey -o BatchMode=yes -o StrictHostKeyChecking=no -o UserKnownHostsFile=/dev/null -o ConnectTimeout=5 -p $PORT root@127.0.0.1"
HOST_INFO="host=$(hostname) host_boot_id=$(cat /proc/sys/kernel/random/boot_id) host_ksm=$(cat /sys/kernel/mm/ksm/run 2>/dev/null || echo 0)"
CMDLINE="dom0_mem=1536M,max:1536M dom0_max_vcpus=4 console=com1 com1=115200,8n1 loglvl=info guest_loglvl=all iommu=1,verbose noreboot"

cleanup() {
  for v in stock_debugn stock_debugy patched_01_debugn patched_01_debugy patched_all_debugn patched_all_debugy; do
    "$BASE/vm_ctl.sh" stop "$v" 2>/dev/null || true
  done
}
trap cleanup EXIT

run_stock() {
  local xentag="$1"
  local inst="${xentag//-/_}"
  "$BASE/vm_ctl.sh" start "$inst" "$PORT" "$xentag" "$CMDLINE" 4096

  tar -C "$BASE/xtf" -cf - tests/expu19v-ioreq-check tests/expu19v-timer-reach | \
    $SSH "mkdir -p /root/u19v/xtf && tar -C /root/u19v/xtf -xf -"
  scp -i "$RO_VM/vmkey" -o BatchMode=yes -o StrictHostKeyChecking=no -o UserKnownHostsFile=/dev/null -P "$PORT" \
    "$BASE/expu19v_set_target" root@127.0.0.1:/root/u19v/expu19v_set_target >/dev/null

  echo "$HOST_INFO" > "$LOGS/${xentag}-dom0.log"
  $SSH 'bash -s' << 'DOM0' >> "$LOGS/${xentag}-dom0.log" 2>&1
set -euo pipefail
echo "dom0_hostname=$(hostname) dom0_boot_id=$(cat /proc/sys/kernel/random/boot_id) dom0_ksm=$(cat /sys/kernel/mm/ksm/run 2>/dev/null || echo 0)"
xl info | grep -E "xen_version|xen_changeset|xen_commandline|cc_compiler|virt_caps|cpu_mhz" || true

echo "=== 1. EXP-U19-01 BEFORE check (non-control PV64 stubdom -> HVM target) ==="
cat << 'CFG' > /tmp/u19v-target.cfg
name = "u19v-hvm-target"
type = "hvm"
vcpus = 1
memory = 128
vga = "none"
nographic = 1
CFG
xl create -p /tmp/u19v-target.cfg
TDOM=$(xl domid u19v-hvm-target)
echo "Created paused HVM target u19v-hvm-target domid=$TDOM"

cat << CFG > /tmp/u19v-stub.cfg
name = "u19v-pv-stub"
type = "pv"
vcpus = 1
memory = 64
kernel = "/root/u19v/xtf/tests/expu19v-ioreq-check/test-pv64-expu19v-ioreq-check"
extra = "target=$TDOM all=0"
on_reboot = "destroy"
on_poweroff = "destroy"
on_crash = "destroy"
CFG
xl create -p /tmp/u19v-stub.cfg
SDOM=$(xl domid u19v-pv-stub)
/root/u19v/expu19v_set_target "$SDOM" "$TDOM"
( sleep 0.2; xl unpause "$SDOM" ) &
timeout 15 xl console "$SDOM" </dev/null || true
wait || true
xl destroy "$SDOM" 2>/dev/null || true
xl destroy "$TDOM" 2>/dev/null || true

echo "=== 2. EXP-U19-02 stock default guest reachability (pinned CPU 0, non-hanging) ==="
sed -E "s|/srv/qubes-lab/runs/completion-20261212/[^/]+/xtf|/root/u19v/xtf|g" \
  /root/u19v/xtf/tests/expu19v-timer-reach/test-hvm64-expu19v-timer-reach.cfg > /tmp/u19v-reach-hvm.cfg
echo 'cpus = "0"' >> /tmp/u19v-reach-hvm.cfg
timeout 15 xl create -c /tmp/u19v-reach-hvm.cfg </dev/null || true

sed -E "s|/srv/qubes-lab/runs/completion-20261212/[^/]+/xtf|/root/u19v/xtf|g" \
  /root/u19v/xtf/tests/expu19v-timer-reach/test-pv64-expu19v-timer-reach.cfg > /tmp/u19v-reach-pv.cfg
echo 'cpus = "0"' >> /tmp/u19v-reach-pv.cfg
timeout 15 xl create -c /tmp/u19v-reach-pv.cfg </dev/null || true

echo "STOCK_CHECKS_DONE"
DOM0

  cp "$BASE/vm/runs/$inst/serial.log" "$LOGS/${xentag}-serial.log"
  "$BASE/vm_ctl.sh" stop "$inst"
  echo "FINISHED_LIVE $xentag"
}

run_patched() {
  local xentag="$1"
  local allflag="$2"
  local inst="${xentag//-/_}"
  "$BASE/vm_ctl.sh" start "$inst" "$PORT" "$xentag" "$CMDLINE" 4096

  tar -C "$BASE/xtf" -cf - tests/expu19v-ioreq-check tests/expu19v-timer-check tests/selftest | \
    $SSH "mkdir -p /root/u19v/xtf && tar -C /root/u19v/xtf -xf -"
  scp -i "$RO_VM/vmkey" -o BatchMode=yes -o StrictHostKeyChecking=no -o UserKnownHostsFile=/dev/null -P "$PORT" \
    "$BASE/expu19v_set_target" root@127.0.0.1:/root/u19v/expu19v_set_target >/dev/null

  echo "$HOST_INFO" > "$LOGS/${xentag}-dom0.log"
  $SSH "ALLFLAG=$allflag bash -s" << 'DOM0' >> "$LOGS/${xentag}-dom0.log" 2>&1
set -euo pipefail
echo "dom0_hostname=$(hostname) dom0_boot_id=$(cat /proc/sys/kernel/random/boot_id) dom0_ksm=$(cat /sys/kernel/mm/ksm/run 2>/dev/null || echo 0)"
xl info | grep -E "xen_version|xen_changeset|xen_commandline|cc_compiler|virt_caps|cpu_mhz" || true

echo "=== 1. Non-control PV64 stubdom AFTER check (all=$ALLFLAG) ==="
cat << 'CFG' > /tmp/u19v-target.cfg
name = "u19v-hvm-target"
type = "hvm"
vcpus = 1
memory = 128
vga = "none"
nographic = 1
CFG
xl create -p /tmp/u19v-target.cfg
TDOM=$(xl domid u19v-hvm-target)
echo "Created paused HVM target u19v-hvm-target domid=$TDOM"

cat << CFG > /tmp/u19v-stub.cfg
name = "u19v-pv-stub"
type = "pv"
vcpus = 1
memory = 64
kernel = "/root/u19v/xtf/tests/expu19v-ioreq-check/test-pv64-expu19v-ioreq-check"
extra = "target=$TDOM all=$ALLFLAG"
on_reboot = "destroy"
on_poweroff = "destroy"
on_crash = "destroy"
CFG
xl create -p /tmp/u19v-stub.cfg
SDOM=$(xl domid u19v-pv-stub)
/root/u19v/expu19v_set_target "$SDOM" "$TDOM"
( sleep 0.2; xl unpause "$SDOM" ) &
timeout 15 xl console "$SDOM" </dev/null || true
wait || true
xl destroy "$SDOM" 2>/dev/null || true
xl destroy "$TDOM" 2>/dev/null || true

if [ "$ALLFLAG" = "1" ]; then
  echo "=== 2. EXP-U19-02 HVM64 timer check (pinned solo on CPU 1, stop_periodic_timer) ==="
  sed -E "s|/srv/qubes-lab/runs/completion-20261212/[^/]+/xtf|/root/u19v/xtf|g" \
    /root/u19v/xtf/tests/expu19v-timer-check/test-hvm64-expu19v-timer-check.cfg > /tmp/u19v-timer-hvm.cfg
  echo 'cpus = "1"' >> /tmp/u19v-timer-hvm.cfg
  timeout 20 xl create -c /tmp/u19v-timer-hvm.cfg </dev/null

  echo "=== 3. EXP-U19-02 PV64 timer check (pinned solo on CPU 1, stop_periodic_timer) ==="
  sed -E "s|/srv/qubes-lab/runs/completion-20261212/[^/]+/xtf|/root/u19v/xtf|g" \
    /root/u19v/xtf/tests/expu19v-timer-check/test-pv64-expu19v-timer-check.cfg > /tmp/u19v-timer-pv.cfg
  echo 'cpus = "1"' >> /tmp/u19v-timer-pv.cfg
  timeout 20 xl create -c /tmp/u19v-timer-pv.cfg </dev/null
fi

echo "=== Standard XTF hvm64 selftest regression ==="
sed -E "s|/srv/qubes-lab/runs/completion-20261212/[^/]+/xtf|/root/u19v/xtf|g" \
  /root/u19v/xtf/tests/selftest/test-hvm64-selftest.cfg > /tmp/u19v-hvm-st.cfg
timeout 20 xl create -c /tmp/u19v-hvm-st.cfg </dev/null

echo "=== Standard XTF pv64 selftest regression ==="
sed -E "s|/srv/qubes-lab/runs/completion-20261212/[^/]+/xtf|/root/u19v/xtf|g" \
  /root/u19v/xtf/tests/selftest/test-pv64-selftest.cfg > /tmp/u19v-pv-st.cfg
timeout 20 xl create -c /tmp/u19v-pv-st.cfg </dev/null

echo "PATCHED_CHECKS_DONE"
DOM0

  cp "$BASE/vm/runs/$inst/serial.log" "$LOGS/${xentag}-serial.log"
  "$BASE/vm_ctl.sh" stop "$inst"
  echo "FINISHED_LIVE $xentag"
}

run_stock stock-debugn
run_stock stock-debugy
run_patched patched-01-debugn 0
run_patched patched-01-debugy 0
run_patched patched-all-debugn 1
run_patched patched-all-debugy 1
echo "ALL_LIVE_VER_COMPLETE"
