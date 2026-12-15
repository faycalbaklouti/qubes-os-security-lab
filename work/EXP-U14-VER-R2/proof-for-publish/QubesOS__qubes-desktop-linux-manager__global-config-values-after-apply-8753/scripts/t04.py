#!/usr/bin/python3
"""Live driver for Qubes Global Config -> General and Updates pages (lane EXP-U14-VER-R2).

Runs the installed qubes_config code inside the user's XFCE session against the
real qubesd, the real /etc/qubes/qmemman.conf and the real policy files. The widgets
are driven from inside the process; there is no pointer input. Modal dialogs are
recorded in the log and answered so the run cannot block.

usage: t04.py <scenario> <tag>
"""
import configparser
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
from qubes_config.global_config import basics_handler, updates_handler  # noqa: E402
from qubes_config.global_config.policy_manager import PolicyManager  # noqa: E402

SCENARIO, TAG = sys.argv[1], sys.argv[2]
SHOTDIR = "/home/user/exp-u14-r2-shots"
CONF = "/etc/qubes/qmemman.conf"
os.makedirs(SHOTDIR, exist_ok=True)
QUIT = []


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


gc.show_error = _show_error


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


def start(page):
    qapp = qubesadmin.Qubes()
    qapp.cache_enabled = True
    app = gc.GlobalConfig(qapp, PolicyManager())
    app.register()
    app.open_at = page
    app.do_activate()
    pump(2)
    return qapp, app, app.handlers[page]


def conf_lines():
    """Non-comment lines of qmemman.conf (plus commented-out key lines) and whether
    the file still parses."""
    with open(CONF, encoding="utf-8") as fh:
        lines = [ln.rstrip("\n") for ln in fh]
    keep = [
        ln for ln in lines
        if ln.strip() and (not ln.lstrip().startswith("#")
                           or re.match(r"\s*#\s*(vm-min-mem|dom0-mem-boost)\s*=", ln))
    ]
    cp = configparser.ConfigParser()
    try:
        cp.read(CONF)
        parsed = "parses OK"
    except configparser.Error as ex:
        parsed = f"DOES NOT PARSE: {type(ex).__name__}: {str(ex).splitlines()[0]}"
    return keep, parsed


def show_conf(label):
    keep, parsed = conf_lines()
    say(f"  {CONF} {label}: {keep}")
    say(f"      {parsed}")


def mem(h):
    return [x for x in h.handlers if isinstance(x, basics_handler.MemoryHandler)][0]


def spins(m):
    return (int(m.min_memory_spin.get_value()), int(m.dom0_memory_spin.get_value()))


def scroll_to(widget):
    """Scroll the page so that the widget is on screen."""
    scrolled = widget.get_ancestor(Gtk.ScrolledWindow)
    if scrolled is None:
        return
    content = scrolled.get_child()
    if isinstance(content, Gtk.Viewport):
        content = content.get_child()
    pos = widget.translate_coordinates(content, 0, 0)
    if not pos:
        return
    adj = scrolled.get_vadjustment()
    adj.set_value(max(0, min(pos[1] - 150, adj.get_upper() - adj.get_page_size())))
    pump(0.5)


def sc_mem(qapp, app, h):
    """Change 'minimal qube memory', Apply; then change only the dom0 boost, Apply."""
    m = mem(h)
    show_conf("at start")
    say(f"  spin buttons (min qube memory, dom0 boost) at start: {spins(m)}")
    m.min_memory_spin.set_value(250)
    pump(0.3)
    say(f"  set min qube memory to 250; page reports unsaved: {h.get_unsaved()!r}")
    say(f"  Apply -> save_page() returned {app.save_page(h)}")
    pump(1)
    show_conf("after the first Apply")
    say(f"  spin buttons right after Apply: {spins(m)}")
    say(f"  page reports unsaved: {h.get_unsaved()!r}")
    scroll_to(m.min_memory_spin)
    shot("1-after-first-apply")
    m.dom0_memory_spin.set_value(400)
    pump(0.3)
    say(f"  set dom0 boost to 400 (min qube memory field untouched, shows {spins(m)[0]})")
    say(f"  Apply -> save_page() returned {app.save_page(h)}")
    pump(1)
    show_conf("after the second Apply")
    say(f"  spin buttons right after Apply: {spins(m)}")


