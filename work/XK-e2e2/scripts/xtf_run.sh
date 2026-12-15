#!/bin/bash
# usage: xtf_run.sh <inst> <port> <xentag> <outdir> <cfg-relpath>...   (cfg relative to xtf/tests)
set -uo pipefail
LANE=/srv/qubes-lab/runs/completion-20261212/XK-e2e
VM="$LANE/vm"
inst=$1; PORT=$2; tag=$3; P=$4; shift 4
mkdir -p "$P"
SSH="ssh -i $VM/vmkey -o BatchMode=yes -o StrictHostKeyChecking=no -o UserKnownHostsFile=/dev/null -o LogLevel=ERROR -o ConnectTimeout=5 -p $PORT root@127.0.0.1"
LOG="$P/$inst-dom0.log"
echo "host_boot_id=$(cat /proc/sys/kernel/random/boot_id) host_ksm=$(cat /sys/kernel/mm/ksm/run) xen_build=$tag" > "$LOG"
"$LANE/scripts/vm_ctl.sh" start "$inst" "$PORT" "$tag" \
  "dom0_mem=1536M,max:1536M dom0_max_vcpus=4 console=com1 com1=115200,8n1 loglvl=info guest_loglvl=all iommu=1,verbose noreboot" >> "$LOG" 2>&1 || { echo BOOTFAIL >> "$LOG"; exit 1; }
tar -C "$LANE/xtf" -cf - tests | $SSH "tar -C /root/e2e/xtf -xf -"
$SSH "echo dom0_boot_id=\$(cat /proc/sys/kernel/random/boot_id); xl info | grep -E \"xen_version|xen_commandline|cc_compiler\"" >> "$LOG" 2>&1
for cfg in "$@"; do
  echo "--- xl create -c $cfg ---" >> "$LOG"
  timeout 300 $SSH "sed \"s|$LANE/xtf|/root/e2e/xtf|g\" /root/e2e/xtf/tests/$cfg > /tmp/t.cfg; xl create -c /tmp/t.cfg </dev/null" >> "$LOG" 2>&1
  echo "[exit=$?]" >> "$LOG"
  if grep -aqE "FATAL|Panic on CPU|Xen BUG" "$VM/runs/$inst/serial.log"; then echo "HYPERVISOR CRASH seen on serial" >> "$LOG"; break; fi
done
sleep 2
cp "$VM/runs/$inst/serial.log" "$P/$inst-serial.log"
"$LANE/scripts/vm_ctl.sh" stop "$inst"
echo DONE >> "$LOG"
