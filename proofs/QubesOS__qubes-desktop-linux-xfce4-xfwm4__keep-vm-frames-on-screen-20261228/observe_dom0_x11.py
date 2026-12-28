import ctypes, sys

x11 = ctypes.CDLL("libX11.so.6")
class XWindowAttributes(ctypes.Structure):
    _fields_ = [
        ("x", ctypes.c_int), ("y", ctypes.c_int),
        ("width", ctypes.c_int), ("height", ctypes.c_int),
        ("border_width", ctypes.c_int), ("depth", ctypes.c_int),
        ("visual", ctypes.c_void_p), ("root", ctypes.c_ulong),
        ("c_class", ctypes.c_int), ("bit_gravity", ctypes.c_int),
        ("win_gravity", ctypes.c_int), ("backing_store", ctypes.c_int),
        ("backing_planes", ctypes.c_ulong), ("backing_pixel", ctypes.c_ulong),
        ("save_under", ctypes.c_int), ("colormap", ctypes.c_ulong),
        ("map_installed", ctypes.c_int), ("map_state", ctypes.c_int),
        ("all_event_masks", ctypes.c_long), ("your_event_mask", ctypes.c_long),
        ("do_not_propagate_mask", ctypes.c_long), ("override_redirect", ctypes.c_int),
        ("screen", ctypes.c_void_p),
    ]

x11.XOpenDisplay.argtypes = [ctypes.c_char_p]; x11.XOpenDisplay.restype = ctypes.c_void_p
x11.XDefaultScreen.argtypes = [ctypes.c_void_p]; x11.XDefaultScreen.restype = ctypes.c_int
x11.XRootWindow.argtypes = [ctypes.c_void_p, ctypes.c_int]; x11.XRootWindow.restype = ctypes.c_ulong
x11.XInternAtom.argtypes = [ctypes.c_void_p, ctypes.c_char_p, ctypes.c_int]; x11.XInternAtom.restype = ctypes.c_ulong
x11.XQueryTree.argtypes = [ctypes.c_void_p, ctypes.c_ulong, ctypes.POINTER(ctypes.c_ulong), ctypes.POINTER(ctypes.c_ulong), ctypes.POINTER(ctypes.POINTER(ctypes.c_ulong)), ctypes.POINTER(ctypes.c_uint)]
x11.XGetWindowAttributes.argtypes = [ctypes.c_void_p, ctypes.c_ulong, ctypes.POINTER(XWindowAttributes)]
x11.XTranslateCoordinates.argtypes = [ctypes.c_void_p, ctypes.c_ulong, ctypes.c_ulong, ctypes.c_int, ctypes.c_int, ctypes.POINTER(ctypes.c_int), ctypes.POINTER(ctypes.c_int), ctypes.POINTER(ctypes.c_ulong)]
x11.XGetWindowProperty.argtypes = [ctypes.c_void_p, ctypes.c_ulong, ctypes.c_ulong, ctypes.c_long, ctypes.c_long, ctypes.c_int, ctypes.c_ulong, ctypes.POINTER(ctypes.c_ulong), ctypes.POINTER(ctypes.c_int), ctypes.POINTER(ctypes.c_ulong), ctypes.POINTER(ctypes.c_ulong), ctypes.POINTER(ctypes.c_void_p)]
x11.XFetchName.argtypes = [ctypes.c_void_p, ctypes.c_ulong, ctypes.POINTER(ctypes.c_char_p)]
x11.XGetAtomName.argtypes = [ctypes.c_void_p, ctypes.c_ulong]; x11.XGetAtomName.restype = ctypes.c_char_p
x11.XFree.argtypes = [ctypes.c_void_p]

dpy = x11.XOpenDisplay(b":0")
scr = x11.XDefaultScreen(dpy)
root = x11.XRootWindow(dpy, scr)
a_vm = x11.XInternAtom(dpy, b"_QUBES_VMNAME", 0)
a_fe = x11.XInternAtom(dpy, b"_NET_FRAME_EXTENTS", 0)
a_st = x11.XInternAtom(dpy, b"_NET_WM_STATE", 0)

def get_prop(win, atom):
    rt = ctypes.c_ulong(); rf = ctypes.c_int(); ni = ctypes.c_ulong(); ba = ctypes.c_ulong(); dp = ctypes.c_void_p()
    if x11.XGetWindowProperty(dpy, win, atom, 0, 64, 0, 0, ctypes.byref(rt), ctypes.byref(rf), ctypes.byref(ni), ctypes.byref(ba), ctypes.byref(dp)) != 0 or not dp.value:
        return None
    try:
        if rf.value == 8:
            return ctypes.string_at(dp.value, ni.value).decode("utf-8", errors="replace")
        if rf.value == 32:
            arr = (ctypes.c_long * ni.value).from_address(dp.value)
            return list(arr)
    finally:
        x11.XFree(dp)
    return None

def walk(w, parent=0):
    nm = ctypes.c_char_p()
    x11.XFetchName(dpy, w, ctypes.byref(nm))
    title = nm.value.decode("utf-8", errors="replace") if nm.value else ""
    if nm.value: x11.XFree(nm)
    vm_chk = get_prop(w, a_vm)
    if vm_chk == "vault" and get_prop(w, a_fe) is not None:
        wa = XWindowAttributes(); x11.XGetWindowAttributes(dpy, w, ctypes.byref(wa))
        pa = XWindowAttributes(); x11.XGetWindowAttributes(dpy, parent, ctypes.byref(pa))
        cx, cy, ch = ctypes.c_int(), ctypes.c_int(), ctypes.c_ulong()
        x11.XTranslateCoordinates(dpy, w, root, 0, 0, ctypes.byref(cx), ctypes.byref(cy), ctypes.byref(ch))
        fx, fy = ctypes.c_int(), ctypes.c_int()
        x11.XTranslateCoordinates(dpy, parent, root, 0, 0, ctypes.byref(fx), ctypes.byref(fy), ctypes.byref(ch))
        vm = get_prop(w, a_vm)
        fe = get_prop(w, a_fe)
        st = get_prop(w, a_st) or []
        st_names = [x11.XGetAtomName(dpy, a).decode() for a in st]
        print(f"FOUND {title}: client=0x{w:x} root_xy=({cx.value},{cy.value}) wh={wa.width}x{wa.height} override_redirect={wa.override_redirect} | frame=0x{parent:x} frame_root_xy=({fx.value},{fy.value}) frame_wh={pa.width}x{pa.height} | _QUBES_VMNAME={vm!r} | _NET_FRAME_EXTENTS={fe} | _NET_WM_STATE={st_names}")
    r_ret, p_ret, ch_ptr, nch = ctypes.c_ulong(), ctypes.c_ulong(), ctypes.POINTER(ctypes.c_ulong)(), ctypes.c_uint()
    if x11.XQueryTree(dpy, w, ctypes.byref(r_ret), ctypes.byref(p_ret), ctypes.byref(ch_ptr), ctypes.byref(nch)):
        for i in range(nch.value):
            walk(ch_ptr[i], w)
        if ch_ptr: x11.XFree(ch_ptr)

walk(root)
