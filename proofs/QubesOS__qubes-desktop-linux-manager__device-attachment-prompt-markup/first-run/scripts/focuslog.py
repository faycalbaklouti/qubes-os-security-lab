import sys
import time

from Xlib import X, display

d = display.Display()
root = d.screen().root
ACTIVE = d.intern_atom("_NET_ACTIVE_WINDOW")
PID = d.intern_atom("_NET_WM_PID")
NAME = d.intern_atom("_NET_WM_NAME")
UTF8 = d.intern_atom("UTF8_STRING")

out = open(sys.argv[1], "a", buffering=1)
end = time.time() + float(sys.argv[2])
last = None
while time.time() < end:
    try:
        prop = root.get_full_property(ACTIVE, X.AnyPropertyType)
        wid = prop.value[0] if prop else 0
        if wid != last:
            last = wid
            name, pid = "", ""
            if wid:
                try:
                    win = d.create_resource_object("window", wid)
                    n = win.get_full_property(NAME, UTF8)
                    name = n.value.decode(errors="replace") if n else (win.get_wm_name() or "")
                    p = win.get_full_property(PID, X.AnyPropertyType)
                    pid = p.value[0] if p else ""
                except Exception as exc:
                    name = "?" + type(exc).__name__
            out.write(f"{time.time():.3f} active=0x{wid:x} pid={pid} name={name}\n")
    except Exception as exc:
        out.write(f"{time.time():.3f} err {exc}\n")
    time.sleep(0.005)
