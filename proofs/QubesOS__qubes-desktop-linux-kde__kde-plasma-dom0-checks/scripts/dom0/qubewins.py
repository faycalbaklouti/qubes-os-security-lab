from Xlib import X, display
d = display.Display(); r = d.screen().root
A = lambda n: d.intern_atom(n)
def walk(w, depth):
    try:
        kids = w.query_tree().children
    except Exception:
        return
    for c in kids:
        try:
            vm = c.get_full_property(A('_QUBES_VMNAME'), X.AnyPropertyType)
            if vm:
                nm = c.get_full_property(A('_NET_WM_NAME'), X.AnyPropertyType)
                ic = c.get_full_property(A('_NET_WM_ICON'), X.AnyPropertyType)
                cs = c.get_full_property(A('_KDE_NET_WM_COLOR_SCHEME'), X.AnyPropertyType)
                pid = c.get_full_property(A('_NET_WM_PID'), X.AnyPropertyType)
                dfile = c.get_full_property(A('_KDE_NET_WM_DESKTOP_FILE'), X.AnyPropertyType)
                gtkapp = c.get_full_property(A('_GTK_APPLICATION_ID'), X.AnyPropertyType)
                print(hex(c.id), 'vm=%s' % vm.value.decode(), 'class=%s' % (c.get_wm_class(),), 'name=%r' % (nm.value.decode() if nm else None),
                      'icon_len=%s' % (len(ic.value) if ic else None), 'colorscheme=%r' % (cs.value.decode() if cs else None),
                      'pid=%s' % (list(pid.value) if pid else None), 'desktopfile=%r' % (dfile.value if dfile else None), 'gtkapp=%r' % (gtkapp.value if gtkapp else None))
        except Exception as ex:
            pass
        if depth:
            walk(c, depth - 1)
walk(r, 3)
