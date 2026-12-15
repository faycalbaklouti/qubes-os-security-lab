#!/usr/bin/python3
"""Live driver for Qube Settings (qubes-manager), lane RESUBMIT-CODE-manager-w2
(adapted from the driver of the first #487 proof, lane EXP-U14-VER-R2).

Runs the installed qubesmanager code inside the user's XFCE session against the
real qubesd. The widgets are driven from inside the process (button clicks and
text set through the Qt API); there is no pointer input. Message boxes are
recorded in the log and closed so the run cannot block.

usage: t02.py <scenario> <tag>
"""
import hashlib
import os
import re
import sys
import time
import traceback

from PyQt6 import QtWidgets  # pylint: disable=import-error

import qubesadmin
from qubesmanager import settings, device_list, utils

SCENARIO, TAG = sys.argv[1], sys.argv[2]
VM = "rcmw2-hvm"
SHOTDIR = "/home/user/rcmw2-shots"
os.makedirs(SHOTDIR, exist_ok=True)
BOXES = []


def say(*a):
    print(*a, flush=True)


qt_app = QtWidgets.QApplication(sys.argv[:1])


def pump(sec=0.5):
    end = time.time() + sec
    while time.time() < end:
        qt_app.processEvents()
        time.sleep(0.02)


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
    return re.sub(r"\s+", " ", re.sub(r"<[^>]+>", " ", text)).strip()


def _warning(_parent, title, text, *_a, **_k):
    BOXES.append(("warning", title, text))
    say(f"  [warning box shown] {title} | {plain(text)}")
    return QtWidgets.QMessageBox.StandardButton.Ok


def _exec(self):
    """Stand-in for QMessageBox.exec(): show the box, record it, close it."""
    self.show()
    pump(0.6)
    BOXES.append(("box", self.windowTitle(), self.text()))
    say(f"  [message box shown] {self.windowTitle()} | {plain(self.text())}")
    if len([b for b in BOXES if b[0] == "box"]) == 1:
        shot("message-box")
    self.close()
    pump(0.2)
    return 0


QtWidgets.QMessageBox.warning = staticmethod(_warning)
QtWidgets.QMessageBox.exec = _exec
# the real tool installs this hook in utils.run_synchronous()
sys.excepthook = utils.handle_exception


def show_assignments(title):
    say(f"  {title} (fresh read from qubesd):")
    fresh = qubesadmin.Qubes()
    found = False
    for a in fresh.domains[VM].devices["pci"].get_assigned_devices():
        found = True
        opts = ",".join(f"{k}={v}" for k, v in sorted(a.options.items()))
        say(
            f"    {VM} pci {a.backend_domain}:{a.port_id}:{a.device_id} "
            f"mode={a.mode.value} options={opts or '-'}"
        )
    if not found:
        say("    (no pci assignments)")


def show_features(title, names):
    fresh = qubesadmin.Qubes()
    vals = {n: fresh.domains[VM].features.get(n, None) for n in names}
    say(f"  {title} (fresh read from qubesd): {vals}")


def open_window(tab):
    qapp = qubesadmin.Qubes()
    win = settings.VMSettingsWindow(VM, tab, qt_app, qapp)
    win.show()
    pump(2)
    return win


def button(win, which):
    return win.buttonBox.button(getattr(QtWidgets.QDialogButtonBox.StandardButton, which))


def strict_dialog(win, action, label):
    """Press 'Configure strict reset for PCI devices' and act in the dialog."""

    def fake_exec(dlg):
        dlg.show()
        pump(0.8)
        items = [
            (dlg.device_list.item(i).text(), dlg.device_list.item(i).isSelected())
            for i in range(dlg.device_list.count())
        ]
        say(f"  strict-reset dialog ({label}) lists (device, selected): {items}")
        shot("strict-reset-dialog-" + label)
        if action == "deselect":
            dlg.device_list.clearSelection()
        elif action == "select":
            dlg.device_list.selectAll()
        pump(0.3)
        say(
            f"  in the dialog: {action}; selected now "
            f"{[i.text() for i in dlg.device_list.selectedItems()]}; pressing OK"
        )
        dlg.buttonBox.button(QtWidgets.QDialogButtonBox.StandardButton.Ok).click()
        pump(0.3)
        return 0

    device_list.PCIDeviceListWindow.exec = fake_exec
    say(
        "  'Configure strict reset' button enabled="
        f"{win.no_strict_reset_button.isEnabled()}"
    )
    win.no_strict_reset_button.click()
    pump(0.5)


def sc_strict_off():
    """Device assigned with no-strict-reset=True; try to turn strict reset back on."""
    win = open_window("devices")
    say(f"  devices always connected: {[win.dev_list.selected_list.item(i).text() for i in range(win.dev_list.selected_list.count())]}")
    strict_dialog(win, "deselect", "1")
    say("  pressing Apply")
    button(win, "Apply").click()
    pump(1.5)
    show_assignments("assignments after Apply")
    win.close()


def sc_strict_on():
    """Device assigned with strict reset; turn it off, Apply, turn it on, Apply."""
    win = open_window("devices")
    strict_dialog(win, "select", "1")
    say("  pressing Apply")
    button(win, "Apply").click()
    pump(1.5)
    show_assignments("assignments after the first Apply")
    strict_dialog(win, "deselect", "2")
    say("  pressing Apply")
    button(win, "Apply").click()
    pump(1.5)
    show_assignments("assignments after the second Apply")
    win.close()


def visible(lst):
    return [lst.item(i).text() for i in range(lst.count()) if not lst.item(i).isHidden()]


