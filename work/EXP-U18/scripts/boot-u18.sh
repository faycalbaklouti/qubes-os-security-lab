#!/bin/bash
# Boot a nested Qubes OS 4.3.2 lab: /srv/e2e/scripts/boot-lab.sh <labname>
# Disk: /srv/e2e/<labname>/vm/<labname>.qcow2 (qcow2 overlay on /srv/e2e/base/base-20261212.qcow2)
# Size: LAB_SMP (default 4 vCPUs) and LAB_MEM (default 12288 MiB). Guest RAM is KSM-mergeable (mem-merge=on).
set -euo pipefail
LABNAME="${1:?usage: boot-lab.sh <labname>}"
VM="/srv/qubes-lab/runs/completion-20261212/EXP-U18/lab/vm"
DISK="$VM/$LABNAME.qcow2"
[ -f "$DISK" ] || { echo "missing disk $DISK" >&2; exit 2; }

if [ -f "$VM/qemu.pid" ] && kill -0 "$(cat "$VM/qemu.pid")" 2>/dev/null; then
  echo "lab $LABNAME already running (pid $(cat "$VM/qemu.pid"))"
  exit 0
fi
rm -f "$VM/qmp.sock" "$VM/hvc1.sock" "$VM/dom0-ssh.sock" "$VM/vnc.sock" "$VM/qemu.pid"
[ -f "$VM/com1-boot.log" ] && mv -f "$VM/com1-boot.log" "$VM/com1-boot.prev.log"

echo "BOOTING_QUBES_4.3.2 lab=$LABNAME"
qemu-system-x86_64 \
  -name "qubes-$LABNAME" \
  -machine q35,kernel-irqchip=split,accel=kvm,mem-merge=on -device intel-iommu,intremap=on,caching-mode=on \
  -cpu host,+vmx,+invtsc \
  -smp "${LAB_SMP:-4}" \
  -m "${LAB_MEM:-12288}" \
  -device virtio-scsi-pci,id=scsi0 \
  -drive file="$DISK",format=qcow2,if=none,id=hd0,cache=writeback,discard=unmap \
  -device scsi-hd,bus=scsi0.0,drive=hd0,bootindex=1 \
  -netdev user,id=net0 \
  -device e1000e,netdev=net0 -netdev user,id=net1 -device e1000e,netdev=net1,id=pt1 -netdev user,id=net2 -device e1000e,netdev=net2,id=pt2 -netdev user,id=net3 -device e1000e,netdev=net3,id=pt3 \
  -device virtio-serial-pci \
  -chardev socket,id=hvc1,path="$VM/hvc1.sock",server=on,wait=off \
  -device virtconsole,chardev=hvc1,name=hvc1 \
  -chardev socket,id=dom0ssh,path="$VM/dom0-ssh.sock",server=on,wait=off \
  -device virtserialport,chardev=dom0ssh,name=dom0-ssh,id=dom0sshport \
  -serial file:"$VM/com1-boot.log" \
  -qmp unix:"$VM/qmp.sock",server=on,wait=off \
  -vnc unix:"$VM/vnc.sock" \
  -display none \
  -pidfile "$VM/qemu.pid" \
  -daemonize

echo "QEMU_PID=$(cat "$VM/qemu.pid")"

# Auto-unlock LUKS via QMP send-key when the passphrase prompt appears, then wait for an hvc1 root shell
VMDIR="$VM" BOOT_TIMEOUT="${BOOT_TIMEOUT:-900}" python3 - <<'PYEOF'
import os, re, socket, json, time
from pathlib import Path

vm = Path(os.environ["VMDIR"])
limit = float(os.environ["BOOT_TIMEOUT"])

def qmp_send_text(text):
    s = socket.socket(socket.AF_UNIX, socket.SOCK_STREAM)
    s.settimeout(5)
    s.connect(str(vm / "qmp.sock"))
    s.recv(4096)
    s.sendall(json.dumps({"execute": "qmp_capabilities"}).encode() + b"\n")
    s.recv(4096)
    for ch in text:
        qcode = "ret" if ch == "\n" else ch
        s.sendall(json.dumps({"execute": "send-key", "arguments": {"keys": [{"type": "qcode", "data": qcode}]}}).encode() + b"\n")
        time.sleep(0.06)
        s.recv(4096)
    s.close()

log_path = vm / "com1-boot.log"
# The LUKS prompt is drawn by plymouth on the VGA console, not on com1. com1 only shows that the
# initrd reached systemd-cryptsetup; after a successful unlock it shows the switch to the real root.
sends = 0
last_send = 0.0
seen_crypt = None
start = time.time()
while time.time() - start < limit:
    txt = log_path.read_text(errors="ignore") if log_path.exists() else ""
    switched = "Switch Root" in txt or "switching root" in txt.lower()
    if seen_crypt is None and ("systemd-cryptsetup" in txt or "passphrase" in txt.lower()):
        seen_crypt = time.time()
    if not switched and seen_crypt is not None and time.time() - seen_crypt > 15 \
            and time.time() - last_send > 40 and sends < 6:
        print("SENDING_LUKS_PASSPHRASE_VIA_QMP (try %d)" % (sends + 1), flush=True)
        qmp_send_text("qubeslab\n")
        sends += 1
        last_send = time.time()
        time.sleep(5)
        continue
    try:
        hs = socket.socket(socket.AF_UNIX, socket.SOCK_STREAM)
        hs.settimeout(3)
        hs.connect(str(vm / "hvc1.sock"))
        hs.sendall(b"\necho __QUBES_DOM0_UP__\n")
        time.sleep(1.5)
        buf = b""
        while True:
            try:
                chunk = hs.recv(4096)
                if not chunk:
                    break
                buf += chunk
            except socket.timeout:
                break
        hs.close()
        if re.search(rb"(?<!echo )__QUBES_DOM0_UP__", buf):
            print("DOM0_READY after %ds" % (time.time() - start), flush=True)
            raise SystemExit(0)
        if b"login:" in buf:
            hs2 = socket.socket(socket.AF_UNIX, socket.SOCK_STREAM)
            hs2.settimeout(3)
            hs2.connect(str(vm / "hvc1.sock"))
            hs2.sendall(b"root\n")
            time.sleep(1)
            hs2.sendall(b"qubeslab\n")
            time.sleep(1)
            hs2.close()
    except SystemExit:
        raise
    except Exception:
        pass
    time.sleep(5)

print("DOM0_BOOT_TIMEOUT (see %s)" % log_path, flush=True)
raise SystemExit(1)
PYEOF
