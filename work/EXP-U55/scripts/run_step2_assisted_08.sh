#!/bin/bash
set -uo pipefail
BASE=/srv/qubes-lab/runs/exp-u55
VM="$BASE/vm"; LOGDIR="$BASE/logs"; mkdir -p "$LOGDIR"
tag="$1"; port="$2"; mode_label="$3"; delay_args="$4"; xtf_mode="${5:-r}"; iters="${6:-500}"
inst="step2-${mode_label}-${tag}"
cleanup() { "$BASE/vm_ctl.sh" stop "$inst" 2>/dev/null || true; }
trap cleanup EXIT
SSH="ssh -i $VM/vmkey -o BatchMode=yes -o StrictHostKeyChecking=no -o UserKnownHostsFile=/dev/null -o LogLevel=ERROR -o ConnectTimeout=5 -o ServerAliveInterval=5 -o ServerAliveCountMax=3 -p $port root@127.0.0.1"
{
echo "=== EXP-U55 STEP 2 ASSISTED (LABELLED ASSISTED DIAGNOSTIC DELAY): mode=$mode_label arm=$tag ==="
echo "L0_host=$(hostname) L0_boot_id=$(cat /proc/sys/kernel/random/boot_id) ksm_run=$(cat /sys/kernel/mm/ksm/run) build=$tag xen_sha256=$(sha256sum $BASE/builds/$tag/xen.gz | cut -c1-16) delay_args='$delay_args' xtf_mode=$xtf_mode iters=$iters utc=$(date -u +%FT%TZ)"
"$BASE/vm_ctl.sh" start "$inst" "$port" "$tag" \
  "dom0_mem=1536M,max:1536M dom0_max_vcpus=2 console=com1 com1=115200,8n1 loglvl=all guest_loglvl=all iommu=force,verbose noreboot $delay_args" \
  "xen-pciback.hide=(0000:00:04.0)(0000:00:05.0)(0000:00:06.0)" 6
tar -C "$BASE/xtf" -cf - tests/u55-msix-race | $SSH "mkdir -p /root/u55/xtf && tar -C /root/u55/xtf -xf -"
$SSH "bash -s" "$xtf_mode" "$iters" <<'REMOTE'
xtf_mode="$1"; iters="$2"
echo "dom0_boot_id=$(cat /proc/sys/kernel/random/boot_id)"
xl info | grep -E "xen_version|xen_extra|virt_caps|xen_commandline"
modprobe xen-pciback 2>/dev/null || true
xl pci-assignable-add 0000:00:04.0 2>&1 || true
xl vcpu-pin 0 all 0-1 2>/dev/null || true
cat > /tmp/race.cfg <<'CFG'
name = "u55-race"
type = "hvm"
vcpus = 4
cpus = "2-5"
memory = 128
firmware_override = "/root/u55/xtf/tests/u55-msix-race/test-hvm64-u55-msix-race"
pci = [ "0000:00:04.0" ]
on_reboot = "destroy"
on_crash = "destroy"
CFG
xl create -p /tmp/race.cfg
d=$(xl domid u55-race); echo "race domid=$d"
xenstore-write /local/domain/$d/data/iters "$iters"
xenstore-write /local/domain/$d/data/mode "$xtf_mode"
xenstore-chmod -r /local/domain/$d/data r$d
timeout 180 xl console u55-race > /tmp/race.con 2>&1 &
cpid=$!
sleep 1
xl unpause u55-race
for i in $(seq 1 175); do
  grep -qE "Test result:|U55_RACE_DONE" /tmp/race.con && break
  sleep 1
done
kill $cpid 2>/dev/null || true; wait $cpid 2>/dev/null || true
echo "--- Guest console ---"
cat /tmp/race.con
xl destroy u55-race 2>/dev/null || true
echo "--- xl dmesg fault check ---"
xl dmesg | grep -E "Assertion|BUG at|Xen BUG|FATAL|Panic|PAGE FAULT|GENERAL PROTECTION" | head -n 30
echo GUEST_STAGE_DONE
REMOTE
ssh_rc=$?
echo "ssh_rc=$ssh_rc"
sleep 2
echo "=== serial.log crash / fault / panic summary ==="
grep -a -n -E "FATAL|Panic|PAGE FAULT|GENERAL PROTECTION|Assertion|BUG at|Xen BUG|Xen call trace|fault_linear|cr2:|rip:|U55_RACE_" "$BASE/runs/$inst/serial.log" | tail -n 80 || true
if grep -a -qE "FATAL|Panic|PAGE FAULT|GENERAL PROTECTION|Assertion|BUG at" "$BASE/runs/$inst/serial.log"; then
  echo "=== FULL CRASH BLOCK FROM serial.log ==="
  grep -a -n -B 5 -A 60 -m 1 -E "FATAL|Panic|PAGE FAULT|GENERAL PROTECTION|Assertion|BUG at" "$BASE/runs/$inst/serial.log" || true
  echo "=== addr2line symbolization ==="
  RIP=$(grep -a -oE "rip:[[:space:]]*[0-9a-f]+:[0-9a-f]+" "$BASE/runs/$inst/serial.log" | head -n 1 | awk -F: '{print $NF}')
  if [ -n "${RIP:-}" ]; then
    echo "RIP=0x$RIP"
    addr2line -f -i -e "$BASE/builds/$tag/xen-syms" "0x$RIP" 2>&1 || true
  fi
  echo "VERDICT: CRASH_OBSERVED"
else
  echo "VERDICT: NO_CRASH"
fi
} 2>&1 | tee "$LOGDIR/${inst}.log"
cp "$BASE/runs/$inst/serial.log" "$LOGDIR/${inst}-serial.log"
