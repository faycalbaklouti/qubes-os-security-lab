#!/usr/bin/python3
"""raise.py VM NEW_MAXMEM: raise maxmem of a running qube (memory hotplug) and time how long
qmemman takes to give it a target above its old maximum. Polls xenstore every 20 ms."""
import subprocess
import sys
import time

import xen.lowlevel.xs

vm, new = sys.argv[1], int(sys.argv[2])
xid = subprocess.check_output(["qvm-prefs", vm, "xid"], text=True).strip()
old = int(subprocess.check_output(["qvm-prefs", vm, "maxmem"], text=True).strip())
xs = xen.lowlevel.xs.xs()


def rd(key):
    return int(xs.read("", "/local/domain/%s/memory/%s" % (xid, key)))


print("%s xid=%s maxmem %d -> %d; before: target=%d MiB hotplug-max=%d MiB"
      % (vm, xid, old, new, rd("target") // 1024, rd("hotplug-max") // 1024))
t0 = time.monotonic()
subprocess.check_call(["qvm-prefs", vm, "maxmem", str(new)])
t_cmd = time.monotonic() - t0
t_hp = t_tg = None
while time.monotonic() - t0 < 20:
    now = time.monotonic() - t0
    if t_hp is None and rd("hotplug-max") > old * 1024:
        t_hp = now
    if rd("target") > old * 1024:
        t_tg = now
        break
    time.sleep(0.02)
print("qvm-prefs returned after %.2f s; hotplug-max raised at %s; target above old maxmem at %s; target now %d MiB"
      % (t_cmd, "never" if t_hp is None else "%.2f s" % t_hp,
         "never (20 s)" if t_tg is None else "%.2f s" % t_tg, rd("target") // 1024))