def sc_mem_ok_fail(qapp, app, h):
    """qmemman.conf made read-only for the user; change memory and press the OK button."""
    m = mem(h)
    app.quit = lambda *a: QUIT.append(1)
    m.min_memory_spin.set_value(260)
    pump(0.3)
    say("  set min qube memory to 260; pressing 'Apply Changes and Close'")
    app._ok(None)  # pylint: disable=protected-access
    pump(1)
    say(f"  application asked to quit: {bool(QUIT)}; main window visible: {app.main_window.get_visible()}")
    show_conf("afterwards")


def sc_updatevm(qapp, app, h):
    """Change the dom0 update qube, Apply."""
    model = h.dom0_updatevm_model
    fresh = lambda: str(qubesadmin.Qubes().updatevm)  # noqa: E731
    say(f"  qubes-prefs updatevm at start: {fresh()}; combo shows: {model.get_selected()}")
    target = "sys-net" if str(model.get_selected()) != "sys-net" else "sys-firewall"
    model.select_value(target)
    pump(0.3)
    say(f"  selected {target}; page reports unsaved: {h.get_unsaved()!r}")
    say(f"  Apply -> save_page() returned {app.save_page(h)}")
    pump(1)
    say(f"  qubes-prefs updatevm after Apply: {fresh()}; combo shows: {model.get_selected()}")
    say(f"  page reports unsaved: {h.get_unsaved()!r}")
    shot("1-after-apply")


def sc_checker_exceptions(qapp, app, h):
    """Updates page: tick "except the following qubes" for update checks, add one qube
    with the page's own combo and Add button, Apply; then Apply once more with nothing
    touched (qubes-issues#8753, the exceptions list)."""
    from qubes_config.global_config import vm_flowbox  # pylint: disable=import-outside-toplevel
    uc = h.update_checker
    fb = uc.flowbox_handler
    name = "e2e-u14-c"

    def feat():
        return qubesadmin.Qubes().domains[name].features.get("service.qubes-update-check", None)

    def ui(label):
        listed = [str(c) for c in fb.flowbox.get_children()
                  if not isinstance(c, vm_flowbox.PlaceholderText)]
        say(f"  {label}: 'except the following qubes' ticked={uc.exceptions_check.get_active()}, "
            f"list visible={fb.box.get_visible()}, qubes in the list={listed}")
        say(f"      service.qubes-update-check of {name} (fresh read from qubesd): {feat()!r}; "
            f"page reports unsaved: {h.get_unsaved()!r}")

    say(f"  default 'check for updates' is enabled: {uc.enable_radio.get_active()}")
    ui("at start")
    uc.exceptions_check.set_active(True)
    pump(0.3)
    fb.add_qube_model.select_value(name)
    pump(0.3)
    fb.add_button.clicked()
    pump(0.3)
    ui(f"ticked it and added {name}")
    say(f"  Apply -> save_page() returned {app.save_page(h)}")
    pump(1)
    ui("right after Apply")
    scroll_to(uc.exceptions_check)
    shot("1-after-apply")
    say(f"  Apply again, nothing touched -> save_page() returned {app.save_page(h)}")
    pump(1)
    ui("after the second Apply")


def sc_checker_remove(qapp, app, h):
    """Updates page: remove one existing 'check for updates' exception with its own
    remove button, Apply (normal use)."""
    from qubes_config.global_config import vm_flowbox  # pylint: disable=import-outside-toplevel
    vm_flowbox.ask_question = lambda *_a, **_k: Gtk.ResponseType.YES
    uc = h.update_checker
    fb = uc.flowbox_handler
    name = "e2e-u14-c"

    def feat():
        return qubesadmin.Qubes().domains[name].features.get("service.qubes-update-check", None)

    def listed():
        return [str(c) for c in fb.flowbox.get_children()
                if not isinstance(c, vm_flowbox.PlaceholderText)]

    say(f"  at start: qubes in the exception list={listed()}; service.qubes-update-check of {name}: {feat()!r}")
    for child in fb.flowbox.get_children():
        if str(child) == name:
            child.get_child().clicked()  # the chip's remove button; the question is answered Yes
            break
    pump(0.5)
    say(f"  removed {name} from the list: {listed()}; page reports unsaved: {h.get_unsaved()!r}")
    say(f"  Apply -> save_page() returned {app.save_page(h)}")
    pump(1)
    say(f"  after Apply: qubes in the exception list={listed()}; service.qubes-update-check of {name} "
        f"(fresh read from qubesd): {feat()!r}; page reports unsaved: {h.get_unsaved()!r}")


