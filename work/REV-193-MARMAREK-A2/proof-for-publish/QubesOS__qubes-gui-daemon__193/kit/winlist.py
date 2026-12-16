import os

os.environ.setdefault("DISPLAY", ":0")
os.environ.setdefault("XAUTHORITY", "/run/lightdm/user/xauthority")
from Xlib import X, display

d = display.Display()
root = d.screen().root
A_VM = d.intern_atom("_QUBES_VMNAME")
A_NAME = d.intern_atom("_NET_WM_NAME")


def prop(w, atom):
    try:
        p = w.get_full_property(atom, X.AnyPropertyType)
    except Exception:
        return None
    if p is None or not p.value:
        return None
    v = p.value
    return v.decode(errors="replace") if isinstance(v, bytes) else str(v)


def describe(w):
    vm = prop(w, A_VM)
    name = prop(w, A_NAME)
    try:
        cls = w.get_wm_class()
    except Exception:
        cls = None
    return vm, name, cls


for c in root.query_tree().children:
    try:
        at = c.get_attributes()
        g = c.get_geometry()
    except Exception:
        continue
    if at.map_state != X.IsViewable or g.width < 50 or g.height < 50:
        continue
    vm, name, cls = describe(c)
    if not (vm or name or cls):
        for k in c.query_tree().children:
            vm, name, cls = describe(k)
            if vm or name or cls:
                break
    print("0x%08x %4dx%-4d +%d+%d ovr=%d vm=%s class=%s name=%s" % (c.id, g.width, g.height, g.x, g.y, at.override_redirect, vm, cls[1] if cls else None, name))