def sc_search():
    """Type into the device search box of the Devices tab."""
    win = open_window("devices")
    total = win.dev_list.available_list.count()
    say(f"  available devices listed: {total}")
    for text in ("smbus", "[", "(rev", "82801I (ICH9", "sata|smbus", "intel"):
        before = len(BOXES)
        win.dev_search.setText("")
        pump(0.2)
        win.dev_search.setText(text)
        pump(0.5)
        if text == "[":
            shot("typed-bracket")
        say(
            f"  search {text!r}: message boxes raised={len(BOXES) - before}, "
            f"visible available devices={len(visible(win.dev_list.available_list))}"
        )
    win.close()


def clear_like_a_user(line_edit):
    """Empty a line edit with key events, so textEdited fires as for a real user."""
    from PyQt6 import QtTest, QtCore  # pylint: disable=import-outside-toplevel
    line_edit.setFocus()
    line_edit.selectAll()
    QtTest.QTest.keyClick(line_edit, QtCore.Qt.Key.Key_Backspace)
    pump(0.3)


def sc_prohibit():
    """Tick 'Prohibit start' and press OK (normal use)."""
    win = open_window("advanced")
    show_features("before", ["prohibit-start"])
    win.prohibit_start_checkbox.click()
    pump(0.5)
    say(
        f"  'Prohibit start' ticked; rationale field shows "
        f"{win.prohibit_start_rationale.text()!r}"
    )
    say("  pressing OK")
    button(win, "Ok").click()
    pump(1.5)
    show_features("after OK", ["prohibit-start"])
    win.close()


def sc_prohibit_empty():
    """Tick 'Prohibit start', empty the rationale (the box unticks itself), tick it
    again, change 'Allow fullscreen', press OK."""
    win = open_window("advanced")
    show_features("before", ["prohibit-start", "gui-allow-fullscreen"])
    win.prohibit_start_checkbox.click()
    pump(0.5)
    say(
        f"  ticked: checked={win.prohibit_start_checkbox.isChecked()} "
        f"rationale={win.prohibit_start_rationale.text()!r}"
    )
    clear_like_a_user(win.prohibit_start_rationale)
    say(
        f"  rationale emptied with Backspace: checked="
        f"{win.prohibit_start_checkbox.isChecked()} "
        f"rationale={win.prohibit_start_rationale.text()!r}"
    )
    win.prohibit_start_checkbox.click()
    pump(0.5)
    win.allow_fullscreen.setCurrentIndex(1)
    say(
        f"  ticked again: checked={win.prohibit_start_checkbox.isChecked()} "
        f"rationale={win.prohibit_start_rationale.text()!r}; "
        f"'Allow fullscreen' set to {win.allow_fullscreen.currentText()!r}"
    )
    shot("before-ok")
    say("  pressing OK")
    button(win, "Ok").click()
    pump(1.5)
    say(f"  settings window still open={win.isVisible()}")
    show_features("after OK", ["prohibit-start", "gui-allow-fullscreen"])
    win.close()


def sc_devices_normal():
    """Normal use of the Devices tab: add a device and choose 'no strict reset' for it
    before the first Apply; then remove the device again."""
    win = open_window("devices")
    lst = win.dev_list
    say(f"  devices always connected at start: {[lst.selected_list.item(i).text() for i in range(lst.selected_list.count())]}")
    for i in range(lst.available_list.count()):
        item = lst.available_list.item(i)
        if "SMBus" in item.text():
            item.setSelected(True)
            say(f"  selecting available device {item.text()!r}; pressing the add button")
            break
    lst.add_selected_button.click()
    pump(0.5)
    strict_dialog(win, "select", "new-device")
    say("  pressing Apply")
    button(win, "Apply").click()
    pump(1.5)
    show_assignments("assignments after adding the device with 'no strict reset' chosen")
    lst.selected_list.selectAll()
    say("  selecting the device in 'always connected'; pressing the remove button")
    lst.remove_selected_button.click()
    pump(0.5)
    say("  pressing Apply")
    button(win, "Apply").click()
    pump(1.5)
    show_assignments("assignments after removing the device")
    win.close()


def sc_replace():
    """Only the assignment of a device that is gone has no-strict-reset. Replace it
    with the device now at the same port and press Apply without opening the
    strict-reset dialog; then open the dialog to see what it shows."""
    win = open_window("devices")
    lst = win.dev_list
    say(f"  devices always connected at start: {[lst.selected_list.item(i).text() for i in range(lst.selected_list.count())]}")
    lst.selected_list.selectAll()
    say("  selecting the device that is gone in 'always connected'; pressing the remove button")
    lst.remove_selected_button.click()
    pump(0.5)
    for i in range(lst.available_list.count()):
        item = lst.available_list.item(i)
        if "SMBus" in item.text():
            item.setSelected(True)
            say(f"  selecting available device {item.text()!r}; pressing the add button")
            break
    lst.add_selected_button.click()
    pump(0.5)
    say("  pressing Apply")
    button(win, "Apply").click()
    pump(1.5)
    show_assignments("assignments after the replacement")
    strict_dialog(win, "keep", "after-replacement")
    win.close()


SCENARIOS = {
    "replace": sc_replace,
    "strict-off": sc_strict_off,
    "strict-on": sc_strict_on,
    "devices-normal": sc_devices_normal,
    "search": sc_search,
    "prohibit": sc_prohibit,
    "prohibit-empty": sc_prohibit_empty,
}

if __name__ == "__main__":
    for mod in (settings, device_list):
        with open(mod.__file__, "rb") as fh:
            digest = hashlib.sha256(fh.read()).hexdigest()[:16]
        say(f"  code under test: {mod.__file__} sha256={digest}")
    try:
        SCENARIOS[SCENARIO]()
    except Exception:  # pylint: disable=broad-except
        say("  DRIVER EXCEPTION:")
        say(traceback.format_exc())
        sys.exit(3)
    say("  driver finished")
