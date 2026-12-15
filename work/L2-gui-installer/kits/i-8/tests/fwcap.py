"""Live check in dom0: Qube Settings, Firewall tab, Apply then OK.

usage: python3 fwcap.py before|after OUTDIR VMNAME
"before" runs the installed qubes-manager, "after" a copy in OUTDIR with
the one fix applied to firewall.py. Only the throwaway qube VMNAME is
touched.
"""

import datetime
import os
import shutil
import sys
import time

mode, outdir, vmname = sys.argv[1], sys.argv[2], sys.argv[3]
os.makedirs(outdir, exist_ok=True)

if mode == "after":
    import importlib.util

    src = os.path.dirname(importlib.util.find_spec("qubesmanager").origin)
    dst = os.path.join(outdir, "patched", "qubesmanager")
    shutil.rmtree(os.path.dirname(dst), ignore_errors=True)
    shutil.copytree(src, dst)
    fw = os.path.join(dst, "firewall.py")
    code = open(fw, encoding="utf-8").read()
    old = """        if temp_full_access and not allow:
            conf["rules"].append(qubesadmin.firewall.Rule(
                None,
                action='accept',
                expire=int(datetime.datetime.now().strftime("%s")) +
                       temp_full_access_time * 60))

        if self.fw_changed:
            self.write_firewall_conf(self.__vm, conf)
"""
    new = """        expire = 0
        if temp_full_access and not allow:
            expire = int(datetime.datetime.now().strftime("%s")) + \\
                temp_full_access_time * 60
            conf["rules"].append(qubesadmin.firewall.Rule(
                None,
                action='accept',
                expire=expire))

        if self.fw_changed:
            self.write_firewall_conf(self.__vm, conf)
            # the next Apply or OK must not save (and restart) it again
            self.fw_changed = False
            self.allow = allow
            self.temp_full_access_expire_time = expire
"""
    assert code.count(old) == 1, "installed firewall.py differs from upstream"
    open(fw, "w", encoding="utf-8").write(code.replace(old, new))
    sys.path.insert(0, os.path.dirname(dst))

# pylint: disable=wrong-import-position
from PyQt6 import QtCore, QtWidgets  # noqa: E402
import qubesadmin  # noqa: E402
import qubesadmin.firewall  # noqa: E402
from qubesmanager import settings  # noqa: E402

LOG = open(os.path.join(outdir, f"{mode}.log"), "w", encoding="utf-8")


def log(msg):
    line = f"{datetime.datetime.now():%H:%M:%S} [{mode}] {msg}"
    print(line, flush=True)
    LOG.write(line + "\n")
    LOG.flush()


def rules():
    app = qubesadmin.Qubes()
    out = []
    for rule in app.domains[vmname].firewall.rules:
        text = str(rule.rule)
        if rule.expire:
            try:
                left = int(rule.expire.datetime.timestamp() - time.time())
                text += f"   (ends in {left} s)"
            except (AttributeError, ValueError, TypeError):
                pass
        out.append(text)
    return out


def log_rules(when):
    log(f"qvm-firewall {vmname} after {when}:")
    for line in rules():
        log("    " + line)


log("qubesmanager from " + os.path.dirname(settings.__file__))
setup_app = qubesadmin.Qubes()
setup_app.domains[vmname].firewall.rules = [
    qubesadmin.firewall.Rule(None, action="accept", dsthost="qubes-os.org"),
    qubesadmin.firewall.Rule(None, action="accept", specialtarget="dns"),
    qubesadmin.firewall.Rule(None, action="accept", proto="icmp"),
    qubesadmin.firewall.Rule(None, action="drop"),
]
log_rules("reset (limited, no temporary access)")

qt_app = QtWidgets.QApplication(sys.argv)
qt_app.setQuitOnLastWindowClosed(False)
state = {}


def shot(widget, name):
    widget.raise_()
    widget.activateWindow()
    QtWidgets.QApplication.processEvents()
    geo = widget.frameGeometry()
    top = max(0, geo.y() - 34)  # include the window title bar
    pix = QtWidgets.QApplication.primaryScreen().grabWindow(
        0, geo.x(), top, geo.width(), geo.bottom() - top + 1
    )
    path = os.path.join(outdir, f"{mode}-{name}.png")
    pix.save(path, "PNG")
    log(f"screenshot {path} {pix.width()}x{pix.height()}")


def open_window():
    win = settings.VMSettingsWindow(
        vmname, "firewall", qapp=qt_app, qubesapp=qubesadmin.Qubes()
    )
    win.move(60, 40)
    win.show()
    return win


def step1():
    win = state["win"] = open_window()
    win.temp_full_access.setChecked(True)
    win.temp_full_access_time.setValue(1)
    QtCore.QTimer.singleShot(1500, step2)


def step2():
    win = state["win"]
    shot(win, "1-ticked-1-minute")
    win.buttonBox.button(QtWidgets.QDialogButtonBox.StandardButton.Apply).click()
    log("clicked Apply")
    log_rules("Apply")
    log("waiting 75 s with the window open")
    QtCore.QTimer.singleShot(75000, step3)


def step3():
    win = state["win"]
    log_rules("75 s (the 1 minute has passed)")
    shot(win, "2-window-still-open")
    win.buttonBox.button(QtWidgets.QDialogButtonBox.StandardButton.Ok).click()
    log("clicked OK")
    log_rules("OK")
    QtCore.QTimer.singleShot(1000, step4)


def step4():
    log_rules("OK (1 s later)")
    state["win2"] = open_window()
    QtCore.QTimer.singleShot(2000, step5)


def step5():
    win2 = state["win2"]
    log(
        "reopened Qube Settings: 'Allow full access' ticked = "
        f"{win2.temp_full_access.isChecked()}, "
        f"minutes shown = {win2.temp_full_access_time.value()}"
    )
    shot(win2, "3-reopened-after-ok")
    win2.reject()
    qt_app.quit()


QtCore.QTimer.singleShot(500, step1)
qt_app.exec()
log("done")
