#!/bin/bash
set -euo pipefail
LAB=/srv/qubes-lab
VM="$LAB/vm"
DISK="$VM/qubes-4.3.2.qcow2"

# Stop any existing Qubes VM
if [ -f "$VM/qubes.pid" ] && kill -0 "$(cat "$VM/qubes.pid")" 2>/dev/null; then
  echo "Qubes VM already running (pid $(cat "$VM/qubes.pid"))"
  exit 0
fi
rm -f "$VM/qmp.sock" "$VM/hvc1.sock" "$VM/com1-boot.log" "$VM/qubes.pid"

echo "BOOTING_QUBES_4.3.2"
qemu-system-x86_64   -name qubes-4.3.2-live   -machine q35,kernel-irqchip=split,accel=kvm   -cpu host,+vmx,+invtsc   -smp 16   -m 32768   -device virtio-scsi-pci,id=scsi0   -drive file="$DISK",format=qcow2,if=none,id=hd0,cache=writeback   -device scsi-hd,bus=scsi0.0,drive=hd0,bootindex=1   -netdev user,id=net0   -device e1000e,netdev=net0   -device virtio-serial-pci   -chardev socket,id=hvc1,path="$VM/hvc1.sock",server=on,wait=off   -device virtconsole,chardev=hvc1,name=hvc1   -serial file:"$VM/com1-boot.log"   -qmp unix:"$VM/qmp.sock",server=on,wait=off   -vnc 127.0.0.1:1   -display none   -pidfile "$VM/qubes.pid"   -daemonize

echo "QEMU_PID=$(cat "$VM/qubes.pid")"

# Auto-unlock LUKS when dracut/systemd prompts on console, then verify hvc1 root shell responds
python3 - <<'PYEOF'
import socket, json, time, subprocess
from pathlib import Path

def qmp_send_text(text):
    s = socket.socket(socket.AF_UNIX, socket.SOCK_STREAM)
    s.settimeout(5)
    s.connect("/srv/qubes-lab/vm/qmp.sock")
    s.recv(4096)
    s.sendall(json.dumps({"execute": "qmp_capabilities"}).encode() + b"\n")
    s.recv(4096)
    for ch in text:
        qcode = "ret" if ch == "\n" else ch
        s.sendall(json.dumps({"execute": "send-key", "arguments": {"keys": [{"type": "qcode", "data": qcode}]}}).encode() + b"\n")
        time.sleep(0.06)
        s.recv(4096)
    s.close()

log_path = Path("/srv/qubes-lab/vm/com1-boot.log")
unlocked = False
start = time.time()
while time.time() - start < 240:
    txt = log_path.read_text(errors="ignore") if log_path.exists() else ""
    if not unlocked and ("passphrase" in txt.lower() or "cryptsetup" in txt.lower() or "enter passphrase" in txt.lower() or (time.time() - start > 35 and "Xen" in txt)):
        print("SENDING_LUKS_PASSPHRASE_VIA_QMP", flush=True)
        qmp_send_text("qubeslab\n")
        unlocked = True
        time.sleep(8)
        continue
    # Probe hvc1.sock for root shell readiness
    try:
        hs = socket.socket(socket.AF_UNIX, socket.SOCK_STREAM)
        hs.settimeout(3)
        hs.connect("/srv/qubes-lab/vm/hvc1.sock")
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
        if b"__QUBES_DOM0_UP__" in buf:
            print("DOM0_READY", flush=True)
            raise SystemExit(0)
        # If login prompt appears (in case autologin didn't trigger), log in as root
        if b"login:" in buf:
            hs2 = socket.socket(socket.AF_UNIX, socket.SOCK_STREAM)
            hs2.settimeout(3)
            hs2.connect("/srv/qubes-lab/vm/hvc1.sock")
            hs2.sendall(b"root\n")
            time.sleep(1)
            hs2.sendall(b"qubeslab\n")
            time.sleep(1)
            hs2.close()
    except SystemExit:
        raise
    except Exception:
        pass
    # Retry LUKS once at 75s if still not booted
    if unlocked and 75 < time.time() - start < 82:
        qmp_send_text("qubeslab\n")
    time.sleep(5)

print("DOM0_BOOT_TIMEOUT", flush=True)
raise SystemExit(1)
PYEOF
