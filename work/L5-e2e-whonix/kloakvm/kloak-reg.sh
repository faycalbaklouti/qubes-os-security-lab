#!/bin/bash
set -u
L=${1:?}
DEBIAN_FRONTEND=noninteractive dpkg -i /root/l5/debs/$L/kloak_0.9.2-1_amd64.deb >/dev/null
systemctl stop kloak getty@tty1.service 2>/dev/null || true
pkill -9 -u user -x labwc 2>/dev/null || true
pkill -9 -u user -x foot 2>/dev/null || true
find /run/user/1000 -maxdepth 1 -name "wayland-*" -delete 2>/dev/null || true
rm -f /run/kloak_wl_compositor_data /tmp/foot_typed.txt /tmp/labwc.log
chvt 1 2>/dev/null || true

cat > /tmp/foot_capture.sh << 'SH'
#!/bin/sh
echo "Wayland session: WAYLAND_DISPLAY=$WAYLAND_DISPLAY"
echo "Waiting for buffered keystrokes through kloak..."
IFS= read -r line
echo "Received via kloak: $line" | tee /tmp/foot_typed.txt
sleep 15
SH
chmod 755 /tmp/foot_capture.sh

modprobe uinput 2>/dev/null || true
python3 - << 'PY'
import evdev, json, os, socket, subprocess, time
from evdev import UInput, ecodes as e

keys = list(range(e.KEY_ESC, e.KEY_SPACE + 1)) + [e.KEY_ENTER, e.KEY_LEFTSHIFT, e.KEY_LEFTCTRL]
phys_kb = UInput({e.EV_KEY: keys}, name="AT Translated Set 2 keyboard")
subprocess.run(["udevadm", "settle"], check=False)
time.sleep(1)

env = os.environ.copy()
env.update({
    "XDG_RUNTIME_DIR": "/run/user/1000",
    "LIBSEAT_BACKEND": "seatd",
    "WLR_RENDERER": "pixman",
    "WLR_NO_HARDWARE_CURSORS": "1",
    "HOME": "/home/user",
    "USER": "user",
})
lf = open("/tmp/labwc.log", "w")
lp = subprocess.Popen(["/root/l5/on_tty1.py", "/usr/bin/labwc", "-s", "foot /tmp/foot_capture.sh"], env=env, stdout=lf, stderr=lf)
for _ in range(30):
    if any(x.startswith("wayland-") and not x.endswith(".lock") for x in os.listdir("/run/user/1000")):
        break
    time.sleep(0.3)
time.sleep(2.5)

ts3 = time.strftime("%F %T")
subprocess.run(["systemctl", "restart", "kloak"], check=False)
time.sleep(4)

print("kloak.service active:", subprocess.run(["systemctl", "is-active", "kloak"], capture_output=True, text=True).stdout.strip())
print("/run/kloak_wl_compositor_data:\n" + open("/run/kloak_wl_compositor_data").read().strip())
dev = evdev.InputDevice(phys_kb.device.path)
try:
    dev.grab(); print("GRAB_CHECK: NOT grabbed"); dev.ungrab()
except OSError as ex:
    print(f"GRAB_CHECK: EBUSY ({ex}) -> kloak holds exclusive grab")

t0 = time.monotonic()
for k in (e.KEY_K, e.KEY_L, e.KEY_O, e.KEY_A, e.KEY_K, e.KEY_O, e.KEY_K, e.KEY_ENTER):
    phys_kb.write(e.EV_KEY, k, 1); phys_kb.syn()
    time.sleep(0.04)
    phys_kb.write(e.EV_KEY, k, 0); phys_kb.syn()
    time.sleep(0.04)
for _ in range(30):
    if os.path.exists("/tmp/foot_typed.txt") and os.path.getsize("/tmp/foot_typed.txt") > 0:
        break
    time.sleep(0.1)
elapsed_ms = round((time.monotonic() - t0) * 1000, 1)
print(f"foot_typed.txt ({elapsed_ms} ms):", open("/tmp/foot_typed.txt").read().strip() if os.path.exists("/tmp/foot_typed.txt") else "MISSING")
time.sleep(2)
lp.terminate()
phys_kb.close()
PY
systemctl stop kloak 2>/dev/null || true
