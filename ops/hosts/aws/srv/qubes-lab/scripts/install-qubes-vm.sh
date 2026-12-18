#!/bin/bash
set -euo pipefail
LAB=/srv/qubes-lab
VM="$LAB/vm"
ISO="$LAB/iso/Qubes-R4.3.2-x86_64.iso"

# Kill any previous lab qemu if present
pkill -f "qubes-4.3.2.qcow2" 2>/dev/null || true
rm -f "$VM/qmp.sock" "$VM/hvc1.sock" "$VM/com1-install.log"

# Build GPT-partitioned ext4 image labeled QUBES_OEM (matches Qubes GRUB search -l QUBES_OEM & install_oem.pm)
rm -f "$VM/qubes-oem.img" "$VM/qubes-oem-part.ext4"
dd if=/dev/zero of="$VM/qubes-oem-part.ext4" bs=1M count=32 status=none
mkdir -p "$VM/oem-root"
cp "$VM/oem/ks.cfg" "$VM/oem-root/ks.cfg"
# Create ext4 filesystem with label QUBES_OEM populated with /ks.cfg without needing loop mount!
mke2fs -t ext4 -L QUBES_OEM -d "$VM/oem-root" -F "$VM/qubes-oem-part.ext4" >/dev/null 2>&1

# Embed into a GPT disk image (1MB offset + 32MB partition + 1MB backup GPT = 34MB)
dd if=/dev/zero of="$VM/qubes-oem.img" bs=1M count=35 status=none
sfdisk "$VM/qubes-oem.img" >/dev/null <<'SFEOF'
label: gpt
start=2048, size=65536, type=0FC63DAF-8483-4772-8E79-3D69D8477DE4
SFEOF
dd if="$VM/qubes-oem-part.ext4" of="$VM/qubes-oem.img" bs=512 seek=2048 conv=notrunc status=none
rm -f "$VM/qubes-oem-part.ext4"

# Verify ks.cfg is readable inside QUBES_OEM
blkid "$VM/qubes-oem.img" || true

# Recreate fresh 120G qcow2 disk
rm -f "$VM/qubes-4.3.2.qcow2"
qemu-img create -f qcow2 "$VM/qubes-4.3.2.qcow2" 120G

# Helper: after 12s, send 'ret' via QMP to boot GRUB default (qubes-oem) immediately instead of waiting 60s
(
  sleep 12
  python3 - <<'PYEOF'
import socket, json, time
s = socket.socket(socket.AF_UNIX, socket.SOCK_STREAM)
s.settimeout(5)
try:
    s.connect("/srv/qubes-lab/vm/qmp.sock")
    s.recv(4096)
    s.sendall(json.dumps({"execute": "qmp_capabilities"}).encode() + b"\n")
    s.recv(4096)
    s.sendall(json.dumps({"execute": "send-key", "arguments": {"keys": [{"type": "qcode", "data": "ret"}]}}).encode() + b"\n")
    s.recv(4096)
    print("QMP_SENT_RET", flush=True)
except Exception as e:
    print("QMP_ERR", e, flush=True)
finally:
    s.close()
PYEOF
) &

echo "STARTING_QUBES_INSTALL"
qemu-system-x86_64   -name qubes-4.3.2-install   -machine q35,kernel-irqchip=split,accel=kvm   -cpu host,+vmx,+invtsc   -smp 16   -m 32768   -device virtio-scsi-pci,id=scsi0   -drive file="$VM/qubes-4.3.2.qcow2",format=qcow2,if=none,id=hd0,cache=writeback   -device scsi-hd,bus=scsi0.0,drive=hd0,bootindex=2   -drive file="$VM/qubes-oem.img",format=raw,if=none,id=oem0,readonly=on   -device scsi-hd,bus=scsi0.0,drive=oem0   -drive file="$ISO",format=raw,media=cdrom,readonly=on,if=none,id=cd0   -device ide-cd,drive=cd0,bootindex=1   -netdev user,id=net0   -device e1000e,netdev=net0   -device virtio-serial-pci   -chardev socket,id=hvc1,path="$VM/hvc1.sock",server=on,wait=off   -device virtconsole,chardev=hvc1,name=hvc1   -serial file:"$VM/com1-install.log"   -qmp unix:"$VM/qmp.sock",server=on,wait=off   -vnc 127.0.0.1:1   -display none   -no-reboot

echo "QUBES_INSTALL_EXITED rc=$?"
qemu-img info "$VM/qubes-4.3.2.qcow2" | tee "$LAB/evidence/install-disk-info.txt"
echo "QUBES_INSTALL_COMPLETE"
