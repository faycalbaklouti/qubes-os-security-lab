#!/bin/bash
set -uo pipefail
BASE=/srv/qubes-lab/runs/exp-u39
VM="$BASE/vm"; LOGDIR="$BASE/logs"; mkdir -p "$LOGDIR"
tag="$1"; port="$2"; inst="c10v2-${tag}"
cleanup() { "$BASE/vm_ctl.sh" stop "$inst" 2>/dev/null || true; }
trap cleanup EXIT
SSH="ssh -i $VM/vmkey -o BatchMode=yes -o StrictHostKeyChecking=no -o UserKnownHostsFile=/dev/null -o LogLevel=ERROR -o ConnectTimeout=5 -o ServerAliveInterval=5 -o ServerAliveCountMax=3 -p $port root@127.0.0.1"
{
echo "aws3 host=$(hostname) boot_id=$(cat /proc/sys/kernel/random/boot_id) ksm_run=$(cat /sys/kernel/mm/ksm/run) build=$tag xen.gz sha256=$(sha256sum $BASE/builds/$tag/xen.gz | cut -c1-16) test=C6b_C10_F1_v2"
"$BASE/vm_ctl.sh" start "$inst" "$port" "$tag" \
  "dom0_mem=1536M,max:1536M dom0_max_vcpus=4 console=com1 com1=115200,8n1 loglvl=all guest_loglvl=all iommu=force,verbose noreboot" \
  "xen-pciback.hide=(0000:00:04.0)"
tar -C "$BASE/xtf" -cf - tests/u39-dmprobe tests/u39-c10-guest | $SSH "mkdir -p /root/u39/xtf && tar -C /root/u39/xtf -xf -"
scp -i "$VM/vmkey" -o BatchMode=yes -o StrictHostKeyChecking=no -o UserKnownHostsFile=/dev/null -o LogLevel=ERROR -P "$port" "$BASE/tests/u39_maskall_leak.py" root@127.0.0.1:/tmp/u39_maskall_leak.py
$SSH "bash -s" <<'REMOTE'
echo "dom0_boot_id=$(cat /proc/sys/kernel/random/boot_id)"
xl info | grep -E "xen_version|xen_extra|virt_caps"
modprobe xen-pciback 2>/dev/null || true
xl pci-assignable-add 0000:00:04.0
bar3_hex=$(setpci -s 00:04.0 1c.l)
bar3_addr=$(python3 -c "print(hex(int('$bar3_hex',16) & ~0xf))")
echo "00:04.0 BAR3=$bar3_addr"
cat > /tmp/c10a.cfg <<CFG
name = "u39-c10a"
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

echo "=== PART 1: C6b (gtable=0 unbind drops live msixtbl_entry refcnt to 0) ==="
xl create -p /tmp/c10a.cfg 2>&1 | tail -n 2
t=$(xl domid u39-c10a); echo "c10a domid=$t"
xenstore-write /local/domain/$t/data/go 0
xenstore-chmod -r /local/domain/$t/data r$t
timeout 45 xl console u39-c10a > /tmp/c10a.con 2>&1 &
tpid=$!
sleep 1
xl unpause u39-c10a
for i in $(seq 1 30); do grep -q "C10_GUEST_READY" /tmp/c10a.con && break; sleep 1; done
grep "C10_GUEST_READY" /tmp/c10a.con || cat /tmp/c10a.con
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
for kv in "mode 62" "target $t" "devfn 32" "tbase $bar3_addr" "nr 5"; do
  set -- $kv; xenstore-write /local/domain/$s/u39/$1 "$2"
done
xenstore-chmod -r /local/domain/$s/u39 n$s
timeout 15 xl console u39-dm > /tmp/dm.con 2>&1 &
cpid=$!
sleep 1
xl unpause u39-dm
sleep 4
kill $cpid 2>/dev/null || true; wait $cpid 2>/dev/null || true
cat /tmp/dm.con
echo "--- C6b MSI state BEFORE guest writes mask=1 ---"
xl dmesg -c >/dev/null; xl debug-key M; sleep 1
xl dmesg | grep "MSI-X" | tail -n 6
xenstore-write /local/domain/$t/data/go 1
sleep 3
kill $tpid 2>/dev/null || true; wait $tpid 2>/dev/null || true
grep -E "C10_GUEST_|Test result" /tmp/c10a.con || cat /tmp/c10a.con
echo "--- C6b MSI state AFTER guest wrote mask=1 (stock deletes msixtbl_entry -> mask stays 0; patched keeps entry -> mask becomes G/1!) ---"
xl dmesg -c >/dev/null; xl debug-key M; sleep 1
xl dmesg | grep "MSI-X" | tail -n 6
xl destroy u39-dm 2>/dev/null || true
xl destroy u39-c10a 2>/dev/null || true

echo "=== PART 2: C10 (deassign_device leaves stale msixtbl_entry -> cross-domain MSI-X masking) ==="
xl pci-assignable-remove 0000:00:04.0 >/dev/null 2>&1 || true
setpci -s 00:04.0 a2.w=0000
xl pci-assignable-add 0000:00:04.0 >/dev/null 2>&1 || true
xl create -p /tmp/c10a.cfg 2>&1 | tail -n 2
t1=$(xl domid u39-c10a); echo "C10 guest A domid=$t1"
xenstore-write /local/domain/$t1/data/go 0
xenstore-chmod -r /local/domain/$t1/data r$t1
timeout 60 xl console u39-c10a > /tmp/c10a2.con 2>&1 &
tp1=$!
sleep 1
xl unpause u39-c10a
for i in $(seq 1 30); do grep -q "C10_GUEST_READY" /tmp/c10a2.con && break; sleep 1; done
grep "C10_GUEST_READY" /tmp/c10a2.con || cat /tmp/c10a2.con
echo "--- Unmapping d$t1 pirqs (without msixtbl_pt_unregister, matching libxl_pci detach timeout) + deassign_device ---"
python3 - "$t1" <<'PY'
import ctypes, sys
t1 = int(sys.argv[1])
x = ctypes.CDLL("libxenctrl.so.4.19", use_errno=True)
x.xc_interface_open.restype = ctypes.c_void_p
x.xc_interface_open.argtypes = [ctypes.c_void_p, ctypes.c_void_p, ctypes.c_uint]
x.xc_physdev_unmap_pirq.argtypes = [ctypes.c_void_p, ctypes.c_uint32, ctypes.c_int]
x.xc_deassign_device.argtypes = [ctypes.c_void_p, ctypes.c_uint32, ctypes.c_uint32]
h = x.xc_interface_open(None, None, 0)
unmapped = []
for p in range(16, 128):
    if x.xc_physdev_unmap_pirq(h, t1, p) == 0:
        unmapped.append(p)
print("unmapped pirqs from d%d: %s" % (t1, unmapped))
rc = x.xc_deassign_device(h, t1, (0 << 16) | (0 << 8) | 0x20)
print("xc_deassign_device(d%d, 00:04.0) rc=%d errno=%d" % (t1, rc, ctypes.get_errno()))
PY
setpci -s 00:04.0 a2.w=0000
cat > /tmp/c10b.cfg <<CFG
name = "u39-c10b"
type = "hvm"
vcpus = 1
memory = 128
firmware_override = "/root/u39/xtf/tests/u39-c10-guest/test-hvm64-u39-c10-guest"
pci = [ "0000:00:04.0" ]
on_reboot = "destroy"
on_crash = "destroy"
CFG
xl create -p /tmp/c10b.cfg 2>&1 | tail -n 2
t2=$(xl domid u39-c10b 2>/dev/null || echo none); echo "C10 guest B domid=$t2"
xenstore-write /local/domain/$t2/data/go 0
xenstore-chmod -r /local/domain/$t2/data r$t2
timeout 40 xl console u39-c10b > /tmp/c10b.con 2>&1 &
tp2=$!
sleep 1
xl unpause u39-c10b
for i in $(seq 1 30); do grep -q "C10_GUEST_READY" /tmp/c10b.con && break; sleep 1; done
grep "C10_GUEST_READY" /tmp/c10b.con || cat /tmp/c10b.con
echo "--- C10 Guest B MSI-X state BEFORE detached Guest A writes stale gtable ---"
xl dmesg -c >/dev/null; xl debug-key M; sleep 1
xl dmesg | grep "MSI-X" | tail -n 6
echo "--- Triggering detached Guest A (d$t1) to write mask=1 to stale gtable 0xf10c000c ---"
xenstore-write /local/domain/$t1/data/go 1
sleep 3
kill $tp1 $tp2 2>/dev/null || true; wait $tp1 $tp2 2>/dev/null || true
grep -E "C10_GUEST_|Test result" /tmp/c10a2.con || cat /tmp/c10a2.con
echo "--- C10 Guest B MSI-X state AFTER detached Guest A wrote mask=1 (stock: mask=1/ G/1 cross-domain! patched: mask=1/  /0!) ---"
xl dmesg -c >/dev/null; xl debug-key M; sleep 1
xl dmesg | grep "MSI-X" | tail -n 6
xl destroy u39-c10b 2>/dev/null || true
xl destroy u39-c10a 2>/dev/null || true

echo "=== PART 3: F1 (msix_capability_init host_maskall leak check) ==="
xl pci-assignable-remove 0000:00:04.0 >/dev/null 2>&1 || true
setpci -s 00:04.0 a2.w=0000
python3 /tmp/u39_maskall_leak.py; echo "f1_rc=$?"
xl pci-assignable-add 0000:00:04.0 2>&1; echo "f1_assignable_add_rc=$?"
echo STAGE_DONE
REMOTE
echo "ssh_rc=$?"
} 2>&1 | tee "$LOGDIR/${inst}.log"
cp "$BASE/runs/$inst/serial.log" "$LOGDIR/${inst}-serial.log"
