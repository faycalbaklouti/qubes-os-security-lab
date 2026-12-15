#!/bin/bash
set -u
L=${1:?usage: kloak-e2e.sh <base|head>}
PR_SHA="2c0d2db6b334e113492f7ebdc0fc529ad5d04fa4"
BASE_SHA="bf7ab35694247ae2b122b64f05b6edf88013e8cd"
echo "=== Whonix/kloak#60 live E2E ($L) ==="
echo "Date: $(date -u +%FT%TZ)"
echo "PR head SHA: $PR_SHA (base SHA: $BASE_SHA)"
DEBIAN_FRONTEND=noninteractive dpkg -i /root/l5/debs/$L/kloak_0.9.2-1_amd64.deb
echo "dpkg-rc=$?"
dpkg-query -W -f='${Package}\t${Version}\t${Status}\n' kloak labwc foot python3-evdev apparmor
sha256sum /root/l5/debs/$L/kloak_0.9.2-1_amd64.deb /usr/libexec/kloak/find_wl_compositor /usr/bin/kloak /usr/bin/kloakwl
uname -a
cat /etc/debian_version
usermod -aG video,input,render,tty user
id user
aa-enforce /etc/apparmor.d/*kloak* /etc/apparmor.d/*find_wl* >/dev/null 2>&1 || true
aa-status 2>/dev/null | grep -E "profiles are|kloak|find_wl" || true
systemctl stop getty@tty1.service 2>/dev/null || true
chvt 1 2>/dev/null || true
echo "fgconsole=$(fgconsole 2>&1)"

cat > /root/l5/on_tty1.py << 'PY'
#!/usr/bin/python3
import fcntl, os, pwd, sys, termios
pw = pwd.getpwnam("user")
os.setsid()
fd = os.open("/dev/tty1", os.O_RDWR)
fcntl.ioctl(fd, termios.TIOCSCTTY, 1)
os.dup2(fd, 0); os.dup2(fd, 1); os.dup2(fd, 2)
if fd > 2:
    os.close(fd)
os.initgroups("user", pw.pw_gid)
os.setgid(pw.pw_gid)
os.setuid(pw.pw_uid)
os.execvp(sys.argv[1], sys.argv[1:])
PY
chmod 755 /root/l5/on_tty1.py

cleanup_procs() {
  systemctl stop kloak 2>/dev/null || true
  pkill -9 -u user -f "attack" 2>/dev/null || true
  pkill -9 -u user -x "labwc" 2>/dev/null || true
  pkill -9 -u user -x "foot" 2>/dev/null || true
  install -d -o user -g user -m 700 /run/user/1000
  find /run/user/1000 -mindepth 1 -maxdepth 2 -exec rm -rf {} + 2>/dev/null || true
  rm -rf /home/user/l5
}

prep_attack() {
  cleanup_procs
  install -d -o user -g user -m 755 /home/user/l5
  cat > /home/user/l5/attack_sock.py << 'PY'
#!/usr/bin/python3
import os, socket, time
rt = os.environ["XDG_RUNTIME_DIR"]
sockname = os.environ["ATTACK_SOCKNAME"]
os.makedirs(rt, exist_ok=True)
path = os.path.join(rt, sockname)
try:
    os.unlink(path)
except FileNotFoundError:
    pass
s = socket.socket(socket.AF_UNIX, socket.SOCK_STREAM)
s.bind(path)
s.listen(16)
open("/tmp/attack_ready", "w").write("ok")
end = time.time() + 60
s.settimeout(1)
while time.time() < end:
    try:
        c, _ = s.accept()
        c.close()
    except socket.timeout:
        pass
PY
  chown user:user /home/user/l5/attack_sock.py
  chmod 755 /home/user/l5/attack_sock.py
  ln -sfn /usr/bin/python3 /home/user/l5/labwc
}

echo ""
echo "--- Case 1 (AppArmor ENFORCING): hostile WAYLAND_DISPLAY socket name in /run/user/1000 ---"
prep_attack
rm -f /run/kloak_wl_compositor_data /tmp/attack_ready
WL_INJ="$(printf 'wayland-0\nKLOAK_WL_INJECTED=from-wayland-socket')"
env XDG_RUNTIME_DIR=/run/user/1000 ATTACK_SOCKNAME="$WL_INJ" /root/l5/on_tty1.py /home/user/l5/labwc /home/user/l5/attack_sock.py &
for i in $(seq 1 20); do [ -f /tmp/attack_ready ] && break; sleep 0.2; done
ps -eo pid,user,tty,comm,args | grep -E "[l]abwc|attack_sock"
TS1="$(date '+%F %T')"
systemctl restart kloak
echo "--- /run/kloak_wl_compositor_data after Case 1:"
if [ -e /run/kloak_wl_compositor_data ]; then
  ls -la /run/kloak_wl_compositor_data
  cat -A /run/kloak_wl_compositor_data
else
  echo "NOT_WRITTEN (/run/kloak_wl_compositor_data absent)"
fi
journalctl -u kloak --no-pager --since "$TS1" -o cat | head -n 10
cleanup_procs

echo ""
echo "--- Case 2 (non-AppArmor / complain mode): newline-injected XDG_RUNTIME_DIR under /run/user/1000 ---"
prep_attack
aa-complain /etc/apparmor.d/*find_wl* >/dev/null 2>&1 || true
rm -f /run/kloak_wl_compositor_data /tmp/attack_ready
RT_INJ="$(printf '/run/user/1000/rt\nKLOAK_XDG_INJECTED=from-user-xdg')"
env XDG_RUNTIME_DIR="$RT_INJ" ATTACK_SOCKNAME="wayland-0" /root/l5/on_tty1.py /home/user/l5/labwc /home/user/l5/attack_sock.py &
for i in $(seq 1 20); do [ -f /tmp/attack_ready ] && break; sleep 0.2; done
ps -eo pid,user,tty,comm,args | grep -E "[l]abwc|attack_sock"
TS2="$(date '+%F %T')"
systemctl restart kloak
echo "--- /run/kloak_wl_compositor_data after Case 2:"
if [ -e /run/kloak_wl_compositor_data ]; then
  ls -la /run/kloak_wl_compositor_data
  cat -A /run/kloak_wl_compositor_data
else
  echo "NOT_WRITTEN (/run/kloak_wl_compositor_data absent)"
fi
journalctl -u kloak --no-pager --since "$TS2" -o cat | head -n 10
aa-enforce /etc/apparmor.d/*find_wl* >/dev/null 2>&1 || true
cleanup_procs

echo ""
echo "--- Case 3 (Regression, AppArmor ENFORCING): real labwc Wayland compositor on tty1 (seatd DRM+libinput) + foot + kloak keystroke anonymization ---"
rm -f /run/kloak_wl_compositor_data /tmp/labwc.log /tmp/foot_typed.txt
modprobe uinput 2>/dev/null || true
python3 - << 'PY'
import evdev, os, subprocess, time
from evdev import UInput, ecodes as e

keys = list(range(e.KEY_ESC, e.KEY_SPACE + 1)) + [e.KEY_ENTER, e.KEY_LEFTSHIFT, e.KEY_LEFTCTRL]
phys_kb = UInput({e.EV_KEY: keys}, name="AT Translated Set 2 keyboard")
subprocess.run(["udevadm", "settle"], check=False)
time.sleep(1)
print("Created virtual physical keyboard:", phys_kb.device.path, phys_kb.name)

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
lp = subprocess.Popen(["/root/l5/on_tty1.py", "/usr/bin/labwc", "-s", "foot -e sh -c \"head -n 1 > /tmp/foot_typed.txt; sleep 10\""], env=env, stdout=lf, stderr=lf)
for _ in range(30):
    if any(x.startswith("wayland-") and not x.endswith(".lock") for x in os.listdir("/run/user/1000")):
        break
    time.sleep(0.3)
time.sleep(2)
print("/run/user/1000 entries:", sorted(os.listdir("/run/user/1000")))
if not any(x.startswith("wayland-") for x in os.listdir("/run/user/1000")):
    print("labwc log:\n" + open("/tmp/labwc.log").read())

ts3 = time.strftime("%F %T")
subprocess.run(["systemctl", "restart", "kloak"], check=False)
time.sleep(4)

print("kloak.service active:", subprocess.run(["systemctl", "is-active", "kloak"], capture_output=True, text=True).stdout.strip())
if os.path.exists("/run/kloak_wl_compositor_data"):
    print("/run/kloak_wl_compositor_data contents:")
    print(open("/run/kloak_wl_compositor_data").read().strip())
else:
    print("/run/kloak_wl_compositor_data MISSING")

for p in subprocess.run(["pgrep", "-a", "kloak"], capture_output=True, text=True).stdout.splitlines():
    if "kloak-e2e" not in p:
        print("running process:", p)

dev = evdev.InputDevice(phys_kb.device.path)
try:
    dev.grab()
    print("GRAB_CHECK: grab succeeded -> kloak did NOT grab keyboard")
    dev.ungrab()
except OSError as ex:
    print(f"GRAB_CHECK: EBUSY ({ex}) -> kloak holds exclusive grab on keyboard")

# Type "hello\n" into phys_kb; kloak buffers and delivers via Wayland virtual-keyboard to labwc -> foot -> /tmp/foot_typed.txt!
for k in (e.KEY_H, e.KEY_E, e.KEY_L, e.KEY_L, e.KEY_O, e.KEY_ENTER):
    phys_kb.write(e.EV_KEY, k, 1); phys_kb.syn()
    time.sleep(0.05)
    phys_kb.write(e.EV_KEY, k, 0); phys_kb.syn()
    time.sleep(0.05)
time.sleep(2.0)
print("Text received in foot Wayland terminal via kloak:", repr(open("/tmp/foot_typed.txt").read()) if os.path.exists("/tmp/foot_typed.txt") else "MISSING")
print("kloak.service still active:", subprocess.run(["systemctl", "is-active", "kloak"], capture_output=True, text=True).stdout.strip())

j = subprocess.run(["journalctl", "-u", "kloak", "--no-pager", "--since", ts3, "-o", "cat"], capture_output=True, text=True).stdout
print("kloak journal:\n" + "\n".join(j.splitlines()[-12:]))

open("/tmp/ready_for_screendump", "w").write("1")
time.sleep(3)
lp.terminate()
phys_kb.close()
PY
cleanup_procs
systemctl start getty@tty1.service 2>/dev/null || true
echo "=== Whonix/kloak#60 live E2E ($L) DONE ==="
