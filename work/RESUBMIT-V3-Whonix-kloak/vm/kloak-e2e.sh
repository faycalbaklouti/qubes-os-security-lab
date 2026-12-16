#!/bin/bash
## End-to-end test for Whonix/kloak#60 (revision of 16 Dec 2026).
## Usage: kloak-e2e.sh <base|head|revert>
## base and revert install the .deb built from master bf7ab356, head the one built
## from the revised PR commit. Cases 1, 2 inject a newline into the socket name or
## the runtime dir; case 3 is a real labwc session; case 4 is a real labwc session
## with both hostile candidates next to it; case 5 is a named wayland-labwc socket.
set -u
L=${1:?usage: kloak-e2e.sh <base|head|revert>}
PR_SHA="$(cat /root/l5/head.sha)"
BASE_SHA="bf7ab35694247ae2b122b64f05b6edf88013e8cd"
DEB_DIR=$L
[ "$L" = revert ] && DEB_DIR=base
echo "=== Whonix/kloak#60 live E2E ($L) ==="
echo "Date: $(date -u +%FT%TZ)"
echo "PR head SHA: $PR_SHA (base SHA: $BASE_SHA)"
DEBIAN_FRONTEND=noninteractive dpkg -i /root/l5/debs/$DEB_DIR/kloak_*_amd64.deb >/dev/null
echo "dpkg-rc=$?"
dpkg-query -W -f='${Package}\t${Version}\t${Status}\n' kloak labwc foot seatd python3-evdev apparmor
sha256sum /root/l5/debs/$DEB_DIR/kloak_*_amd64.deb /usr/libexec/kloak/find_wl_compositor
uname -r
cat /etc/debian_version
usermod -aG video,input,render,tty user
aa-enforce /etc/apparmor.d/*kloak* /etc/apparmor.d/*find_wl* >/dev/null 2>&1 || true
aa-status 2>/dev/null | grep -E "profiles are in enforce|kloak|find_wl" | head -4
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

WL_INJ="$(printf 'wayland-0\nKLOAK_WL_INJECTED=from-wayland-socket')"
RT_INJ="$(printf '/run/user/1000/rt\nKLOAK_XDG_INJECTED=from-user-xdg')"
export WL_INJ RT_INJ

cleanup_procs() {
  systemctl stop kloak 2>/dev/null || true
  pkill -9 -u user -x labwc 2>/dev/null || true
  pkill -9 -u user -x foot 2>/dev/null || true
  install -d -o user -g user -m 700 /run/user/1000
  find /run/user/1000 -mindepth 1 -maxdepth 2 -exec rm -rf {} + 2>/dev/null || true
  rm -rf /home/user/l5 /tmp/attack_ready
  install -d -o user -g user -m 755 /home/user/l5
  ## A python3 symlink named labwc: the scanner matches compositors by comm.
  cat > /home/user/l5/attack_sock.py << 'PY'
#!/usr/bin/python3
import os, socket, time
rt = os.environ["XDG_RUNTIME_DIR"]
path = os.path.join(rt, os.environ["ATTACK_SOCKNAME"])
os.makedirs(rt, exist_ok=True)
s = socket.socket(socket.AF_UNIX, socket.SOCK_STREAM)
s.bind(path)
s.listen(16)
open("/tmp/attack_ready", "a").write("ok\n")
s.settimeout(1)
end = time.time() + 90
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

show_result() {
  echo "--- /run/kloak_wl_compositor_data after $1:"
  if [ -e /run/kloak_wl_compositor_data ]; then
    cat -A /run/kloak_wl_compositor_data
  else
    echo "NOT_WRITTEN (/run/kloak_wl_compositor_data absent)"
  fi
  journalctl -u kloak --no-pager --since "$2" -o cat | grep -E "log_error|ERROR" | tail -n 3
}

## A fake compositor on tty1: one process named labwc listening on one socket.
fake_case() {
  local title=$1 rt=$2 sockname=$3
  echo ""
  echo "--- $title ---"
  cleanup_procs
  rm -f /run/kloak_wl_compositor_data
  env XDG_RUNTIME_DIR="$rt" ATTACK_SOCKNAME="$sockname" \
    /root/l5/on_tty1.py /home/user/l5/labwc /home/user/l5/attack_sock.py &
  for i in $(seq 1 50); do [ -f /tmp/attack_ready ] && break; sleep 0.2; done
  local ts; ts="$(date '+%F %T')"
  ## The scanner retries 10 times, 3 s apart, and logs only on the last try.
  systemctl restart kloak
  sleep 1
  show_result "$title" "$ts"
  cleanup_procs
}

fake_case "Case 1 (AppArmor enforcing): newline in the socket name" /run/user/1000 "$WL_INJ"

aa-complain /etc/apparmor.d/*find_wl* >/dev/null 2>&1 || true
fake_case "Case 2 (find_wl_compositor profile in complain mode): newline in XDG_RUNTIME_DIR" "$RT_INJ" wayland-0
aa-enforce /etc/apparmor.d/*find_wl* >/dev/null 2>&1 || true

fake_case "Case 5 (AppArmor enforcing): named socket wayland-labwc" /run/user/1000 wayland-labwc

## Real labwc on tty1 with a uinput keyboard and foot. With HOSTILE=1 the same
## tty1 session first starts both hostile listeners, named labwc, next to it.
real_case() {
  local title=$1 hostile=$2
  echo ""
  echo "--- $title ---"
  cleanup_procs
  rm -f /run/kloak_wl_compositor_data /tmp/labwc.log /tmp/foot_typed.txt
  modprobe uinput 2>/dev/null || true
  HOSTILE="$hostile" python3 - << 'PY'
import evdev, os, subprocess, time
from evdev import UInput, ecodes as e

keys = list(range(e.KEY_ESC, e.KEY_SPACE + 1)) + [e.KEY_ENTER]
kb = UInput({e.EV_KEY: keys}, name="AT Translated Set 2 keyboard")
subprocess.run(["udevadm", "settle"], check=False)
time.sleep(1)
env = os.environ.copy()
env.update({"XDG_RUNTIME_DIR": "/run/user/1000", "LIBSEAT_BACKEND": "seatd",
            "WLR_RENDERER": "pixman", "WLR_NO_HARDWARE_CURSORS": "1",
            "HOME": "/home/user", "USER": "user"})
foot = 'foot -e sh -c "head -n 1 > /tmp/foot_typed.txt; sleep 15"'
labwc = 'exec /usr/bin/labwc -s "$FOOT"'
if os.environ["HOSTILE"] == "1":
    fake = "/home/user/l5/labwc /home/user/l5/attack_sock.py"
    labwc = (f'ATTACK_SOCKNAME="$WL_INJ" {fake} & '
             f'XDG_RUNTIME_DIR="$RT_INJ" ATTACK_SOCKNAME=wayland-0 {fake} & ' + labwc)
env["FOOT"] = foot
lf = open("/tmp/labwc.log", "w")
lp = subprocess.Popen(["/root/l5/on_tty1.py", "sh", "-c", labwc],
                      env=env, stdout=lf, stderr=lf, cwd="/home/user")
for _ in range(50):
    if "wayland-0" in os.listdir("/run/user/1000"):
        break
    time.sleep(0.3)
time.sleep(3)
print("/run/user/1000 entries:", sorted(os.listdir("/run/user/1000")))
print("processes named labwc on tty1:",
      subprocess.run(["ps", "-o", "pid=,tty=,comm=", "-C", "labwc"], capture_output=True, text=True).stdout.split("\n")[:-1])
subprocess.run(["systemctl", "restart", "kloak"], check=False)
time.sleep(5)
print("kloak.service:", subprocess.run(["systemctl", "is-active", "kloak"], capture_output=True, text=True).stdout.strip())
print("/run/kloak_wl_compositor_data:")
try:
    print(open("/run/kloak_wl_compositor_data").read().rstrip("\n"))
except FileNotFoundError:
    print("MISSING")
for p in subprocess.run(["pgrep", "-a", "^kloak"], capture_output=True, text=True).stdout.splitlines():
    print("running process:", p)
dev = evdev.InputDevice(kb.device.path)
try:
    dev.grab()
    print("GRAB_CHECK: grab succeeded, kloak did not grab the keyboard")
    dev.ungrab()
except OSError as ex:
    print(f"GRAB_CHECK: EBUSY ({ex}), kloak holds the keyboard")
for k in (e.KEY_H, e.KEY_E, e.KEY_L, e.KEY_L, e.KEY_O, e.KEY_ENTER):
    kb.write(e.EV_KEY, k, 1); kb.syn(); time.sleep(0.05)
    kb.write(e.EV_KEY, k, 0); kb.syn(); time.sleep(0.05)
time.sleep(3)
try:
    print("typed text seen by foot:", repr(open("/tmp/foot_typed.txt").read()))
except FileNotFoundError:
    print("typed text seen by foot: MISSING")
lp.terminate()
kb.close()
PY
  cleanup_procs
}

real_case "Case 3 (AppArmor enforcing): real labwc on tty1" 0
real_case "Case 4 (AppArmor enforcing): real labwc on tty1 plus both hostile candidates" 1

systemctl start getty@tty1.service 2>/dev/null || true
echo "=== Whonix/kloak#60 live E2E ($L) DONE ==="