def sc_updatevm_reset(qapp, app, h):
    """Change the dom0 update qube and Apply; then pick another qube and press Reset."""
    model = h.dom0_updatevm_model
    fresh = lambda: str(qubesadmin.Qubes().updatevm)  # noqa: E731
    say(f"  qubes-prefs updatevm at start: {fresh()}; combo shows: {model.get_selected()}")
    target = "sys-net" if str(model.get_selected()) != "sys-net" else "sys-firewall"
    model.select_value(target)
    pump(0.3)
    say(f"  selected {target}; Apply -> save_page() returned {app.save_page(h)}")
    pump(1)
    say(f"  qubes-prefs updatevm after Apply: {fresh()}; combo shows: {model.get_selected()}")
    other = "sys-firewall" if target == "sys-net" else "sys-net"
    model.select_value(other)
    pump(0.3)
    say(f"  selected {model.get_selected()} without saving; page reports unsaved: {h.get_unsaved()!r}")
    app._reset()  # pylint: disable=protected-access
    pump(0.5)
    say(f"  pressed Reset: combo shows: {model.get_selected()}; qubes-prefs updatevm: {fresh()}; "
        f"page reports unsaved: {h.get_unsaved()!r}")


def sc_proxy(qapp, app, h):
    """Add one update-proxy exception, Apply, and look at 'unsaved changes'."""
    up = h.update_proxy
    say(f"  Global Config sees Whonix: {up.has_whonix}")
    say(f"  page reports unsaved at start: {h.get_unsaved()!r}")
    eh = up.exception_list_handler
    eh.add_button.clicked()
    pump(0.8)
    row = eh.current_rows[-1]
    src = row.source_widget
    say(f"  new exception row as proposed: {str(row)!r}")
    for cand in ("debian-13-xfce", "fedora-44-xfce"):
        try:
            src.model.select_value(cand)
            pump(0.2)
            if str(src.get_selected()) == cand:
                break
        except Exception as ex:  # pylint: disable=broad-except
            say(f"  (could not select {cand}: {ex})")
    say(f"  source set to {src.get_selected()}; accepting the row: validate_and_save() -> {row.validate_and_save()}")
    pump(0.5)
    say(f"  exception rows now: {[str(r) for r in eh.current_rows]}")
    say(f"  page reports unsaved: {h.get_unsaved()!r}")
    say(f"  Apply -> save_page() returned {app.save_page(h)}")
    pump(1)
    say(f"  rules loaded back from the policy file: {[str(r) for r in up.rules]}")
    say(f"  update_proxy.is_changed() right after Apply: {up.is_changed()}")
    say(f"  page reports unsaved right after Apply: {h.get_unsaved()!r}")
    shot("1-after-apply")


def sc_proxy_reopen(qapp, app, h):
    """Open the Updates page again without touching anything."""
    up = h.update_proxy
    say(f"  Global Config sees Whonix: {up.has_whonix}")
    say(f"  rules loaded from the policy file: {[str(r) for r in up.rules]}")
    say(f"  exception rows: {[str(r) for r in up.exception_list_handler.current_rows]}")
    say(f"  update_proxy.is_changed() with nothing touched: {up.is_changed()}")
    say(f"  page reports unsaved with nothing touched: {h.get_unsaved()!r}")


SCENARIOS = {
    "mem": ("basics", sc_mem),
    "mem-ok-fail": ("basics", sc_mem_ok_fail),
    "updatevm": ("updates", sc_updatevm),
    "checker-exceptions": ("updates", sc_checker_exceptions),
    "checker-remove": ("updates", sc_checker_remove),
    "updatevm-reset": ("updates", sc_updatevm_reset),
    "proxy": ("updates", sc_proxy),
    "proxy-reopen": ("updates", sc_proxy_reopen),
}

if __name__ == "__main__":
    for mod in (basics_handler, updates_handler, gc):
        with open(mod.__file__, "rb") as fh:
            digest = hashlib.sha256(fh.read()).hexdigest()[:16]
        say(f"  code under test: {mod.__file__} sha256={digest}")
    page, func = SCENARIOS[SCENARIO]
    try:
        func(*start(page))
    except Exception:  # pylint: disable=broad-except
        say("  DRIVER EXCEPTION:")
        say(traceback.format_exc())
        sys.exit(3)
    say("  driver finished")
