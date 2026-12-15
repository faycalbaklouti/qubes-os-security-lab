"""Live check in dom0: the real Qubes OS initial-setup screen under real GTK.

usage: python3 l2spoke.py before|after OUTDIR
Loads the installed addon (before) or a copy with the one-line fix (after),
shows the real QubesOsSpoke with a stub D-Bus service that reports one
detected USB keyboard, unticks "Automatically accept USB keyboard" with a
real GTK click, calls apply() like anaconda does when the screen is left,
and feeds the saved values to the installed ConfigureDefaultQubesTask with
qubesctl replaced by a recorder. Nothing on the system is changed.
"""

import os
import shutil
import sys
import types
from unittest import mock

mode, outdir = sys.argv[1], sys.argv[2]
os.makedirs(outdir, exist_ok=True)
SRC = "/usr/share/anaconda/addons/org_qubes_os_initial_setup"
base = os.path.join(outdir, mode)
shutil.rmtree(base, ignore_errors=True)
shutil.copytree(SRC, os.path.join(base, "org_qubes_os_initial_setup"))
if mode == "after":
    spoke_py = os.path.join(base, "org_qubes_os_initial_setup/gui/spokes/qubes_os.py")
    code = open(spoke_py, encoding="utf-8").read()
    old = "        self.qubes_data.allow_usb_mouse = self.choice_allow_usb_mouse.get_selected()\n"
    assert code.count(old) == 1
    code = code.replace(
        old,
        old + "        self.qubes_data.allow_usb_keyboard = (\n"
        "            self.choice_allow_usb_keyboard.get_selected()\n        )\n",
    )
    open(spoke_py, "w", encoding="utf-8").write(code)
sys.path.insert(0, base)

import gi  # noqa: E402

gi.require_version("Gtk", "3.0")
gi.require_version("Gdk", "3.0")
from gi.repository import Gdk, GLib, Gtk  # noqa: E402

import importlib.util  # noqa: E402

# anaconda loads spoke files by path, not as a package import
_spec = importlib.util.spec_from_file_location(
    "qubes_os", os.path.join(base, "org_qubes_os_initial_setup/gui/spokes/qubes_os.py")
)
qubes_os = importlib.util.module_from_spec(_spec)
sys.modules["qubes_os"] = qubes_os
_spec.loader.exec_module(qubes_os)
from org_qubes_os_initial_setup.service import tasks  # noqa: E402


def log(msg):
    print(f"[{mode}] {msg}", flush=True)


log("spoke module: " + qubes_os.__file__)

service = types.SimpleNamespace(
    TemplatesAliases={"fedora-42-xfce": "Fedora 42"},
    TemplatesToInstall=["fedora-42-xfce"],
    DefaultTemplate="fedora-42-xfce",
    WhonixAvailable=False,
    DispPreloadAvailable=False,
    UsbvmAvailable=True,
    LvmSetup=False,
    SystemVms=True,
    DispFirewallvmAndUsbvm=True,
    DispNetvm=False,
    DispPreload=False,
    DefaultVms=True,
    WhonixVms=False,
    WhonixDefault=False,
    Usbvm=True,
    UsbvmWithNetvm=False,
    AllowUsbMouse=False,
    AllowUsbKeyboard=True,  # service/qubes.py: True when a USB keyboard is detected
    UsbKeyboardsDetected=["Yubico YubiKey OTP+FIDO+CCID"],
    Skip=False,
)

with mock.patch.object(qubes_os, "QUBES_INITIAL_SETUP") as ident, mock.patch.object(
    qubes_os.QubesOsSpoke, "init_cache"
):
    ident.get_proxy.return_value = service
    spoke = qubes_os.QubesOsSpoke(data=None, storage=None, payload=None)
spoke.refresh()

win = Gtk.Window(title=f"Qubes OS initial setup screen ({mode})")
content = spoke.window.get_child() if hasattr(spoke.window, "get_child") else None
if content is not None:
    spoke.window.remove(content)
    win.add(content)
else:
    win.add(spoke.mainBox)
win.set_default_size(900, 760)
win.move(40, 40)
win.show_all()
spoke.usb_keyboards_list.widget.set_visible(True)


def shot(name):
    while Gtk.events_pending():
        Gtk.main_iteration()
    gdkwin = win.get_window()
    x, y = gdkwin.get_root_origin()
    w = gdkwin.get_width()
    h = gdkwin.get_height()
    pb = Gdk.pixbuf_get_from_window(Gdk.get_default_root_window(), x, y, w, h + 40)
    path = os.path.join(outdir, f"{mode}-{name}.png")
    pb.savev(path, "png", [], [])
    log(f"screenshot {path} {pb.get_width()}x{pb.get_height()}")


def run():
    box = spoke.choice_allow_usb_keyboard.widget
    log(f"keyboard box shown ticked: {box.get_active()}, sensitive: {box.get_sensitive()}")
    box.clicked()  # what a mouse click on the check box does
    log(f"after a click, keyboard box ticked: {box.get_active()}")
    shot("keyboard-unticked")
    spoke.apply()  # anaconda calls this when the screen is left
    log(f"apply() saved AllowUsbKeyboard = {service.AllowUsbKeyboard}")
    task = tasks.ConfigureDefaultQubesTask(
        system_vms=service.SystemVms,
        usbvm=service.Usbvm,
        usbvm_with_netvm=service.UsbvmWithNetvm,
        disp_firewallvm_and_usbvm=service.DispFirewallvmAndUsbvm,
        allow_usb_keyboard=service.AllowUsbKeyboard,
        allow_usb_mouse=service.AllowUsbMouse,
        whonix_default=service.WhonixDefault,
        whonix_vms=service.WhonixVms,
        default_vms=service.DefaultVms,
        disp_netvm=service.DispNetvm,
        disp_preload=service.DispPreload,
    )
    calls = []
    with mock.patch.object(task, "run_command", side_effect=calls.append), mock.patch(
        "os.rename"
    ):
        task.run()
    for c in calls:
        if "top.enable" in c:
            log("installed ConfigureDefaultQubesTask would run: " + " ".join(c))
    Gtk.main_quit()
    return False


GLib.timeout_add(1500, run)
Gtk.main()
