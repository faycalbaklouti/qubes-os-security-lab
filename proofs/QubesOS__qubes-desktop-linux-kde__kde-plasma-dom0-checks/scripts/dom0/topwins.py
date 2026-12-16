import json
from Xlib import X, display
from Xlib.error import BadWindow, BadDrawable, BadMatch
d = display.Display(); r = d.screen().root
out = []
for i, w in enumerate(r.query_tree().children):
    try:
        a = w.get_attributes(); g = w.get_geometry()
        if a.map_state != X.IsViewable:
            continue
        cls = w.get_wm_class(); nm = w.get_wm_name()
        vm = w.get_full_property(d.intern_atom('_QUBES_VMNAME'), X.AnyPropertyType)
        out.append({'stack': i, 'id': hex(w.id), 'or': a.override_redirect, 'geom': [g.x, g.y, g.width, g.height], 'class': list(cls) if cls else None, 'name': str(nm) if nm else None, 'vm': vm.value.decode() if vm else None})
    except (BadWindow, BadDrawable, BadMatch):
        pass
print(json.dumps(out[-8:], indent=0))
