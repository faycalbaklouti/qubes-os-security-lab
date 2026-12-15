#!/usr/bin/python3
"""Live driver for Qubes Global Config -> Device Assignments (lane EXP-U14-ver).

Runs the installed qubes_config code inside the user's XFCE session against the
real qubesd. The widgets are driven from inside the process (same handlers the
buttons call); there is no pointer input. Modal error/question dialogs are
recorded in the log and answered so the run cannot block.

usage: t01.py <scenario> <tag>
"""
import hashlib
import os
import re
import sys
import time
import traceback

import gi

gi.require_version("Gtk", "3.0")
from gi.repository import Gtk  # noqa: E402

import qubesadmin  # noqa: E402
from qubes_config.global_config import global_config as gc  # noqa: E402
from qubes_config.global_config import device_widgets  # noqa: E402
from qubes_config.global_config import device_attachments  # noqa: E402
from qubes_config.global_config.policy_manager import PolicyManager  # noqa: E402

SCENARIO, TAG = sys.argv[1], sys.argv[2]
SHOTDIR = "/home/user/exp-u14-ver-shots"
os.makedirs(SHOTDIR, exist_ok=True)


def say(*a):
    print(*a, flush=True)


def pump(sec=0.5):
    end = time.time() + sec
    while time.time() < end:
        while Gtk.events_pending():
            Gtk.main_iteration()
        time.sleep(0.02)


def _show_error(_parent, title, text):
    say(f"  [error dialog shown] {title}: {text}")


def _ask_question(_parent, title, text):
    say(f"  [question dialog, answered Yes] {title}: {text!r}")
    return Gtk.ResponseType.YES


gc.show_error = _show_error
device_attachments.show_error = _show_error
device_widgets.ask_question = _ask_question


def shot(name):
    """Ask the host for a full-screen QMP screendump of the lab display."""
    pump(1.5)
    full = f"{TAG}-{SCENARIO}-{name}"
    req = os.path.join(SHOTDIR, "REQ")
    with open(req + ".tmp", "w", encoding="ascii") as fh:
        fh.write(full)
    os.rename(req + ".tmp", req)
    end = time.time() + 60
    while os.path.exists(req) and time.time() < end:
        pump(0.2)
    if os.path.exists(req):
        os.unlink(req)
        say(f"  [screenshot {full}.png NOT taken: capture service did not answer]")
    else:
        say(f"  [full-screen screenshot] {full}.png")


def plain(text):
    return re.sub(r"\s+", " ", re.sub(r"<[^>]+>", "", text)).strip()


def start():
    qapp = qubesadmin.Qubes()
    qapp.cache_enabled = True
    app = gc.GlobalConfig(qapp, PolicyManager())
    app.register()
    app.open_at = "attachments"
    app.do_activate()
    pump(2)
    return qapp, app, app.handlers["attachments"]


def dump_rows(h, title):
    say(f"  {title}")
    for label, sub in (
        ("auto/ask list", h.auto_attach_handler),
        ("required list", h.required_devices_handler),
    ):
        rows = sub.rule_list.get_children()
        say(f"    {label}: {len(rows)} row(s)")
        for r in rows:
            aw = r.assignment_wrapper
            under = [
                f"{a.frontend_domain}<-{a.backend_domain}:{a.port_id} {a.mode.value}"
                for a in aw.assignments
            ]
            say(f"      row: {plain(str(r))!r}")
            say(f"           underlying assignments: {under}")
            say(f"           wrapper.valid={aw.valid} row.valid={r.valid}")


def find_row(sub, needle):
    for r in sub.rule_list.get_children():
        if needle in plain(str(r)):
            return r
    raise SystemExit(f"no row containing {needle!r}")


def select(sub, row):
    sub.rule_list.select_row(row)
    pump(0.3)
    say(
        f"  selected row {plain(str(row))!r}: Edit button sensitive="
        f"{sub.edit_button.get_sensitive()}"
    )


def dialog_state(dlg, what):
    say(
        f"  {what}: auto_radio={dlg.auto_radio.get_active()} "
        f"ask_radio={dlg.ask_radio.get_active()} "
        f"read_only_check={dlg.read_only_check.get_active()} "
        f"qubes={sorted(v.name for v in dlg.qube_handler.selected_vms)} "
        f"dialog_visible={dlg.dialog.get_visible()}"
    )


def add_qube(dlg, name):
    """Pick a qube in the dialog's combo and press its Add button."""
    qh = dlg.qube_handler
    qh.add_qube_model.select_value(name)
    pump(0.2)
    if not qh.add_button.get_sensitive():
        say(f"  Add-qube button insensitive for {name}")
        return
    qh.add_button.clicked()
    pump(0.3)


