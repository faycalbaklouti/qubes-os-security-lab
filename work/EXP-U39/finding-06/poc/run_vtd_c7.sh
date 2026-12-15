#!/bin/bash
set -uo pipefail
BASE=/srv/qubes-lab/runs/exp-u39
VM="$BASE/vm"; LOGDIR="$BASE/logs"; mkdir -p "$LOGDIR"
tag="$1"; port="$2"; inst="c7vtd-${tag}"
RDIR="$BASE/runs/$inst"
cleanup() { "$BASE/vm_ctl.sh" stop "$inst" 2>/dev/null || true; }
trap cleanup EXIT
SSH="ssh -i $VM/vmkey -o BatchMode=yes -o StrictHostKeyChecking=no -o UserKnownHostsFile=/dev/null -o LogLevel=ERROR -o ConnectTimeout=5 -o ServerAliveInterval=5 -o ServerAliveCountMax=3 -p $port root@127.0.0.1"
qmon() {
  python3 - "$RDIR/mon.sock" "$1" <<'PY'
import socket, sys, time
s = socket.socket(socket.AF_UNIX, socket.SOCK_STREAM)
s.settimeout(3)
s.connect(sys.argv[1])
time.sleep(0.2)
try: s.recv(4096)
except Exception: pass
s.sendall((sys.argv[2] + "\n").encode())
time.sleep(0.3)
out = b""
while True:
    try:
        chunk = s.recv(4096)
        if not chunk: break
        out += chunk
    except Exception:
        break
print(out.decode("utf-8", errors="replace").strip())
s.close()
PY
}
{
echo "aws3 host=$(hostname) boot_id=$(cat /proc/sys/kernel/random/boot_id) ksm_run=$(cat /sys/kernel/mm/ksm/run) build=$tag xen.gz sha256=$(sha256sum $BASE/builds/$tag/xen.gz | cut -c1-16) test=C7_vtd_quarantine_mfn0"
QEMU_EXTRA="-machine q35,kernel-irqchip=split,accel=kvm,mem-merge=on -cpu host,+vmx,+invtsc -device intel-iommu,intremap=on,caching-mode=on,snoop-control=on -netdev user,id=ptnet,restrict=on -device e1000e,netdev=ptnet,bus=pcie.0,addr=0x4 -monitor unix:$RDIR/mon.sock,server,nowait"
"$BASE/vm_ctl.sh" start "$inst" "$port" "$tag" \
  "dom0_mem=1536M,max:1536M dom0_max_vcpus=4 console=com1 com1=115200,8n1 loglvl=all guest_loglvl=all iommu=force,verbose rmrr=0x7ffd9=00:04.0 noreboot" \
  "xen-pciback.hide=(0000:00:04.0)" \
  "$QEMU_EXTRA"
$SSH "echo dom0_boot_id=\$(cat /proc/sys/kernel/random/boot_id); xl info | grep -E 'xen_version|xen_extra|xen_commandline'; xl dmesg | grep -iE 'rmrr|quarantine|0000:00:04'"
echo "=== STEP 0: Physical MFN 0 BEFORE any deassign_device ==="
qmon "xp /8gx 0x0"
$SSH "modprobe xen-pciback 2>/dev/null; xl pci-assignable-add 0000:00:04.0; echo assignable_rc=\$?"
echo "=== STEP 1: Physical MFN 0 AFTER xl pci-assignable-add (1st deassign_device -> RMRR quarantine created) ==="
qmon "xp /8gx 0x0"
$SSH '
cat > /tmp/c7.cfg <<CFG
name = "u39-c7"
type = "hvm"
vcpus = 1
memory = 64
bios_path_override = "/usr/share/seabios/bios-256k.bin"
pci = [ "0000:00:04.0" ]
on_reboot = "destroy"
on_crash = "destroy"
CFG
xl create -p /tmp/c7.cfg 2>&1 | tail -n 2
xl destroy u39-c7 2>&1
echo "cycle1_done"
'
echo "=== STEP 2: Physical MFN 0 AFTER guest #1 destroy (2nd deassign_device) ==="
qmon "xp /8gx 0x0"
$SSH '
xl create -p /tmp/c7.cfg 2>&1 | tail -n 2
xl destroy u39-c7 2>&1
xl dmesg | grep -iE "rmrr|quarantine|0000:00:04|assign|deassign" | tail -n 20
echo STAGE_DONE
'
echo "=== STEP 3: Physical MFN 0 AFTER guest #2 destroy (3rd deassign_device) ==="
qmon "xp /8gx 0x0"
} 2>&1 | tee "$LOGDIR/${inst}.log"
cp "$BASE/runs/$inst/serial.log" "$LOGDIR/${inst}-serial.log"
