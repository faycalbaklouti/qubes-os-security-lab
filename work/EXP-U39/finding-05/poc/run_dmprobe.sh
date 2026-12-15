#!/bin/bash
# EXP-U39 C5/C6: device-model bind_pt_irq probe on nested Xen (emulated VT-d).
# usage: run_dmprobe.sh <build-tag> <port> <5|6>
set -uo pipefail
BASE=/srv/qubes-lab/runs/exp-u39
VM="$BASE/vm"; LOGDIR="$BASE/logs"; mkdir -p "$LOGDIR"
tag="$1"; port="$2"; mode="$3"; inst="dm${mode}-${tag}"
SSH="ssh -i $VM/vmkey -o BatchMode=yes -o StrictHostKeyChecking=no -o UserKnownHostsFile=/dev/null -o LogLevel=ERROR -o ConnectTimeout=5 -o ServerAliveInterval=5 -o ServerAliveCountMax=3 -p $port root@127.0.0.1"
{
echo "aws3 host=$(hostname) boot_id=$(cat /proc/sys/kernel/random/boot_id) ksm_run=$(cat /sys/kernel/mm/ksm/run) build=$tag xen.gz sha256=$(sha256sum $BASE/builds/$tag/xen.gz | cut -c1-16) mode=C$mode"
"$BASE/vm_ctl.sh" start "$inst" "$port" "$tag" \
  "dom0_mem=1536M,max:1536M dom0_max_vcpus=4 console=com1 com1=115200,8n1 loglvl=all guest_loglvl=all iommu=force,verbose noreboot" \
  "xen-pciback.hide=(0000:00:04.0)(0000:00:05.0)(0000:00:06.0)"
tar -C "$BASE/xtf" -cf - tests/u39-dmprobe | $SSH "mkdir -p /root/u39/xtf && tar -C /root/u39/xtf -xf -"
$SSH "MODE=$mode bash -s" <<'REMOTE'
echo "dom0_boot_id=$(cat /proc/sys/kernel/random/boot_id)"
xl info | grep -E "xen_version|xen_extra|virt_caps"
modprobe xen-pciback 2>/dev/null
xl pci-assignable-add 0000:00:04.0
xl pci-assignable-add 0000:00:06.0
pcis='"0000:00:04.0"'
[ "$MODE" = 6 ] && pcis='"0000:00:04.0", "0000:00:06.0"'
cat > /tmp/tgt.cfg <<CFG
name = "u39-tgt"
type = "hvm"
vcpus = 1
memory = 512
bios_path_override = "/usr/share/seabios/bios-256k.bin"
kernel = "/boot/vmlinuz"
ramdisk = "/root/u39/guest-initrd.gz"
cmdline = "console=ttyS0 rdinit=/init u39_action=sleep modprobe.blacklist=ahci"
pci = [ $pcis ]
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
sleep 12
t=$(xl domid u39-tgt); echo "target domid=$t"
xl pci-list u39-tgt
vdev=$(xl pci-list u39-tgt | awk '$2=="0000:00:04.0"{print $1}'); vdev=${vdev##*:}
gdev=$((16#${vdev%%.*}))
gsi=$(cat /sys/bus/pci/devices/0000:00:04.0/irq)
echo "e1000e GSI=$gsi guest_slot=$gdev"
xl create -p /tmp/dm.cfg 2>&1 | tail -n 1
s=$(xl domid u39-dm); echo "probe domid=$s"
python3 - "$s" "$t" "$gsi" <<'PY'
import ctypes, sys
s, t, gsi = map(int, sys.argv[1:])
x = ctypes.CDLL("libxenctrl.so.4.19", use_errno=True)
x.xc_interface_open.restype = ctypes.c_void_p
x.xc_interface_open.argtypes = [ctypes.c_void_p, ctypes.c_void_p, ctypes.c_uint]
x.xc_domain_set_target.argtypes = [ctypes.c_void_p, ctypes.c_uint32, ctypes.c_uint32]
x.xc_domain_irq_permission.argtypes = [ctypes.c_void_p, ctypes.c_uint32, ctypes.c_uint32, ctypes.c_bool]
h = x.xc_interface_open(None, None, 0)
print("set_target(d%d -> d%d) rc=%d" % (s, t, x.xc_domain_set_target(h, s, t)))
print("irq_permission(d%d, gsi %d) rc=%d" % (s, gsi, x.xc_domain_irq_permission(h, s, gsi, True)))
PY
for kv in "mode $MODE" "target $t" "pirq $gsi" "gdev ${gdev:-0}" "devfn 48"; do
  set -- $kv; xenstore-write /local/domain/$s/u39/$1 "$2"
done
xenstore-chmod -r /local/domain/$s/u39 n$s
echo "unpausing probe d$s"
xl unpause u39-dm
sleep 8
xl dmesg | grep -E "\(d$s\)|pt_irq_create_bind|msixtbl" | tail -n 20
xl list
xl destroy u39-dm 2>/dev/null; xl destroy u39-tgt 2>/dev/null
echo STAGE_DONE
REMOTE
echo "ssh_rc=$?"
sleep 3
echo "=== serial: crash markers ==="
grep -a -n -E "FATAL|Panic|PAGE FAULT|Xen call trace|Assertion|BUG at|\(d[0-9]+\) (C5|C6|U39|mode|Test result|Success|Fail)" "$BASE/runs/$inst/serial.log" | head -n 40
grep -a -n -A 14 "Xen call trace" "$BASE/runs/$inst/serial.log" | head -n 30
} 2>&1 | tee "$LOGDIR/${inst}.log"
cp "$BASE/runs/$inst/serial.log" "$LOGDIR/${inst}-serial.log"
"$BASE/vm_ctl.sh" stop "$inst"