def press_ok(dlg):
    pump(0.3)
    if not dlg.ok_button.get_sensitive():
        say("  OK button is insensitive; pressing Cancel instead")
        dlg.cancel_button.clicked()
        pump(0.3)
        return False
    dlg.ok_button.clicked()
    pump(0.5)
    if dlg.dialog.get_visible():
        say("  OK pressed, but the dialog is still open (see the traceback above)")
        shot("ok-did-nothing")
        dlg.cancel_button.clicked()
        pump(0.3)
        return False
    return True


def save(app, h):
    unsaved = h.get_unsaved()
    say(f"  unsaved changes reported by the page: {unsaved!r}")
    ok = app.save_page(h)
    pump(1)
    say(f"  save_page() returned {ok}")


def show_assignments(title):
    say(f"  {title} (fresh read from qubesd):")
    fresh = qubesadmin.Qubes()
    found = False
    for vm in sorted(fresh.domains, key=lambda v: v.name):
        if not (vm.name.startswith("e2e-u14") or vm.name == "dom0"):
            continue
        for cls in ("block", "pci", "mic"):
            try:
                assigned = list(vm.devices[cls].get_assigned_devices())
            except Exception:  # pylint: disable=broad-except
                continue
            for a in assigned:
                found = True
                opts = ",".join(f"{k}={v}" for k, v in sorted(a.options.items()))
                say(
                    f"    {vm.name:<12} {cls} {a.backend_domain}:{a.port_id}:"
                    f"{a.device_id} mode={a.mode.value} options={opts or '-'}"
                )
    if not found:
        say("    (no assignments)")


def sc_mode(qapp, app, h):
    """loop0: auto-attach to e2e-u14-a, ask-to-attach to e2e-u14-b (set by CLI)."""
    dump_rows(h, "rows shown after loading")
    shot("1-loaded")
    sub = h.auto_attach_handler
    row = find_row(sub, "e2e-u14-a")
    select(sub, row)
    sub.edit_button.clicked()
    pump(1)
    dialog_state(sub.edit_dialog, "Edit dialog as opened")
    add_qube(sub.edit_dialog, "e2e-u14-c")
    dialog_state(sub.edit_dialog, "Edit dialog after adding e2e-u14-c")
    shot("2-edit-dialog")
    press_ok(sub.edit_dialog)
    save(app, h)
    dump_rows(h, "rows shown after saving")
    shot("3-saved")


def sc_ro_gui(qapp, app, h):
    """Create a read-only rule in the GUI, save, then clear read-only and save."""
    sub = h.auto_attach_handler
    sub.add_button.clicked()
    pump(1)
    dlg = sub.edit_dialog
    say(f"  device choices in the New dialog: {list(dlg.dev_modeler._values)}")
    dlg.dev_combo.set_active_id(":1")
    pump(0.3)
    add_qube(dlg, "e2e-u14-a")
    dlg.read_only_check.set_active(True)
    dialog_state(dlg, "New dialog (loop1 -> e2e-u14-a, read-only ticked)")
    press_ok(dlg)
    save(app, h)
    dump_rows(h, "rows shown after saving the new read-only rule")
    show_assignments("assignments after saving the new read-only rule")
    say("  ---- now edit the rule and untick read-only")
    row = find_row(sub, "e2e-u14-a")
    select(sub, row)
    sub.edit_button.clicked()
    pump(1)
    dialog_state(dlg, "Edit dialog as opened")
    dlg.read_only_check.set_active(False)
    dialog_state(dlg, "Edit dialog after unticking read-only")
    shot("1-untick-read-only")
    press_ok(dlg)
    save(app, h)


def sc_ro_cli(qapp, app, h):
    """loop2 assigned with qvm-device --ro (read-only=yes); edit it in the GUI."""
    dump_rows(h, "rows shown after loading")
    sub = h.auto_attach_handler
    row = find_row(sub, "e2e-u14-b")
    select(sub, row)
    sub.edit_button.clicked()
    pump(1)
    dlg = sub.edit_dialog
    dialog_state(dlg, "Edit dialog as opened (rule was made with --ro)")
    shot("1-edit-dialog")
    add_qube(dlg, "e2e-u14-c")
    press_ok(dlg)
    save(app, h)


def sc_invalid(qapp, app, h):
    """A rule with an option the GUI does not know, and a rule for dom0."""
    dump_rows(h, "rows shown after loading")
    sub = h.auto_attach_handler
    for r in sub.rule_list.get_children():
        select(sub, r)
        say(f"    (wrapper.valid={r.assignment_wrapper.valid}, row.valid={r.valid})")
        dlg = sub.edit_dialog
        sub.rule_list.emit("row-activated", r)
        pump(0.8)
        say(
            f"    double-click (row-activated): edit dialog visible="
            f"{dlg.dialog.get_visible()}"
        )
        if dlg.dialog.get_visible():
            shot("1-dialog-for-" + plain(str(r))[-9:].replace(" ", "_"))
            dlg.cancel_button.clicked()
            pump(0.3)


