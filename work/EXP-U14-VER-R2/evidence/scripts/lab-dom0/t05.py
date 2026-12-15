#!/usr/bin/python3
"""Live driver: make a qube a disposable template through its Qube Settings window
(qubes-manager), which is the step named in qubes-issues#10754. Lane EXP-U14-VER-R2.

Opens the installed VMSettingsWindow for <qube> in the user's XFCE session, ticks
"Disposable template" on the Advanced tab through the Qt API (no pointer input)
and presses OK. usage: t05.py <qube>
"""
import sys
import time

from PyQt6 import QtWidgets  # pylint: disable=import-error

import qubesadmin
from qubesmanager import settings

VM = sys.argv[1]
qt_app = QtWidgets.QApplication(sys.argv[:1])


def pump(sec=0.5):
    end = time.time() + sec
    while time.time() < end:
        qt_app.processEvents()
        time.sleep(0.02)


def fresh():
    return qubesadmin.Qubes().domains[VM].template_for_dispvms


boxes = []
QtWidgets.QMessageBox.warning = staticmethod(lambda _p, t, x, *_a, **_k: boxes.append((t, x)))
before = fresh()
win = settings.VMSettingsWindow(VM, "advanced", qt_app, qubesadmin.Qubes())
win.show()
pump(2)
shown = win.dvm_template_checkbox.isChecked()
win.dvm_template_checkbox.click()
pump(0.5)
ticked = win.dvm_template_checkbox.isChecked()
win.buttonBox.button(QtWidgets.QDialogButtonBox.StandardButton.Ok).click()
pump(3)
print(f"Qube Settings of {VM} ({settings.__file__}): 'Disposable template' shown ticked={shown}, after one click={ticked}, OK pressed")
print(f"template_for_dispvms read from qubesd: before={before} after={fresh()}; warning boxes: {boxes}")
