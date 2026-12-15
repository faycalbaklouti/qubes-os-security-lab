#!/bin/bash
set -uo pipefail
BASE=/srv/qubes-lab/runs/exp-u39
VM="$BASE/vm"; LOGDIR="$BASE/logs"; mkdir -p "$LOGDIR"
tag="$1"; port="$2"; inst="c2-${tag}"
cleanup() { "$BASE/vm_ctl.sh" stop "$inst" 2>/dev/null || true; }
trap cleanup EXIT
SSH="ssh -i $VM/vmkey -o BatchMode=yes -o StrictHostKeyChecking=no -o UserKnownHostsFile=/dev/null -o LogLevel=ERROR -o ConnectTimeout=5 -o ServerAliveInterval=5 -o ServerAliveCountMax=3 -p $port root@127.0.0.1"
{
echo "aws3 host=$(hostname) boot_id=$(cat /proc/sys/kernel/random/boot_id) ksm_run=$(cat /sys/kernel/mm/ksm/run) build=$tag xen.gz sha256=$(sha256sum $BASE/builds/$tag/xen.gz | cut -c1-16) test=C2_msix_to_msi_mmio_ro"
"$BASE/vm_ctl.sh" start "$inst" "$port" "$tag" \
  "dom0_mem=1536M,max:1536M dom0_max_vcpus=4 console=com1 com1=115200,8n1 loglvl=all guest_loglvl=all iommu=force,verbose noreboot" \
  "xen-pciback.hide=(0000:00:04.0)(0000:00:05.0)(0000:00:06.0)"
tar -C "$BASE/xtf" -cf - tests/u39-dmprobe tests/u39-c10-guest | $SSH "mkdir -p /root/u39/xtf && tar -C /root/u39/xtf -xf -"
$SSH "bash -s" <<'REMOTE'
echo "dom0_boot_id=$(cat /proc/sys/kernel/random/boot_id)"
xl info | grep -E "xen_version|xen_extra|virt_caps"
modprobe xen-pciback 2>/dev/null
xl pci-assignable-add 0000:00:04.0
bar3_hex=$(setpci -s 00:04.0 1c.l)
bar3_mfn=$(python3 -c "print(hex((int('$bar3_hex',16) & ~0xf) >> 12))")
echo "00:04.0 BAR3=0x$bar3_hex mfn=$bar3_mfn"
cat > /tmp/tgt.cfg <<CFG
name = "u39-tgt"
type = "hvm"
vcpus = 1
memory = 128
firmware_override = "/root/u39/xtf/tests/u39-c10-guest/test-hvm64-u39-c10-guest"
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
xl create -p /tmp/tgt.cfg 2>&1 | tail -n 2
t=$(xl domid u39-tgt); echo "target domid=$t"
timeout 60 xl console u39-tgt > /tmp/tgt.con 2>&1 &
tpid=$!
sleep 1
xl unpause u39-tgt
for i in $(seq 1 30); do
  grep -q "C10_GUEST_READY" /tmp/tgt.con && break
  sleep 1
done
echo "--- tgt console ---"
cat /tmp/tgt.con
xl create -p /tmp/dm.cfg 2>&1 | tail -n 1
s=$(xl domid u39-dm); echo "probe domid=$s"
python3 - "$s" "$t" "$bar3_mfn" <<'PY'
import ctypes, sys
s, t = int(sys.argv[1]), int(sys.argv[2])
mfn = int(sys.argv[3], 16)
x = ctypes.CDLL("libxenctrl.so.4.19", use_errno=True)
x.xc_interface_open.restype = ctypes.c_void_p
x.xc_interface_open.argtypes = [ctypes.c_void_p, ctypes.c_void_p, ctypes.c_uint]
x.xc_domain_set_target.argtypes = [ctypes.c_void_p, ctypes.c_uint32, ctypes.c_uint32]
x.xc_domain_iomem_permission.argtypes = [ctypes.c_void_p, ctypes.c_uint32, ctypes.c_ulong, ctypes.c_ulong, ctypes.c_uint8]
h = x.xc_interface_open(None, None, 0)
print("set_target(d%d -> d%d) rc=%d" % (s, t, x.xc_domain_set_target(h, s, t)))
print("iomem_permission(d%d, %#x, 4) rc=%d" % (s, mfn, x.xc_domain_iomem_permission(h, s, mfn, 4, 1)))
PY
for kv in "mode 2" "target $t" "devfn 32" "mfn $bar3_mfn" "nr 2"; do
  set -- $kv; xenstore-write /local/domain/$s/u39/$1 "$2"
done
xenstore-chmod -r /local/domain/$s/u39 n$s
timeout 15 xl console u39-dm > /tmp/dm.con 2>&1 &
cpid=$!
sleep 1
echo "unpausing probe d$s"
xl unpause u39-dm
sleep 6
kill $cpid $tpid 2>/dev/null || true
wait $cpid $tpid 2>/dev/null || true
echo "--- probe console ---"
cat /tmp/dm.con
echo "--- xl dmesg C2 markers ---"
xl dmesg | grep -E "MSI-X already in use|Forcing read-only|mmio_ro|WARN|rangeset" | tail -n 20
xl destroy u39-dm 2>/dev/null; xl destroy u39-tgt 2>/dev/null
echo "--- xl dmesg after destroy ---"
xl dmesg | grep -E "WARN|BUG|Assertion|rangeset|msi\.c" | tail -n 15
echo STAGE_DONE
REMOTE
echo "ssh_rc=$?"
} 2>&1 | tee "$LOGDIR/${inst}.log"
cp "$BASE/runs/$inst/serial.log" "$LOGDIR/${inst}-serial.log"
