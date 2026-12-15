#!/bin/bash
set -uo pipefail
BASE=/srv/qubes-lab/runs/exp-u55
VM="$BASE/vm"; LOGDIR="$BASE/logs"; mkdir -p "$LOGDIR"
port="${1:-24551}"; inst="step1-trace"
cleanup() { "$BASE/vm_ctl.sh" stop "$inst" 2>/dev/null || true; }
trap cleanup EXIT
SSH="ssh -i $VM/vmkey -o BatchMode=yes -o StrictHostKeyChecking=no -o UserKnownHostsFile=/dev/null -o LogLevel=ERROR -o ConnectTimeout=5 -p $port root@127.0.0.1"
{
echo "=== EXP-U55 STEP 1: Guest-only MSI-X unmap & read trace ==="
echo "L0_host=$(hostname) L0_boot_id=$(cat /proc/sys/kernel/random/boot_id) ksm_run=$(cat /sys/kernel/mm/ksm/run) build=stock-dbg xen_sha256=$(sha256sum $BASE/builds/stock-dbg/xen.gz | cut -c1-16) utc=$(date -u +%FT%TZ)"
"$BASE/vm_ctl.sh" start "$inst" "$port" stock-dbg \
  "dom0_mem=1536M,max:1536M dom0_max_vcpus=2 console=com1 com1=115200,8n1 loglvl=all guest_loglvl=all iommu=force,verbose,debug noreboot" \
  "xen-pciback.hide=(0000:00:04.0)(0000:00:05.0)(0000:00:06.0)" 6
tar -C "$BASE/xtf" -cf - tests/u55-msix-race | $SSH "mkdir -p /root/u55/xtf && tar -C /root/u55/xtf -xf -"
$SSH "bash -s" <<'REMOTE'
echo "dom0_boot_id=$(cat /proc/sys/kernel/random/boot_id)"
xl info | grep -E "xen_version|xen_extra|virt_caps|xen_commandline"
modprobe xen-pciback 2>/dev/null || true
xl pci-assignable-add 0000:00:04.0 2>&1 || true
lspci -vv -s 00:04.0 | grep -E "^00:|Region|MSI-X|Vector|PBA"
cat > /tmp/trace.cfg <<'CFG'
name = "u55-trace"
type = "hvm"
vcpus = 4
memory = 128
firmware_override = "/root/u55/xtf/tests/u55-msix-race/test-hvm64-u55-msix-race"
pci = [ "0000:00:04.0" ]
on_reboot = "destroy"
on_crash = "destroy"
CFG
xl dmesg -c >/dev/null
xl create -p /tmp/trace.cfg
d=$(xl domid u55-trace); echo "trace domid=$d"
xenstore-write /local/domain/$d/data/iters 3
xenstore-write /local/domain/$d/data/mode r
xenstore-chmod -r /local/domain/$d/data r$d
timeout 60 xl console u55-trace > /tmp/trace.con 2>&1 &
cpid=$!
sleep 1
xl unpause u55-trace
for i in $(seq 1 30); do grep -q "Test result:" /tmp/trace.con && break; sleep 1; done
kill $cpid 2>/dev/null || true; wait $cpid 2>/dev/null || true
echo "--- Guest console ---"
cat /tmp/trace.con
echo "--- xl debug-key Q & M right before destroy ---"
xl debug-key Q; xl debug-key M; sleep 1
xl dmesg | grep -E "0000:00:04.0|MSI-X|pirq|msix|VT-d|IRTE|d$d|IOMMU" | tail -n 80
echo "--- QEMU device-model log (/var/log/xen/qemu-dm-u55-trace.log) ---"
cat /var/log/xen/qemu-dm-u55-trace.log 2>/dev/null || ls -la /var/log/xen/
xl destroy u55-trace 2>/dev/null || true
echo STEP1_DONE
REMOTE
} 2>&1 | tee "$LOGDIR/step1-trace.log"
cp "$BASE/runs/$inst/serial.log" "$LOGDIR/step1-trace-serial.log"
