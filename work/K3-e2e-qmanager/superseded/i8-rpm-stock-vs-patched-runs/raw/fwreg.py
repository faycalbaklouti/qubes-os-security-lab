"""Live normal-use checks of the Qube Settings firewall tab.

usage: python3 fwreg.py OUTDIR VMNAME
Runs the installed qubesmanager package against the real qubesd; only the
throwaway qube VMNAME is touched.
"""

import os
import sys
import time

outdir, vmname = sys.argv[1], sys.argv[2]

# pylint: disable=wrong-import-position
from PyQt6 import QtCore, QtWidgets  # noqa: E402
import qubesadmin  # noqa: E402
import qubesadmin.firewall  # noqa: E402
from qubesmanager import settings  # noqa: E402

LOG = open(os.path.join(outdir, "regression.log"), "w", encoding="utf-8")
Btn = QtWidgets.QDialogButtonBox.StandardButton


def log(msg):
    print(msg, flush=True)
    LOG.write(msg + "\n")
    LOG.flush()


def rules():
    out = []
    for rule in qubesadmin.Qubes().domains[vmname].firewall.rules:
        out.append(str(rule.rule))
    return out


def reset():
    qubesadmin.Qubes().domains[vmname].firewall.rules = [
        qubesadmin.firewall.Rule(None, action="accept", dsthost="qubes-os.org"),
        qubesadmin.firewall.Rule(None, action="accept", specialtarget="dns"),
        qubesadmin.firewall.Rule(None, action="accept", proto="icmp"),
        qubesadmin.firewall.Rule(None, action="drop"),
    ]


qt_app = QtWidgets.QApplication(sys.argv)
qt_app.setQuitOnLastWindowClosed(False)
log("qubesmanager from " + os.path.dirname(settings.__file__))


def window():
    win = settings.VMSettingsWindow(
        vmname, "firewall", qapp=qt_app, qubesapp=qubesadmin.Qubes()
    )
    win.show()
    QtWidgets.QApplication.processEvents()
    return win


def check(name, ok):
    log(f"{'PASS' if ok else 'FAIL'}: {name}")
    log("    rules now: " + " | ".join(rules()))


def scenarios():
    # 1. tick full access, OK (no Apply): access granted
    reset()
    win = window()
    win.temp_full_access.setChecked(True)
    win.temp_full_access_time.setValue(5)
    win.buttonBox.button(Btn.Ok).click()
    check("tick 5 min + OK grants temporary access",
          any("expire=" in r for r in rules()))

    # 2. Apply with full access, then untick and OK: access revoked
    reset()
    win = window()
    win.temp_full_access.setChecked(True)
    win.buttonBox.button(Btn.Apply).click()
    granted = any("expire=" in r for r in rules())
    win.temp_full_access.setChecked(False)
    win.buttonBox.button(Btn.Ok).click()
    check("Apply with access, untick, OK revokes it",
          granted and not any("expire=" in r for r in rules()))

    # 3. Apply "allow all", then OK: stays allow-all, no extra rules
    reset()
    win = window()
    win.policy_allow_radio_button.setChecked(True)
    win.buttonBox.button(Btn.Apply).click()
    win.buttonBox.button(Btn.Ok).click()
    # upstream keeps the user's address rules ahead of the final accept
    check("Apply 'Allow all', OK ends with accept and has no drop",
          rules()[-1] == "action=accept" and "action=drop" not in rules())

    # 4. Apply "allow all", switch back to limit, OK: limited again
    reset()
    win = window()
    win.policy_allow_radio_button.setChecked(True)
    win.buttonBox.button(Btn.Apply).click()
    win.policy_deny_radio_button.setChecked(True)
    win.buttonBox.button(Btn.Ok).click()
    check("Apply 'Allow all', back to 'Limit', OK limits again",
          rules()[-1] == "action=drop" and "action=accept dsthost=qubes-os.org" in rules())

    # 5. remove the rule, Apply, OK: rule stays removed and drop stays
    reset()
    win = window()
    win.rulesTreeView.setCurrentIndex(win.fw_model.index(0, 0))
    win.delete_rule_button.click()
    win.buttonBox.button(Btn.Apply).click()
    win.buttonBox.button(Btn.Ok).click()
    check("delete rule, Apply, OK keeps it deleted",
          not any("qubes-os.org" in r for r in rules()) and rules()[-1] == "action=drop")

    # 6. reopen while temporary access is active, OK without change: deadline kept
    reset()
    qubesadmin.Qubes().domains[vmname].firewall.rules = [
        qubesadmin.firewall.Rule(None, action="accept", dsthost="qubes-os.org"),
        qubesadmin.firewall.Rule(None, action="accept",
                                 expire=int(time.time()) + 600),
        qubesadmin.firewall.Rule(None, action="accept", specialtarget="dns"),
        qubesadmin.firewall.Rule(None, action="accept", proto="icmp"),
        qubesadmin.firewall.Rule(None, action="drop"),
    ]
    before = rules()
    win = window()
    shown = win.temp_full_access.isChecked()
    win.buttonBox.button(Btn.Ok).click()
    check("open with active access: box ticked, OK leaves rules unchanged",
          shown and rules() == before)
    reset()
    qt_app.quit()


QtCore.QTimer.singleShot(300, scenarios)
qt_app.exec()
