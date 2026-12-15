#!/bin/bash
K=/root/proof
L=$K/logs
exec >>"$L/f04c.log" 2>&1
echo "===== f04c $(date -u +%FT%TZ) host=$(hostname) boot_id=$(cat /proc/sys/kernel/random/boot_id)"
echo "lab adjustment: autorepeat delay of the TEST keyboard in sd-devices set to 3000 ms (EVIOCSREP), because key releases reach the qube about 0.5 s after presses through this nested lab's USB proxy (f04b: 'FAILED LOGIN 1 FROM tty1 FOR hellorrrrrrrrrrrrrroooooooooooooott'); getty@tty1 restarted for a clean prompt"
timeout 300 qvm-run -p -u root sd-devices 'python3 - <<EOF
import fcntl, glob, struct
for p in glob.glob("/sys/class/input/event*/device/name"):
    if "TEST" in open(p).read():
        dev = "/dev/input/" + p.split("/")[4]
        with open(dev, "rb") as fd:
            fcntl.ioctl(fd, 0x40084503, struct.pack("II", 3000, 1000))
            print(dev, "autorepeat delay/period now", struct.unpack("II", fcntl.ioctl(fd, 0x80084503, bytes(8))))
EOF
systemctl restart getty@tty1; sleep 3; echo "getty@tty1: $(systemctl is-active getty@tty1)"
dpkg -l qubes-core-agent-passwordless-root 2>&1 | tail -1
sudo -l -U user 2>&1 | tail -2
ls -la /tmp/test-kbd-* 2>&1'
echo "--- typing from the device in sys-usb"
timeout 600 qvm-run -p -u root sys-usb 'python3 - user' < "$K/hidtype.py"
echo "hidtype rc=$?"
sleep 15
echo "--- sd-devices after typing"
timeout 300 qvm-run -p -u root sd-devices 'ls -la /tmp/test-kbd-* 2>&1; for f in /tmp/test-kbd-*.txt; do echo "$f: $(cat "$f")"; done; who; journalctl --since "-12min" --no-pager -o short-iso | grep -iE "login|agetty|tty1" | tail -12'
echo "STAGE_DONE f04c $(date -u +%FT%TZ)"
