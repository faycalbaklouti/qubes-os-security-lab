set -u
rm -f /tmp/foot_typed.txt /tmp/labwc.log /tmp/foot.log
systemctl is-active seatd; install -d -o user -g user -m 700 /run/user/1000
python3 - <<'PY'
import evdev, os, subprocess, time
from evdev import UInput, ecodes as e
keys = list(range(e.KEY_ESC, e.KEY_SPACE + 1)) + [e.KEY_ENTER]
kb = UInput({e.EV_KEY: keys}, name="AT Translated Set 2 keyboard")
subprocess.run(["udevadm","settle"]); time.sleep(1)
env = os.environ.copy(); env.update({"XDG_RUNTIME_DIR":"/run/user/1000","LIBSEAT_BACKEND":"seatd","WLR_RENDERER":"pixman","WLR_NO_HARDWARE_CURSORS":"1","HOME":"/home/user","USER":"user"})
lp = subprocess.Popen(["/root/l5/on_tty1.py","/usr/bin/labwc"], env=env, stdout=open("/tmp/labwc.log","w"), stderr=subprocess.STDOUT)
time.sleep(4)
fp = subprocess.Popen(["runuser","-u","user","--","env","XDG_RUNTIME_DIR=/run/user/1000","WAYLAND_DISPLAY=wayland-0","foot","-e","sh","-c","head -n 1 > /tmp/foot_typed.txt; sleep 30"], stdout=open("/tmp/foot.log","w"), stderr=subprocess.STDOUT)
time.sleep(3)
print(subprocess.run(["ps","-o","pid,tty,comm","-u","user"],capture_output=True,text=True).stdout)
for k in (e.KEY_A, e.KEY_B, e.KEY_ENTER):
    kb.write(e.EV_KEY,k,1); kb.syn(); time.sleep(0.05); kb.write(e.EV_KEY,k,0); kb.syn(); time.sleep(0.05)
time.sleep(2)
print("typed:", repr(open("/tmp/foot_typed.txt").read()) if os.path.exists("/tmp/foot_typed.txt") else "MISSING")
fp.kill(); lp.terminate(); kb.close()
PY
echo == foot.log; tail -5 /tmp/foot.log; echo == labwc.log; tail -8 /tmp/labwc.log
pkill -9 -u user -x labwc; pkill -9 -u user -x foot; true
