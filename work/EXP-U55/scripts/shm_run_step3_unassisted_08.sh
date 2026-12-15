#!/bin/bash
set -uo pipefail
BASE=/srv/qubes-lab/runs/exp-u55
VM="$BASE/vm"; LOGDIR="/dev/shm/exp-u55/logs"; mkdir -p "$LOGDIR"
tag="$1"; port="$2"; budget_sec="${3:-240}"; pci_dev="${4:-0000:00:05.0}"; xtf_mode="${5:-r}"
dev_slug=$(echo "$pci_dev" | tr ':.' '__')
inst="step3-unassist-${tag}-${dev_slug}-${xtf_mode}"
cleanup() { "/dev/shm/exp-u55/vm_ctl.sh" stop "$inst" 2>/dev/null || true; }
trap cleanup EXIT
SSH="ssh -i $VM/vmkey -o BatchMode=yes -o StrictHostKeyChecking=no -o UserKnownHostsFile=/dev/null -o LogLevel=ERROR -o ConnectTimeout=5 -o ServerAliveInterval=5 -o ServerAliveCountMax=3 -p $port root@127.0.0.1"
{
echo "=== EXP-U55 STEP 3 UNASSISTED: build=$tag dev=$pci_dev mode=$xtf_mode budget=${budget_sec}s ==="
echo "L0_host=$(hostname) L0_boot_id=$(cat /proc/sys/kernel/random/boot_id) ksm_run=$(cat /sys/kernel/mm/ksm/run) build=$tag xen_sha256=$(sha256sum $BASE/builds/$tag/xen.gz | cut -c1-16) utc=$(date -u +%FT%TZ)"
"/dev/shm/exp-u55/vm_ctl.sh" start "$inst" "$port" "$tag" \
  "dom0_mem=1536M,max:1536M dom0_max_vcpus=2 console=com1 com1=115200,8n1 loglvl=all guest_loglvl=all iommu=force,verbose noreboot" \
  "xen-pciback.hide=(0000:00:04.0)(0000:00:05.0)(0000:00:06.0)" 6 || { echo "VERDICT: VM_START_FAILED"; exit 1; }
tar -C "$BASE/xtf" -cf - tests/u55-msix-race | $SSH "mkdir -p /root/u55/xtf && tar -C /root/u55/xtf -xf -"
t_start=$(date +%s)
$SSH "bash -s" "$budget_sec" "$pci_dev" "$xtf_mode" <<'REMOTE'
budget="$1"; pci_dev="$2"; xtf_mode="$3"
echo "dom0_boot_id=$(cat /proc/sys/kernel/random/boot_id)"
xl info | grep -E "xen_version|xen_extra|virt_caps|xen_commandline"
modprobe xen-pciback 2>/dev/null || true
xl pci-assignable-add "$pci_dev" 2>&1 || true
xl vcpu-pin 0 all 0-1 2>/dev/null || true
cat > /tmp/race.cfg <<CFG
name = "u55-unassist"
type = "hvm"
vcpus = 4
cpus = "2-5"
memory = 128
firmware_override = "/root/u55/xtf/tests/u55-msix-race/test-hvm64-u55-msix-race"
pci = [ "$pci_dev" ]
on_reboot = "destroy"
on_crash = "destroy"
CFG
xl create -p /tmp/race.cfg
d=$(xl domid u55-unassist); echo "unassist domid=$d"
xenstore-write /local/domain/$d/data/iters 50000
xenstore-write /local/domain/$d/data/mode "$xtf_mode"
xenstore-chmod -r /local/domain/$d/data r$d
timeout "$budget" xl console u55-unassist > /tmp/race.con 2>&1 &
cpid=$!
sleep 1
xl unpause u55-unassist
elapsed=0
while [ "$elapsed" -lt "$budget" ]; do
  grep -qE "Test result:|U55_RACE_DONE" /tmp/race.con && break
  sleep 5
  elapsed=$((elapsed + 5))
done
kill $cpid 2>/dev/null || true; wait $cpid 2>/dev/null || true
echo "--- Guest console (tail 40) ---"
tail -n 40 /tmp/race.con
xl destroy u55-unassist 2>/dev/null || true
echo "--- xl dmesg fault check ---"
xl dmesg | grep -E "Assertion|BUG at|Xen BUG|FATAL|Panic|PAGE FAULT|GENERAL PROTECTION" | head -n 30
echo UNASSIST_STAGE_DONE
REMOTE
ssh_rc=$?
t_end=$(date +%s)
echo "ssh_rc=$ssh_rc wall_sec=$((t_end - t_start))"
sleep 2
echo "=== serial.log crash check ==="
grep -a -n -E "FATAL|Panic|PAGE FAULT|GENERAL PROTECTION|Assertion|BUG at|Xen BUG|Xen call trace" "/dev/shm/exp-u55/runs/$inst/serial.log" | tail -n 60 || true
if grep -a -qE "FATAL|Panic|PAGE FAULT|GENERAL PROTECTION|Assertion|BUG at" "/dev/shm/exp-u55/runs/$inst/serial.log"; then
  grep -a -n -B 5 -A 60 -m 1 -E "FATAL|Panic|PAGE FAULT|GENERAL PROTECTION|Assertion|BUG at" "/dev/shm/exp-u55/runs/$inst/serial.log" || true
  echo "VERDICT: CRASH_OBSERVED"
else
  echo "VERDICT: NO_CRASH_IN_BUDGET"
fi
} 2>&1 | tee "$LOGDIR/${inst}.log"
cp "/dev/shm/exp-u55/runs/$inst/serial.log" "$LOGDIR/${inst}-serial.log"
