#!/bin/bash
set -uo pipefail
BASE=/srv/qubes-lab/runs/exp-u39
VM="$BASE/vm"; LOGDIR="$BASE/logs"; mkdir -p "$LOGDIR"
tag="$1"; port="$2"; inst="h3full-${tag}"
cleanup() { "$BASE/vm_ctl.sh" stop "$inst" 2>/dev/null || true; }
trap cleanup EXIT
SSH="ssh -i $VM/vmkey -o BatchMode=yes -o StrictHostKeyChecking=no -o UserKnownHostsFile=/dev/null -o LogLevel=ERROR -o ConnectTimeout=5 -o ServerAliveInterval=5 -o ServerAliveCountMax=3 -p $port root@127.0.0.1"
{
echo "aws3 host=$(hostname) boot_id=$(cat /proc/sys/kernel/random/boot_id) ksm_run=$(cat /sys/kernel/mm/ksm/run) build=$tag xen.gz sha256=$(sha256sum $BASE/builds/$tag/xen.gz | cut -c1-16) test=H3_full"
"$BASE/vm_ctl.sh" start "$inst" "$port" "$tag" \
  "dom0_mem=1536M,max:1536M dom0_max_vcpus=4 console=com1 com1=115200,8n1 loglvl=all guest_loglvl=all iommu=force,verbose noreboot" \
  "xen-pciback.hide=(0000:00:04.0)(0000:00:05.0)(0000:00:06.0)" || {
    for w in $(seq 1 30); do
      timeout 6 $SSH "xl list >/dev/null" 2>/dev/null && break
      sleep 2
    done
  }
tar -C "$BASE/xtf" -cf - tests/u39-msix-race tests/xke2e-msix-race tests/u39-h3-hammer tests/u39-dmprobe | \
  $SSH "mkdir -p /root/u39/xtf && tar -C /root/u39/xtf -xf - && ls -la /root/u39/xtf/tests/u39-msix-race/test-hvm64-u39-msix-race /root/u39/xtf/tests/u39-h3-hammer/test-hvm64-u39-h3-hammer"
$SSH "bash -s" <<'REMOTE'
echo "dom0_boot_id=$(cat /proc/sys/kernel/random/boot_id)"
xl info | grep -E "xen_version|xen_extra|virt_caps"
modprobe xen-pciback 2>/dev/null || true
xl pci-assignable-add 0000:00:04.0 2>&1 || true
bar3_hex=$(setpci -s 00:04.0 1c.l)
bar3_addr=$(python3 -c "print(hex(int('$bar3_hex',16) & ~0xf))")
echo "00:04.0 BAR3=$bar3_addr"
rst() {
  xl pci-assignable-remove 0000:00:04.0 >/dev/null 2>&1 || true
  setpci -s 00:04.0 a2.w=0000
  c=$(setpci -s 00:04.0 a2.w)
  xl pci-assignable-add 0000:00:04.0 >/dev/null 2>&1 || true
  echo "rst msix_ctrl=$c"
}
echo "=== PART 1: H3 high-rate direct stubdom map_pirq/unmap_pirq vs 3-AP msixtbl_read ==="
rst
cat > /tmp/h3-hammer.cfg <<CFG
name = "u39-h3-hammer"
type = "hvm"
vcpus = 4
memory = 128
firmware_override = "/root/u39/xtf/tests/u39-h3-hammer/test-hvm64-u39-h3-hammer"
pci = [ "0000:00:04.0" ]
on_reboot = "destroy"
on_crash = "destroy"
CFG
cat > /tmp/dm.cfg <<CFG
name = "u39-dm"
type = "pv"
memory = 32
kernel = "/root/u39/xtf/tests/u39-dmprobe/test-pv64-u39-dmprobe"
on_crash = "preserve"
CFG
xl create -p /tmp/h3-hammer.cfg 2>&1 | tail -n 2
t=$(xl domid u39-h3-hammer); echo "hammer domid=$t"
timeout 90 xl console u39-h3-hammer > /tmp/hammer.con 2>&1 &
hpid=$!
sleep 1
xl unpause u39-h3-hammer
for i in $(seq 1 30); do
  grep -q "H3_HAMMER_READY" /tmp/hammer.con && break
  sleep 1
done
grep "H3_HAMMER_READY" /tmp/hammer.con || cat /tmp/hammer.con
xl create -p /tmp/dm.cfg 2>&1 | tail -n 1
s=$(xl domid u39-dm); echo "dm domid=$s"
python3 - "$s" "$t" <<'PY'
import ctypes, sys
s, t = map(int, sys.argv[1:])
x = ctypes.CDLL("libxenctrl.so.4.19", use_errno=True)
x.xc_interface_open.restype = ctypes.c_void_p
x.xc_interface_open.argtypes = [ctypes.c_void_p, ctypes.c_void_p, ctypes.c_uint]
x.xc_domain_set_target.argtypes = [ctypes.c_void_p, ctypes.c_uint32, ctypes.c_uint32]
h = x.xc_interface_open(None, None, 0)
print("set_target(d%d -> d%d) rc=%d" % (s, t, x.xc_domain_set_target(h, s, t)))
PY
for kv in "mode 1" "target $t" "devfn 32" "tbase $bar3_addr" "iters 15000"; do
  set -- $kv; xenstore-write /local/domain/$s/u39/$1 "$2"
done
xenstore-chmod -r /local/domain/$s/u39 n$s
timeout 75 xl console u39-dm > /tmp/dm.con 2>&1 &
cpid=$!
sleep 1
xl unpause u39-dm
for i in $(seq 1 60); do
  grep -q "C1_RACE_DONE" /tmp/dm.con && break
  sleep 1
done
xenstore-write /local/domain/$t/data/stop 1 2>/dev/null || true
sleep 2
kill $cpid $hpid 2>/dev/null || true
wait $cpid $hpid 2>/dev/null || true
echo "--- dm race console ---"
cat /tmp/dm.con
echo "--- hammer console ---"
cat /tmp/hammer.con
xl destroy u39-dm 2>/dev/null || true
xl destroy u39-h3-hammer 2>/dev/null || true
echo "=== PART 2: Guest-driven u39-msix-race (4 vCPU, 2500+400 toggles) ==="
cat > /tmp/u39-race.cfg <<CFG
name = "u39-race"
type = "hvm"
vcpus = 4
memory = 128
firmware_override = "/root/u39/xtf/tests/u39-msix-race/test-hvm64-u39-msix-race"
pci = [ "0000:00:04.0" ]
on_reboot = "destroy"
on_crash = "destroy"
CFG
rst; timeout 240 xl create -c /tmp/u39-race.cfg </dev/null 2>&1 | tail -n 14 || echo "race_rc=$?"
xl destroy u39-race 2>/dev/null || true
echo "=== PART 3: Repeated assign/deassign + normal HVM Linux e1000e MSI-X regression ==="
cat > /tmp/hvm-net.cfg <<CFG
name = "u39-net"
type = "hvm"
vcpus = 2
memory = 512
bios_path_override = "/usr/share/seabios/bios-256k.bin"
kernel = "/boot/vmlinuz"
ramdisk = "/root/u39/guest-initrd.gz"
cmdline = "console=ttyS0 rdinit=/init u39_action=net_smoke"
pci = [ "0000:00:04.0" ]
on_reboot = "destroy"
on_crash = "destroy"
CFG
rst; timeout 60 xl create -c /tmp/hvm-net.cfg </dev/null 2>&1 | grep -E "e1000e|MSI-X|interrupts|packet loss|GUEST_|INIT" | tail -n 20 || true
xl destroy u39-net 2>/dev/null || true
echo "=== PART 4: Repeated assign/deassign loop x6 ==="
cat > /tmp/hvm-cyc.cfg <<CFG
name = "u39-cyc"
type = "hvm"
vcpus = 1
memory = 64
bios_path_override = "/usr/share/seabios/bios-256k.bin"
pci = [ "0000:00:04.0" ]
on_reboot = "destroy"
on_crash = "destroy"
CFG
ok_cyc=0
for i in 1 2 3 4 5 6; do
  rst >/dev/null
  if xl create -p /tmp/hvm-cyc.cfg >/dev/null 2>&1; then
    xl destroy u39-cyc >/dev/null 2>&1 && ok_cyc=$((ok_cyc + 1))
  fi
done
echo "assign_deassign_ok=$ok_cyc/6"
xl list
xl pci-assignable-list
echo "=== PART 5: xl dmesg crash/fault check ==="
xl dmesg | grep -E "Assertion|BUG at|Xen BUG|FATAL|Panic|page fault|DMAR.*fault|IOMMU.*fault" | head -n 20
echo STAGE_DONE
REMOTE
echo "ssh_rc=$?"
sleep 2
echo "=== serial: crash markers ==="
grep -a -n -E "FATAL|Panic|PAGE FAULT|Xen call trace|Assertion|BUG at|C1_RACE_|H3_HAMMER_" "$BASE/runs/$inst/serial.log" | tail -n 40
grep -a -n -A 16 "Xen call trace" "$BASE/runs/$inst/serial.log" | head -n 30
} 2>&1 | tee "$LOGDIR/${inst}.log"
cp "$BASE/runs/$inst/serial.log" "$LOGDIR/${inst}-serial.log"
