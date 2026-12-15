"""J3 judge probe 2: two more cases, printed for stock main and the kit commit.

F: Apply with 1 min ticked, delete an allowed address, OK (box still ticked).
G: window opened while temporary access is active (2 min left), only the
   minutes are changed to 10, OK.
"""
import datetime
import time
from unittest import mock

import pytest
from qubesadmin.tests.mock_app import MockQube

import qubesmanager.settings as vm_settings
from qubesmanager.tests.test_vm_settings import (  # noqa: F401
    settings_fixture,
    check_errors,
)


def _fmt(saved):
    out = []
    for when, conf in saved:
        exp = [int(str(r.expire)) - int(when) for r in conf["rules"] if r.expire]
        out.append("expire in %s s" % exp[0] if exp else "no expire rule")
    return "saves=%d | %s" % (len(saved), " ; ".join(out))


@check_errors
@pytest.mark.parametrize("settings_fixture", ["test-vm-set"], indirect=True)
def test_probe_f(settings_fixture):
    win, _, _ = settings_fixture
    saved = []
    win.fw_model.write_firewall_conf = lambda vm, conf: saved.append(
        (time.time(), conf)
    )
    win.temp_full_access.setChecked(True)
    win.temp_full_access_time.setValue(1)
    win.apply()
    win.fw_model.remove_child(0)
    win.accept()
    print("\nJ3PROBE | F Apply, delete a rule, OK       | " + _fmt(saved))


@mock.patch("subprocess.check_output")
def test_probe_g(mock_subprocess, qapp, test_qubes_app):
    mock_subprocess.result = []
    expiration_date = str(int(datetime.datetime.now().strftime("%s")) + 2 * 60)
    fw_rules = [
        {"action": "accept", "expire": expiration_date},
        {"action": "accept", "specialtarget": "dns"},
        {"action": "accept", "proto": "icmp"},
        {"action": "drop"},
    ]
    test_qubes_app._qubes["test-vm-fw"] = MockQube(
        name="test-vm-fw", qapp=test_qubes_app, label="green", firewall_rules=fw_rules
    )
    call = ("test-vm-fw", "admin.vm.notes.Get", None, None)
    test_qubes_app.expected_calls[call] = (
        "2\0QubesNotesException\0\0Notes not available!\0"
    )
    test_qubes_app.update_vm_calls()
    win = vm_settings.VMSettingsWindow("test-vm-fw", "basic", qapp, test_qubes_app)
    saved = []
    win.fw_model.write_firewall_conf = lambda vm, conf: saved.append(
        (time.time(), conf)
    )
    shown = win.temp_full_access_time.value()
    win.temp_full_access_time.setValue(10)
    with mock.patch("PyQt6.QtWidgets.QMessageBox.warning") as warn:
        win.accept()
    print(
        "\nJ3PROBE | G opened with access (shows %d min, ticked=%s), minutes -> 10, OK | %s | warnings=%d"
        % (shown, win.temp_full_access.isChecked(), _fmt(saved), warn.call_count)
    )
