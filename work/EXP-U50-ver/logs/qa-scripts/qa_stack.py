import json
import sys
import time
import gi
gi.require_version("Gdk", "3.0")
gi.require_version("Gtk", "3.0")
from gi.repository import Gdk, GLib, Gtk
from Xlib import X, display
from Xlib.error import BadDrawable, BadMatch, BadWindow


def inspect_window(xdisp, win):
    try:
        candidates = [win] + list(win.query_tree().children)
    except (BadWindow, BadDrawable):
        return {}
    vm_atom = xdisp.intern_atom("_QUBES_VMNAME")
    for candidate in candidates:
        try:
            wm_name = candidate.get_wm_name()
            wm_class = candidate.get_wm_class()
            vm_prop = candidate.get_full_property(vm_atom, X.AnyPropertyType)
        except (BadWindow, BadDrawable, BadMatch):
            continue
        if wm_name or wm_class or vm_prop:
            if isinstance(wm_name, bytes):
                wm_name = wm_name.decode(errors="replace")
            vm_name = "dom0"
            if vm_prop and vm_prop.value:
                vm_name = vm_prop.value.decode(errors="replace") if isinstance(vm_prop.value, bytes) else str(vm_prop.value)
            return {
                "name": str(wm_name or ""),
                "class": list(wm_class) if wm_class else [],
                "vm": vm_name,
                "client": candidate.id,
            }
    return {}


def sample_stacking(target_vm, out_path):
    xdisp = display.Display()
    root = xdisp.screen().root
    active_atom = xdisp.intern_atom("_NET_ACTIVE_WINDOW")
    active_prop = root.get_full_property(active_atom, X.AnyPropertyType)
    active_id = int(active_prop.value[0]) if active_prop and len(active_prop.value) else 0
    active_info = inspect_window(xdisp, xdisp.create_resource_object("window", active_id)) if active_id else {}

    entries = []
    dom0_idx = None
    vm_idx = None
    for idx, child in enumerate(root.query_tree().children):
        try:
            attrs = child.get_attributes()
            if attrs.map_state != X.IsViewable:
                continue
            geom = child.get_geometry()
        except (BadWindow, BadDrawable):
            continue
        info = inspect_window(xdisp, child)
        rec = {
            "stack_index": len(entries),
            "id": child.id,
            "override_redirect": int(attrs.override_redirect),
            "geom": f"{geom.width}x{geom.height}+{geom.x}+{geom.y}",
            **info,
        }
        if info.get("name") == "dom0-keep-above-qa" and info.get("vm") == "dom0":
            dom0_idx = rec["stack_index"]
        if info.get("vm") == target_vm:
            vm_idx = rec["stack_index"]
        entries.append(rec)

    result = {
        "timestamp": round(time.time(), 4),
        "active_window": {"id": active_id, **active_info},
        "dom0_keep_above_index": dom0_idx,
        "vm_popup_index": vm_idx,
        "vm_popup_entry": entries[vm_idx] if vm_idx is not None else None,
        "dom0_keep_above_entry": entries[dom0_idx] if dom0_idx is not None else None,
        "vm_stacked_above_dom0_keep_above": (
            vm_idx > dom0_idx if (vm_idx is not None and dom0_idx is not None) else None
        ),
        "dom0_keep_above_retained_focus": active_info.get("name") == "dom0-keep-above-qa",
        "viewable_stack": entries,
    }
    xdisp.close()
    with open(out_path, "w") as fp:
        json.dump(result, fp, indent=2)
    print(json.dumps({
        "dom0_keep_above_index": result["dom0_keep_above_index"],
        "vm_popup_index": result["vm_popup_index"],
        "vm_override_redirect": (result["vm_popup_entry"] or {}).get("override_redirect"),
        "vm_stacked_above_dom0_keep_above": result["vm_stacked_above_dom0_keep_above"],
        "dom0_keep_above_retained_focus": result["dom0_keep_above_retained_focus"],
    }), flush=True)


def run_dom0_keep_above(target_vm, out_path, sample_at_ms, total_ms):
    win = Gtk.Window(title="dom0-keep-above-qa")
    win.set_default_size(320, 180)
    win.set_position(Gtk.WindowPosition.CENTER)
    win.set_keep_above(True)
    win.add(Gtk.Label(label="dom0 _NET_WM_STATE_ABOVE QA sample"))
    win.show_all()
    Gdk.flush()

    def take_sample():
        sample_stacking(target_vm, out_path)
        return False

    GLib.timeout_add(sample_at_ms, take_sample)
    GLib.timeout_add(total_ms, Gtk.main_quit)
    Gtk.main()


if __name__ == "__main__":
    run_dom0_keep_above(sys.argv[1], sys.argv[2], int(sys.argv[3]), int(sys.argv[4]))
