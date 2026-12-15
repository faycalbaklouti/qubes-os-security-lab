"""J3 judge probe: what does a second Apply/OK save in each case?

Prints the saves; asserts nothing about right or wrong. Run on stock main
(55a87fe) and on the kit's commit (51bc6fe) and compare.
"""
import time

import pytest

from qubesmanager.tests.test_vm_settings import (  # noqa: F401
    settings_fixture,
    check_errors,
)


def _run(settings_window, second, minutes_after=None, tick_after=True):
    saved = []
    settings_window.fw_model.write_firewall_conf = lambda vm, conf: saved.append(
        (time.time(), conf)
    )
    settings_window.temp_full_access.setChecked(True)
    settings_window.temp_full_access_time.setValue(1)
    settings_window.apply()
    settings_window.temp_full_access.setChecked(tick_after)
    if minutes_after is not None:
        settings_window.temp_full_access_time.setValue(minutes_after)
    if second == "apply":
        settings_window.apply()
    else:
        settings_window.accept()
    out = []
    for when, conf in saved:
        exp = [int(str(r.expire)) - int(when) for r in conf["rules"] if r.expire]
        out.append("expire in %s s" % exp[0] if exp else "no expire rule")
    return out


CASES = [
    ("A unchanged, then OK", "ok", None, True),
    ("B unchanged, then Apply again", "apply", None, True),
    ("C minutes 1 -> 10, then OK", "ok", 10, True),
    ("D minutes 1 -> 10, then Apply", "apply", 10, True),
    ("E unticked, then OK", "ok", None, False),
]


@check_errors
@pytest.mark.parametrize("settings_fixture", ["test-vm-set"], indirect=True)
@pytest.mark.parametrize("case", CASES, ids=[c[0] for c in CASES])
def test_probe(settings_fixture, case):
    settings_window, _, _ = settings_fixture
    name, second, minutes_after, tick_after = case
    saves = _run(settings_window, second, minutes_after, tick_after)
    print("\nJ3PROBE | %-32s | saves=%d | %s" % (name, len(saves), " ; ".join(saves)))
