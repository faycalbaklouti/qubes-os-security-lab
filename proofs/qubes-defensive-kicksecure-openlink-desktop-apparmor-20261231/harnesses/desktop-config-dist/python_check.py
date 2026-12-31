#!/usr/bin/env python3
"""Runs the real livecheck and backlight_tool_dist modules of a checkout.

Usage: python_check.py CHECKOUT

Needs PyQt6 and no PyQt5. The two helper modules that the scripts import from
other packages are stand-ins in stubs/python. Prints one PASS or FAIL line per
check.
"""

import contextlib
import importlib
import io
import os
import subprocess
import sys
from pathlib import Path

checkout = Path(sys.argv[1]).resolve()
sys.path.insert(0, str(Path(__file__).resolve().parent / "stubs" / "python"))
sys.path.insert(0, str(checkout / "usr/lib/python3/dist-packages"))
os.environ["QT_QPA_PLATFORM"] = "offscreen"


def report(name: str, ok: bool, detail: str = "") -> None:
    print(("PASS" if ok else "FAIL") + ": " + name)
    if not ok and detail:
        print("    " + detail)


def fake_run(mounts_output: str):
    """Replaces subprocess.run for the two helper scripts of livecheck."""
    real_run = subprocess.run

    def run(args, *a, **kw):
        if args[0].endswith("get_writable_fs_lists.sh"):
            return subprocess.CompletedProcess(args, 0, mounts_output, "")
        if args[0].endswith("live-mode.sh"):
            return subprocess.CompletedProcess(
                args,
                0,
                "live_status_detected_live_mode_environment_machine="
                "grub-live-semi-persistent\n",
                "",
            )
        return real_run(args, *a, **kw)

    return run


def writable_fs_lists(mounts_output: str):
    subprocess.run = fake_run(mounts_output)
    try:
        return livecheck.MountChecker.get_writable_fs_lists()
    finally:
        subprocess.run = real_subprocess_run


real_subprocess_run = subprocess.run
livecheck = importlib.import_module("livecheck.livecheck")

# A label with a space and digits: /proc/self/mounts writes the space as \040.
try:
    result = writable_fs_lists("/media/user/Backup\\04020260512\n\n")
    ok, detail = result[1] == ["/media/user/Backup 20260512"], str(result[1])
except ValueError as error:
    ok, detail = False, "ValueError: " + str(error)
report("livecheck: a label with a space and digits is decoded", ok, detail)

result = writable_fs_lists("/media/user/USB\\0402026 /media/user/USB\\0408GB\n\n")
report(
    "livecheck: shorter labels are decoded to the right characters",
    result[1] == ["/media/user/USB 2026", "/media/user/USB 8GB"],
    str(result[1]),
)

result = writable_fs_lists("/mnt/a\\134040b /mnt/c\\040d\n\n")
report(
    "livecheck: a decoded backslash is not decoded again",
    result[1] == ["/mnt/a\\040b", "/mnt/c d"],
    str(result[1]),
)

subprocess.run = fake_run("/media/user/<b>x</b> /media/user/a&b\n/mnt/<i>y\n")
try:
    state = livecheck.MountChecker.get_live_state_info(in_cli_mode=False)
finally:
    subprocess.run = real_subprocess_run
report(
    "livecheck: markup in a mount path is escaped in the window",
    "<b>" not in state[1]
    and "<i>" not in state[2]
    and "&lt;b&gt;x&lt;/b&gt;" in state[1]
    and "a&amp;b" in state[1],
    str(state),
)
subprocess.run = fake_run("/media/user/<b>x</b>\n\n")
try:
    state = livecheck.MountChecker.get_live_state_info(in_cli_mode=True)
finally:
    subprocess.run = real_subprocess_run
report(
    "livecheck: the plain-text list keeps the path as it is",
    "  - /media/user/<b>x</b>" in state[1],
    str(state),
)

sys.argv = ["livecheck", "--gui", "--bogus"]
stderr = io.StringIO()
code = None
with contextlib.redirect_stderr(stderr):
    try:
        livecheck.main()
    except SystemExit as error:
        code = error.code
report(
    "livecheck: the unrecognized argument is the one that is named",
    code == 1 and "'--bogus'" in stderr.getvalue(),
    stderr.getvalue().strip(),
)

try:
    backlight = importlib.import_module(
        "backlight_tool_dist.backlight_tool_dist"
    )
    from PyQt6.QtWidgets import QApplication

    app = QApplication([])
    window = backlight.BacklightToolWindow(50)
    report(
        "backlight-tool-dist: the window opens with only PyQt6 installed",
        window.brightness_slider.value() == 50,
    )
    window.brightness_slider.setValue(70)
    report(
        "backlight-tool-dist: the slider follows the setting",
        window.brightness_slider.value() == 70,
    )
except ImportError as error:
    report(
        "backlight-tool-dist: the window opens with only PyQt6 installed",
        False,
        str(error),
    )
    report("backlight-tool-dist: the slider follows the setting", False, "no window")