def sc_dupid(qapp, app, h):
    """Two backends each expose loop0 (same device id ':0')."""
    exposed = [
        f"{d.backend_domain}:{d.port_id} id={d.device_id}"
        for d in h.device_manager.get_available_devices(["block"])
    ]
    say(f"  block devices known to Global Config: {exposed}")
    sub = h.auto_attach_handler
    sub.add_button.clicked()
    pump(1)
    dlg = sub.edit_dialog
    entries = [
        (k, v[0], f"{v[1].backend_domain}:{v[1].port_id}" if v[1] else "(header)")
        for k, v in dlg.dev_modeler._values.items()
    ]
    say("  entries in the device drop-down of the New dialog:")
    for e in entries:
        say(f"    {e}")
    dlg.dev_combo.popup()
    shot("1-device-dropdown")
    dlg.dev_combo.popdown()
    dlg.cancel_button.clicked()
    pump(0.3)
    dump_rows(h, "rows shown (loop0 of back -> a, loop0 of back2 -> b, both auto)")
    row = sub.rule_list.get_children()[0]
    select(sub, row)
    sub.edit_button.clicked()
    pump(1)
    dialog_state(dlg, "Edit dialog as opened")
    add_qube(dlg, "e2e-u14-c")
    press_ok(dlg)
    save(app, h)


def sc_backend(qapp, app, h):
    """loop0 of back2 -> e2e-u14-a and loop0 of back -> e2e-u14-b; edit the row."""
    dump_rows(h, "rows shown after loading")
    sub = h.auto_attach_handler
    row = find_row(sub, "e2e-u14-a")
    select(sub, row)
    sub.edit_button.clicked()
    pump(1)
    dlg = sub.edit_dialog
    dialog_state(dlg, "Edit dialog as opened")
    add_qube(dlg, "e2e-u14-c")
    press_ok(dlg)
    save(app, h)
    dump_rows(h, "rows shown after saving")


def sc_readd(qapp, app, h):
    """Remove the rule loop1 -> e2e-u14-a and add it again before saving."""
    dump_rows(h, "rows shown after loading")
    sub = h.auto_attach_handler
    row = find_row(sub, "e2e-u14-a")
    select(sub, row)
    sub.remove_button.clicked()
    pump(0.5)
    sub.add_button.clicked()
    pump(1)
    dlg = sub.edit_dialog
    dlg.dev_combo.set_active_id(":1")
    pump(0.3)
    add_qube(dlg, "e2e-u14-a")
    dlg.ask_radio.set_active(True)
    dialog_state(dlg, "New dialog (loop1 -> e2e-u14-a, ask)")
    press_ok(dlg)
    save(app, h)
    dump_rows(h, "rows shown after saving")


def sc_normal(qapp, app, h):
    """Regression: add a plain rule, edit it, remove it."""
    sub = h.auto_attach_handler
    sub.add_button.clicked()
    pump(1)
    dlg = sub.edit_dialog
    dlg.dev_combo.set_active_id(":2")
    pump(0.3)
    add_qube(dlg, "e2e-u14-a")
    dlg.ask_radio.set_active(True)
    press_ok(dlg)
    save(app, h)
    dump_rows(h, "after adding loop2 -> e2e-u14-a (ask)")
    show_assignments("assignments")
    row = find_row(sub, "e2e-u14-a")
    select(sub, row)
    sub.edit_button.clicked()
    pump(1)
    dialog_state(dlg, "Edit dialog as opened")
    add_qube(dlg, "e2e-u14-b")
    dlg.auto_radio.set_active(True)
    press_ok(dlg)
    save(app, h)
    dump_rows(h, "after editing it to auto for e2e-u14-a and e2e-u14-b")
    show_assignments("assignments")
    shot("1-edited")
    row = find_row(sub, "e2e-u14-a")
    select(sub, row)
    sub.remove_button.clicked()
    pump(0.5)
    save(app, h)
    dump_rows(h, "after removing it")


SCENARIOS = {
    "mode": sc_mode,
    "ro-gui": sc_ro_gui,
    "ro-cli": sc_ro_cli,
    "invalid": sc_invalid,
    "dupid": sc_dupid,
    "backend": sc_backend,
    "readd": sc_readd,
    "normal": sc_normal,
}

if __name__ == "__main__":
    for mod in (device_attachments, device_widgets):
        with open(mod.__file__, "rb") as fh:
            digest = hashlib.sha256(fh.read()).hexdigest()[:16]
        say(f"  code under test: {mod.__file__} sha256={digest}")
    try:
        _qapp, _app, _h = start()
        SCENARIOS[SCENARIO](_qapp, _app, _h)
    except SystemExit:
        raise
    except Exception:  # pylint: disable=broad-except
        say("  DRIVER EXCEPTION:")
        say(traceback.format_exc())
        sys.exit(3)
    say("  driver finished")
