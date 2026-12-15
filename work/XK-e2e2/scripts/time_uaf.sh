#!/bin/bash
# usage: time_uaf.sh <inst> <port> <xentag> <pin-cpus|none> <outdir> <per-test-timeout-s>
set -uo pipefail
LANE=/srv/qubes-lab/runs/completion-20261212/XK-e2e
VM="$LANE/vm"
inst=$1; PORT=$2; tag=$3; pin=$4; P=$5; tmo=$6
mkdir -p "$P"
SSH="ssh -i $VM/vmkey -o BatchMode=yes -o StrictHostKeyChecking=no -o UserKnownHostsFile=/dev/null -o LogLevel=ERROR -o ConnectTimeout=5 -p $PORT root@127.0.0.1"
LOG="$P/$inst-dom0.log"
echo "host_boot_id=$(cat /proc/sys/kernel/random/boot_id) host_ksm=$(cat /sys/kernel/mm/ksm/run) xen_build=$tag pin=$pin" > "$LOG"
"$LANE/scripts/vm_ctl.sh" start "$inst" "$PORT" "$tag" \
  "dom0_mem=1536M,max:1536M dom0_max_vcpus=4 console=com1 com1=115200,8n1 loglvl=info guest_loglvl=all iommu=1,verbose noreboot" >> "$LOG" 2>&1 || { echo BOOTFAIL >> "$LOG"; exit 1; }
QPID=$(cat "$VM/runs/$inst/qemu.pid")
if [ "$pin" != none ]; then taskset -a -p -c "$pin" "$QPID" >/dev/null; echo "qemu threads pinned to host CPUs $pin" >> "$LOG"; fi
tar -C "$LANE/xtf" -cf - tests/xke2e-vcpu-time-uaf tests/selftest | $SSH "tar -C /root/e2e/xtf -xf -"
$SSH "echo dom0_boot_id=\$(cat /proc/sys/kernel/random/boot_id); xl info | grep -E \"xen_version|xen_commandline|cc_compiler\"" >> "$LOG" 2>&1
for env in hvm64 hvm32; do
  echo "--- $env: vCPU0 registers vCPU1 handle area while vCPU1 maps/unmaps its phys area (200,000 iterations) ---" >> "$LOG"
  timeout "$tmo" $SSH "sed \"s|$LANE/xtf|/root/e2e/xtf|g\" /root/e2e/xtf/tests/xke2e-vcpu-time-uaf/test-$env-xke2e-vcpu-time-uaf.cfg > /tmp/t.cfg; xl create -c /tmp/t.cfg </dev/null" >> "$LOG" 2>&1
  echo "[exit=$?]" >> "$LOG"
  if grep -aqE "FATAL|Panic on CPU|Xen BUG" "$VM/runs/$inst/serial.log"; then echo "HYPERVISOR CRASH seen on serial" >> "$LOG"; break; fi
done
if ! grep -aqE "FATAL|Panic on CPU|Xen BUG" "$VM/runs/$inst/serial.log"; then
  echo "--- Normal-use regression: XTF hvm64 selftest + dom0 clock ---" >> "$LOG"
  timeout 120 $SSH "sed \"s|$LANE/xtf|/root/e2e/xtf|g\" /root/e2e/xtf/tests/selftest/test-hvm64-selftest.cfg > /tmp/st.cfg; xl create -c /tmp/st.cfg </dev/null; date +%s.%N; sleep 0.5; date +%s.%N" >> "$LOG" 2>&1
fi
sleep 3
cp "$VM/runs/$inst/serial.log" "$P/$inst-serial.log"
"$LANE/scripts/vm_ctl.sh" stop "$inst"
echo DONE >> "$LOG"
