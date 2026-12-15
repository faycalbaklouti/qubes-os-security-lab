#!/bin/bash
set -uo pipefail
BASE=/srv/qubes-lab/runs/exp-u55
VM="$BASE/vm"; LOGDIR="/dev/shm/exp-u55/logs"; mkdir -p "$LOGDIR"
tag="$1"; port="$2"; inst="step4-c10-${tag}"
cleanup() { "/dev/shm/exp-u55/vm_ctl.sh" stop "$inst" 2>/dev/null || true; }
trap cleanup EXIT
SSH="ssh -i $VM/vmkey -o BatchMode=yes -o StrictHostKeyChecking=no -o UserKnownHostsFile=/dev/null -o LogLevel=ERROR -o ConnectTimeout=5 -o ServerAliveInterval=5 -o ServerAliveCountMax=3 -p $port root@127.0.0.1"
{
echo "=== EXP-U55 STEP 4: EXP-U39-09 Two-Guest Stale msixtbl_entry Test (arm=$tag) ==="
echo "L0_host=$(hostname) L0_boot_id=$(cat /proc/sys/kernel/random/boot_id) ksm_run=$(cat /sys/kernel/mm/ksm/run) build=$tag xen_sha256=$(sha256sum $BASE/builds/$tag/xen.gz | cut -c1-16) utc=$(date -u +%FT%TZ)"
"/dev/shm/exp-u55/vm_ctl.sh" start "$inst" "$port" "$tag" \
  "dom0_mem=1536M,max:1536M dom0_max_vcpus=2 console=com1 com1=115200,8n1 loglvl=all guest_loglvl=all iommu=force,verbose noreboot" \
  "xen-pciback.hide=(0000:00:04.0)" 6 || { echo "VERDICT: VM_START_FAILED"; exit 1; }
tar -C "$BASE/xtf" -cf - tests/u55-c10-guest | $SSH "mkdir -p /root/u55/xtf && tar -C /root/u55/xtf -xf -"
$SSH "bash -s" <<'REMOTE'
echo "dom0_boot_id=$(cat /proc/sys/kernel/random/boot_id)"
xl info | grep -E "xen_version|xen_extra|virt_caps|xen_commandline"
modprobe xen-pciback 2>/dev/null || true
xl pci-assignable-add 0000:00:04.0 2>&1 || true
xl vcpu-pin 0 all 0-1 2>/dev/null || true

cat > /tmp/guestA.cfg <<'CFG'
name = "u55-guestA"
type = "hvm"
vcpus = 1
cpus = "2"
memory = 128
firmware_override = "/root/u55/xtf/tests/u55-c10-guest/test-hvm64-u55-c10-guest"
pci = [ "0000:00:04.0" ]
on_reboot = "destroy"
on_crash = "destroy"
CFG

cat > /tmp/guestB_linux.cfg <<'CFG'
name = "u55-guestB"
type = "hvm"
vcpus = 2
cpus = "3-5"
memory = 512
bios_path_override = "/usr/share/seabios/bios-256k.bin"
kernel = "/boot/vmlinuz"
ramdisk = "/root/u55/guest-initrd.gz"
cmdline = "console=ttyS0 rdinit=/init u55_action=net_c10"
pci = [ "0000:00:04.0" ]
serial = "pty"
on_reboot = "destroy"
on_crash = "destroy"
CFG

echo "--- 1. Start Guest A (u55-guestA) owning 0000:00:04.0, enabling MSI-X entry 4 ---"
xl create -p /tmp/guestA.cfg
domA=$(xl domid u55-guestA); echo "domA=$domA"
xenstore-write /local/domain/$domA/data/setup_vec 4
xenstore-write /local/domain/$domA/data/seq 0
xenstore-write /local/domain/$domA/data/cmd none
xenstore-chmod -r /local/domain/$domA/data r$domA
timeout 240 xl console u55-guestA > /tmp/guestA.con 2>&1 &
pidA=$!
sleep 1
xl unpause u55-guestA
for i in $(seq 1 30); do grep -q "U55_C10_READY" /tmp/guestA.con && break; sleep 1; done
cat /tmp/guestA.con

echo "--- 2. xl debug-keys Q & M while Guest A owns 0000:00:04.0 ---"
xl dmesg -c >/dev/null; xl debug-key Q; xl debug-key M; sleep 1
xl dmesg | grep -E "0000:00:04.0|MSI-X"

echo "--- 3. Detach 0000:00:04.0 from running Guest A via standard xl pci-detach -f ---"
xl pci-detach -f u55-guestA 0000:00:04.0 2>&1; echo "pci_detach_rc=$?"
echo "xl pci-list u55-guestA:"
xl pci-list u55-guestA 2>&1 || true
echo "--- xl debug-keys Q & M after xl pci-detach -f (Guest A still running) ---"
xl dmesg -c >/dev/null; xl debug-key Q; xl debug-key M; sleep 1
xl dmesg | grep -E "0000:00:04.0|MSI-X"

echo "--- 4. Start Guest B (Linux HVM e1000e) assigned 0000:00:04.0 ---"
xl create -p /tmp/guestB_linux.cfg 2>&1; b_rc=$?; echo "guestB_create_rc=$b_rc"
domB=$(xl domid u55-guestB 2>/dev/null || echo none); echo "domB=$domB"
timeout 200 xl console u55-guestB > /tmp/guestB.con 2>&1 &
pidB=$!
sleep 1
xl unpause u55-guestB
for i in $(seq 1 120); do grep -q "NET_C10_PING seq=2" /tmp/guestB.con && break; sleep 1; done
echo "--- Guest B baseline console (before Guest A stale write) ---"
grep -E "GUEST_NET_C10|PCI-MSIX|NET_C10_PING" /tmp/guestB.con | tail -n 10 || tail -n 15 /tmp/guestB.con

echo "--- 5. xl debug-keys Q & M with Guest B active (BEFORE detached Guest A stale write) ---"
xl dmesg -c >/dev/null; xl debug-key Q; xl debug-key M; sleep 1
xl dmesg | grep -E "0000:00:04.0|MSI-X"

echo "--- 6. Detached Guest A reads stale gtable (seq=1) ---"
xenstore-write /local/domain/$domA/data/cmd r
xenstore-write /local/domain/$domA/data/seq 1
sleep 2
grep "U55_C10_OP seq=1" /tmp/guestA.con || tail -n 5 /tmp/guestA.con

echo "--- 7. Detached Guest A writes mask=1 to stale gtable entries 0,1,2 (seq=2) ---"
xenstore-write /local/domain/$domA/data/cmd m
xenstore-write /local/domain/$domA/data/seq 2
sleep 2
grep "U55_C10_OP seq=2" /tmp/guestA.con || tail -n 5 /tmp/guestA.con
echo "--- xl debug-keys Q & M AFTER detached Guest A wrote mask=1 ---"
xl dmesg -c >/dev/null; xl debug-key Q; xl debug-key M; sleep 1
xl dmesg | grep -E "0000:00:04.0|MSI-X"
echo "--- Wait 8s to observe Guest B live pings & MSI-X interrupts while masked ---"
sleep 8
grep "NET_C10_PING" /tmp/guestB.con | tail -n 6

echo "--- 8. Detached Guest A writes unmask=0 to stale gtable entries 0,1,2 (seq=3) ---"
xenstore-write /local/domain/$domA/data/cmd u
xenstore-write /local/domain/$domA/data/seq 3
sleep 2
grep "U55_C10_OP seq=3" /tmp/guestA.con || tail -n 5 /tmp/guestA.con
echo "--- xl debug-keys Q & M AFTER detached Guest A wrote unmask=0 ---"
xl dmesg -c >/dev/null; xl debug-key Q; xl debug-key M; sleep 1
xl dmesg | grep -E "0000:00:04.0|MSI-X"
echo "--- Wait 8s to observe Guest B live pings recovery ---"
sleep 8
grep "NET_C10_PING" /tmp/guestB.con | tail -n 6

xenstore-write /local/domain/$domA/data/cmd q
xenstore-write /local/domain/$domA/data/seq 4
sleep 1
kill $pidA $pidB 2>/dev/null || true; wait $pidA $pidB 2>/dev/null || true
echo "--- Full Guest A console ---"
cat /tmp/guestA.con
echo "--- Full Guest B NET_C10_PING timeline ---"
grep -E "GUEST_NET_C10|PCI-MSIX|NET_C10_PING" /tmp/guestB.con
xl destroy u55-guestB 2>/dev/null || true
xl destroy u55-guestA 2>/dev/null || true
xl list
echo STEP4_DONE
REMOTE
} 2>&1 | tee "$LOGDIR/${inst}.log"
cp "/dev/shm/exp-u55/runs/$inst/serial.log" "$LOGDIR/${inst}-serial.log"
