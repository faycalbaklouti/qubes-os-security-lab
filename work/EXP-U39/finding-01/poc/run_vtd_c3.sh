#!/bin/bash
set -uo pipefail
BASE=/srv/qubes-lab/runs/exp-u39
VM="$BASE/vm"; LOGDIR="$BASE/logs"; mkdir -p "$LOGDIR"
tag="$1"; port="$2"; inst="c3-${tag}"
cleanup() { "$BASE/vm_ctl.sh" stop "$inst" 2>/dev/null || true; }
trap cleanup EXIT
SSH="ssh -i $VM/vmkey -o BatchMode=yes -o StrictHostKeyChecking=no -o UserKnownHostsFile=/dev/null -o LogLevel=ERROR -o ConnectTimeout=5 -o ServerAliveInterval=5 -o ServerAliveCountMax=3 -p $port root@127.0.0.1"
{
echo "aws3 host=$(hostname) boot_id=$(cat /proc/sys/kernel/random/boot_id) ksm_run=$(cat /sys/kernel/mm/ksm/run) build=$tag xen.gz sha256=$(sha256sum $BASE/builds/$tag/xen.gz | cut -c1-16) test=C3_vtd_alloc_remap_entry"
"$BASE/vm_ctl.sh" start "$inst" "$port" "$tag" \
  "dom0_mem=1536M,max:1536M dom0_max_vcpus=4 console=com1 com1=115200,8n1 loglvl=all guest_loglvl=all iommu=force,verbose noreboot" \
  "xen-pciback.hide=(0000:00:04.0)(0000:00:05.0)"
tar -C "$BASE/xtf" -cf - tests/u39-dmprobe | $SSH "mkdir -p /root/u39/xtf && tar -C /root/u39/xtf -xf -"
$SSH "bash -s" <<'REMOTE'
echo "dom0_boot_id=$(cat /proc/sys/kernel/random/boot_id)"
xl info | grep -E "xen_version|xen_extra|virt_caps"
modprobe xen-pciback 2>/dev/null
xl pci-assignable-add 0000:00:04.0
xl pci-assignable-add 0000:00:05.0
echo "0000:00:06.0" > /sys/bus/pci/drivers/ahci/unbind 2>/dev/null || true
lspci -vvv -s 00:05.0 | grep -E "00:05.0|MSI"
cat > /tmp/tgt.cfg <<CFG
name = "u39-tgt"
type = "hvm"
vcpus = 1
memory = 512
bios_path_override = "/usr/share/seabios/bios-256k.bin"
kernel = "/boot/vmlinuz"
ramdisk = "/root/u39/guest-initrd.gz"
cmdline = "console=ttyS0 rdinit=/init u39_action=sleep modprobe.blacklist=e1000e,xhci_hcd,xhci_pci"
pci = [ "0000:00:04.0", "0000:00:05.0" ]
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
xl create /tmp/tgt.cfg 2>&1 | tail -n 2
sleep 8
t=$(xl domid u39-tgt); echo "target domid=$t"
xl pci-list u39-tgt
xl create -p /tmp/dm.cfg 2>&1 | tail -n 1
s=$(xl domid u39-dm); echo "probe domid=$s"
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
for kv in "mode 3" "target $t" "go 0" "done 0"; do
  set -- $kv; xenstore-write /local/domain/$s/u39/$1 "$2"
done
xenstore-chmod -r /local/domain/$s/u39 n$s
timeout 40 xl console u39-dm > /tmp/dm.con 2>&1 &
cpid=$!
sleep 1
xl unpause u39-dm
for i in $(seq 1 20); do
  grep -q "C3_GAP_ALLOC" /tmp/dm.con && break
  sleep 1
done
grep "C3_GAP_ALLOC" /tmp/dm.con || cat /tmp/dm.con
echo "--- Dom0 allocating victim MSI IRTE on Dom0 device 00:06.0 (devfn=0x30) ---"
python3 - <<'PY'
import ctypes
x = ctypes.CDLL("libxenctrl.so.4.19", use_errno=True)
x.xc_interface_open.restype = ctypes.c_void_p
x.xc_interface_open.argtypes = [ctypes.c_void_p, ctypes.c_void_p, ctypes.c_uint]
x.xc_physdev_map_pirq_msi.argtypes = [
    ctypes.c_void_p, ctypes.c_uint32, ctypes.c_int,
    ctypes.POINTER(ctypes.c_int), ctypes.c_int, ctypes.c_int,
    ctypes.c_int, ctypes.c_uint64]
h = x.xc_interface_open(None, None, 0)
pirq = ctypes.c_int(-1)
rc = x.xc_physdev_map_pirq_msi(h, 0, -1, ctypes.byref(pirq), 0x30, 0, 0, 0)
print("dom0 victim 00:06.0 map_pirq rc=%d pirq=%d errno=%d" % (rc, pirq.value, ctypes.get_errno()))
PY
echo "--- BEFORE_C3 IRTE TABLE (xl debug-key V) ---"
xl dmesg -c >/dev/null
xl debug-key V
sleep 1
xl dmesg | grep -E "iommu |Interrupt remapping|R:|P:|entry\[|\[[0-9a-f]+\]" | tail -n 60
echo "--- BEFORE_C3 MSI LIST (xl debug-key M) ---"
xl dmesg -c >/dev/null
xl debug-key M
sleep 1
xl dmesg | grep -E "MSI|0000:" | tail -n 25
echo "--- Triggering stubdom d$s: unmap gap + MULTI_MSI(nr=2) on 00:05.0 ---"
xenstore-write /local/domain/$s/u39/go 1
for i in $(seq 1 20); do
  grep -q "C3_MULTI_MSI" /tmp/dm.con && break
  sleep 1
done
echo "--- probe console ---"
cat /tmp/dm.con
echo "--- AFTER_C3 IRTE TABLE (xl debug-key V) ---"
xl dmesg -c >/dev/null
xl debug-key V
sleep 1
xl dmesg | grep -E "iommu |Interrupt remapping|R:|P:|entry\[|\[[0-9a-f]+\]" | tail -n 60
echo "--- AFTER_C3 MSI LIST (xl debug-key M) ---"
xl dmesg -c >/dev/null
xl debug-key M
sleep 1
xl dmesg | grep -E "MSI|0000:" | tail -n 25
xenstore-write /local/domain/$s/u39/done 1
sleep 2
kill $cpid 2>/dev/null || true
wait $cpid 2>/dev/null || true
xl destroy u39-dm 2>/dev/null; xl destroy u39-tgt 2>/dev/null
echo STAGE_DONE
REMOTE
echo "ssh_rc=$?"
} 2>&1 | tee "$LOGDIR/${inst}.log"
cp "$BASE/runs/$inst/serial.log" "$LOGDIR/${inst}-serial.log"
