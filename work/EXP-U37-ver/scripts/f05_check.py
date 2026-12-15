#!/usr/bin/env python3
"""EXP-U37-ver F05 check: run the real sdw_updater parsing code (securedrop-workstation main)
with crafted qubes-vm-update progress lines and crafted sys-net netcheck output.

Usage: python3 f05_check.py <securedrop-workstation checkout>
Nothing here touches Qubes: qubes-vm-update and qvm-run are replaced by fake executables
on PATH, and PyQt6 is stubbed so the real UpdaterApp._is_netcheck_successful() can be imported.
"""
import io
import os
import subprocess
import sys
import tempfile
import textwrap
import threading
import time
import types

SW = sys.argv[1]
work = tempfile.mkdtemp(prefix="f05-")
os.environ["HOME"] = work
sys.path.insert(0, SW)
print("checkout:", subprocess.run(["git", "-C", SW, "rev-parse", "HEAD"], capture_output=True, text=True).stdout.strip())
print("python:", sys.version.split()[0])

from sdw_updater import Updater  # noqa: E402
from sdw_updater.Updater import UpdateStatus  # noqa: E402

TPL = "sd-large-debian-13-template"


def parse(lines, templates):
    res = {}
    stream = io.StringIO("".join(line + "\n" for line in lines))
    try:
        Updater._qubes_updater_parse_progress(stream, res, templates, lambda p: None)
        return "returned", {k: v.name for k, v in res.items()}
    except Exception as e:  # noqa: BLE001 - we report the exception type, that is the observation
        return f"raised {type(e).__name__}: {e}", {k: v.name for k, v in res.items()}


print("\n=== 1. _qubes_updater_parse_progress with crafted lines ===")
cases = {
    "normal": [f"{TPL} updating 0", f"{TPL} updating 42.5", f"{TPL} done success"],
    "inf": [f"{TPL} updating 0", f"{TPL} updating inf", f"{TPL} done success"],
    "nan": [f"{TPL} updating 0", f"{TPL} updating nan", f"{TPL} done success"],
    "unknown-vm": ["other-vm updating 0", "other-vm done success", f"{TPL} done success"],
}
for name, lines in cases.items():
    outcome, res = parse(lines, [TPL])
    print(f"{name:11s}: {outcome}; result={res}")

print("\n=== 2. apply_updates_templates() end to end with a fake qubes-vm-update ===")
bindir = os.path.join(work, "bin")
os.mkdir(bindir)
fake = os.path.join(bindir, "qubes-vm-update")
with open(fake, "w") as f:
    f.write(textwrap.dedent(f"""\
        #!/usr/bin/env python3
        import os, sys
        bad = os.environ.get("F05_BAD", "inf")
        trailing = int(os.environ.get("F05_TRAILING_BYTES", "0"))
        sys.stderr.write("{TPL} updating 0\\n")
        sys.stderr.write("{TPL} updating " + bad + "\\n")
        sys.stderr.flush()
        line = "{TPL} updating 99\\n"
        n = 0
        while n < trailing:
            sys.stderr.write(line); n += len(line)
        sys.stderr.write("{TPL} done success\\n")
        sys.stderr.flush()
        print("fake update output")
        open(os.environ["F05_DONE_MARK"], "w").write("child finished writing\\n")
        """))
os.chmod(fake, 0o755)
os.environ["PATH"] = bindir + os.pathsep + os.environ["PATH"]
Updater._get_current_templates = lambda: {TPL}
Updater.last_required_reboot_performed = lambda: True


def run_apply(bad, trailing, limit=45):
    mark = os.path.join(work, f"done-{bad}-{trailing}")
    os.environ.update({"F05_BAD": bad, "F05_TRAILING_BYTES": str(trailing), "F05_DONE_MARK": mark})
    box = {}

    def target():
        try:
            box["status"] = Updater.apply_updates_templates(progress_callback=lambda p: None)
        except Exception as e:  # noqa: BLE001
            box["status"] = f"raised {type(e).__name__}: {e}"

    t = threading.Thread(target=target, daemon=True)
    start = time.time()
    t.start()
    t.join(limit)
    elapsed = time.time() - start
    child_done = os.path.exists(mark)
    if t.is_alive():
        subprocess.run(["pkill", "-f", fake])
        t.join(10)
        return f"still running after {limit}s (child finished writing: {child_done}) -> hang; child killed by the test"
    st = box.get("status")
    return f"returned after {elapsed:.1f}s with {getattr(st, 'name', st)} (child finished writing: {child_done})"


for bad in ("none", "inf"):
    for trailing in (0, 200_000):
        if bad == "none" and trailing:
            continue
        label = "normal progress" if bad == "none" else f"progress '{bad}', {trailing} bytes of later progress"
        os_bad = "50" if bad == "none" else bad
        print(f"{label:48s}: {run_apply(os_bad, trailing)}")

print("\n=== 3. UpdaterApp._is_netcheck_successful() with crafted sys-net output ===")
qt = types.ModuleType("PyQt6")
core = types.ModuleType("PyQt6.QtCore")
widgets = types.ModuleType("PyQt6.QtWidgets")
core.QThread = type("QThread", (), {})
core.pyqtSignal = lambda *a, **k: None
core.pyqtSlot = lambda *a, **k: (lambda f: f)
widgets.QDialog = type("QDialog", (), {})
ui = types.ModuleType("sdw_updater.UpdaterAppUiQt6")
ui.Ui_UpdaterDialog = type("Ui_UpdaterDialog", (), {})
sys.modules.update({"PyQt6": qt, "PyQt6.QtCore": core, "PyQt6.QtWidgets": widgets,
                    "sdw_updater.UpdaterAppUiQt6": ui})
from sdw_updater import UpdaterApp  # noqa: E402
from sdw_util import Util  # noqa: E402

Util.get_qubes_version = lambda: "4.3"
UpdaterApp.Util.get_qubes_version = lambda: "4.3"
qvmrun = os.path.join(bindir, "qvm-run")
for label, payload in (("normal 'full'", b"full\n"), ("non-UTF-8 bytes", b"\xff\xfe full\n")):
    with open(qvmrun, "wb") as f:
        f.write(b"#!/usr/bin/env python3\nimport sys\nsys.stdout.buffer.write(" + repr(payload).encode() + b")\n")
    os.chmod(qvmrun, 0o755)
    try:
        print(f"{label:16s}: returned {UpdaterApp._is_netcheck_successful()!r}")
    except Exception as e:  # noqa: BLE001
        print(f"{label:16s}: raised {type(e).__name__}: {e}")
