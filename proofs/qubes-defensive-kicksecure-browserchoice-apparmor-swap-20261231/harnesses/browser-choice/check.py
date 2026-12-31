#!/usr/bin/env python3
"""
Checks browser-choice with the real PyQt5, in an offscreen Qt platform.

  check.py TREE [DUMP.json]

TREE is a checkout of browser-choice. The script copies the Python package to
a temporary directory, builds the *_ui.py modules with pyuic5 like build-ui.sh
does, and prints one "PASS:" or "FAIL:" line per check. With DUMP.json it also
writes the attributes of every repo of the shipped plugins, so that two trees
can be compared. Exit status 0 means that no check failed.
"""

import io
import json
import os
import select
import shutil
import subprocess
import sys
import tempfile
import time
import types
from pathlib import Path

os.environ.setdefault("QT_QPA_PLATFORM", "offscreen")

TREE = Path(sys.argv[1]).resolve()
DUMP = sys.argv[2] if len(sys.argv) > 2 else None
WORK = Path(tempfile.mkdtemp(prefix="browser-choice-check."))
failures = 0


def result(ok: bool, text: str, detail: object = None) -> None:
    global failures
    print(("PASS: " if ok else "FAIL: ") + text, flush=True)
    if detail is not None:
        print(f"    {detail}", flush=True)
    if not ok:
        failures += 1


pkg_src = TREE / "usr/lib/python3/dist-packages/browser_choice"
shutil.copytree(pkg_src, WORK / "pkg" / "browser_choice")
for ui in sorted((TREE / "ui").glob("*.ui")):
    py = WORK / "pkg" / "browser_choice" / (ui.stem + "_ui.py")
    with open(py, "w", encoding="utf-8") as out:
        subprocess.run(
            [sys.executable, "-m", "PyQt5.uic.pyuic", str(ui)],
            check=True,
            stdout=out,
        )
# The guimessages package of Kicksecure is not part of browser-choice. The
# window code only imports exit_if_no_gui() from it.
(WORK / "pkg" / "guimessages").mkdir()
(WORK / "pkg" / "guimessages" / "__init__.py").write_text("")
(WORK / "pkg" / "guimessages" / "check_display.py").write_text(
    "def exit_if_no_gui():\n    pass\n"
)
sys.path.insert(0, str(WORK / "pkg"))
os.environ["HOME"] = str(WORK / "home")
(WORK / "home").mkdir()

# pylint: disable=wrong-import-position
from PyQt5.QtGui import QGuiApplication
from PyQt5.QtWidgets import QApplication

app = QApplication(["check"])
from browser_choice import browser_choice_core as core
from browser_choice import GlobalData
from browser_choice import browser_choice_present as present
from browser_choice.browsercard import BrowserCard
from browser_choice.chooseinstallationpage import ManageMode
from browser_choice.selectapplicationpage import SelectApplicationPage

SHARE = TREE / "usr/share/browser-choice"


def plugin_text(path: Path) -> str:
    """Shipped plugin text, with the icon paths pointing into the tree."""
    return path.read_text(encoding="utf-8").replace(
        "/usr/share/browser-choice", str(SHARE)
    )


def write_plugin(name: str, text: str) -> Path:
    path = WORK / "plugins" / name
    path.parent.mkdir(exist_ok=True)
    path.write_text(text, encoding="utf-8")
    return path


def header(launch: str) -> str:
    return plugin_text(SHARE / "plugins/torbrowser.txt").split("[repo:")[0]


def repo_block(name: str, lines: dict) -> str:
    body = "".join(f"{k}={v}\n" for k, v in lines.items())
    return f"[repo:{name}]\n{body}\n"


REPO_COMMON = {
    "method-name": "Method",
    "method-name-short": "Short",
    "method-subtext": "Text",
    "method-logo": f"{SHARE}/icons/debian.svg",
    "method-type": "apt-firstparty",
    "unprivileged-check-script": "false",
    "install-script": "true",
    "install-script-unprivileged": "true",
    "install-status": "false",
    "capability": "true",
}

# 1. Launch arguments

fifo = WORK / "argv.fifo"
os.mkfifo(fifo)
fifo_fd = os.open(fifo, os.O_RDWR | os.O_NONBLOCK)
browser = WORK / "fakebrowser"
browser.write_text(
    '#!/bin/bash\n'
    '{ for a in "$@"; do printf "%s\\0" "$a"; done; printf "END\\0"; } '
    '> "$(dirname "$0")/argv.fifo"\n',
    encoding="utf-8",
)
browser.chmod(0o755)
mark = WORK / "mark"


def launch_repo(launch_script: str) -> "core.ChoicePluginRepo":
    path = write_plugin(
        "launch.txt",
        header(launch_script)
        + repo_block("r", {**REPO_COMMON, "launch-script": launch_script}),
    )
    return core.parse_config_file(path).repo_list[0]


def argv_of(repo: "core.ChoicePluginRepo", arg: str | None):
    """Starts the launch script and returns what the fake browser got."""
    repo.run_launch(arg)
    buf = b""
    deadline = time.monotonic() + 15
    while not buf.endswith(b"END\0"):
        left = deadline - time.monotonic()
        if left <= 0 or not select.select([fifo_fd], [], [], left)[0]:
            return None
        buf += os.read(fifo_fd, 65536)
    return buf[:-4].split(b"\0")[:-1] if len(buf) > 4 else []


def cases():
    repo = launch_repo(str(browser))
    url = "https://example.invalid/search?page=1&sort=asc"
    got = argv_of(repo, url)
    result(got == [url.encode()], "a URL with & reaches the browser whole", got)

    url = "https://example.invalid/;id"
    got = argv_of(repo, url)
    result(got == [url.encode()], "a URL with ; reaches the browser whole", got)

    url = f"https://example.invalid/$(touch {mark})"
    got = argv_of(repo, url)
    result(got == [url.encode()], "a URL with $(...) reaches the browser whole", got)
    result(not mark.exists(), "the command in the URL did not run")

    url = "https://example.invalid/`touch " + str(mark) + "`'\"x y"
    got = argv_of(repo, url)
    result(got == [url.encode()], "a URL with backticks and quotes reaches the browser whole", got)
    result(not mark.exists(), "the backtick command in the URL did not run")

    got = argv_of(repo, None)
    result(got == [], "a launch without a URL passes no argument", got)

    multi = launch_repo(f"{browser} run org.example.App")
    url = "https://example.invalid/?a=1&b=2"
    got = argv_of(multi, url)
    result(
        got == [b"run", b"org.example.App", url.encode()],
        "a launch script with arguments gets the URL last",
        got,
    )

    for bad in ("--profile=/tmp/x", "-new-instance", "-", "--"):
        proc = repo.run_launch(bad)
        result(proc is None, f"run_launch({bad!r}) starts nothing")


cases()

# 2. Plugin parsing

two = write_plugin(
    "two.txt",
    header("x")
    + repo_block(
        "one",
        {
            **REPO_COMMON,
            "install-warn-text": "Warning of the first repo",
            "purge-script": "purge-of-the-first-repo",
            "launch-script": "first",
        },
    )
    + repo_block("two", {**REPO_COMMON, "launch-script": "second"}),
)
plugin = core.parse_config_file(two)
second = plugin.repo_list[1]
result(
    second.install_warn_text is None,
    "the second repo has no install warning of its own",
    second.install_warn_text,
)
result(
    second.purge_script is None,
    "the second repo has no purge script of its own",
    second.purge_script,
)
result(
    plugin.repo_list[0].purge_script == "purge-of-the-first-repo",
    "the first repo keeps its settings",
)

missing = write_plugin(
    "missing.txt",
    header("x")
    + repo_block("one", {**REPO_COMMON, "launch-script": "first"})
    + repo_block(
        "two",
        {k: v for k, v in REPO_COMMON.items() if k != "method-name"}
        | {"launch-script": "second"},
    ),
)
try:
    core.parse_config_file(missing)
    result(False, "a repo without a method-name is rejected")
except ValueError as err:
    result("method_name" in str(err), "a repo without a method-name is rejected", err)

dump = {}
shipped = sorted((SHARE / "plugins").iterdir())
for path in shipped:
    plugin = core.parse_config_file(write_plugin(path.name, plugin_text(path)))
    dump[path.name] = [
        {
            k: v
            for k, v in vars(repo).items()
            if isinstance(v, (str, bool, type(None)))
        }
        for repo in plugin.repo_list
    ]
result(len(dump) == 5, "all 5 shipped plugins parse")
if DUMP:
    Path(DUMP).write_text(json.dumps(dump, indent=1, sort_keys=True))

# 3. The card check of the application page

icon = QGuiApplication.primaryScreen() and core.QPixmap()
card = BrowserCard("App", "Vendor", "u", "w", "v", icon, icon, ["m"], None)
page = SelectApplicationPage(["Browsers"], [[card]], "none", False, True)
card.ui.appRadioButton.setChecked(True)
page.current_card = None
try:
    page.tab_changed(0)
    ok = page.current_card is card and page.ui.continueButton.isEnabled()
    result(ok, "tab_changed() selects the checked card and enables Continue")
except AssertionError:
    result(False, "tab_changed() selects the checked card (AssertionError)")

# 4. The command that is written to the log

for privileged in (True, False):
    path = write_plugin(
        "log.txt",
        header("x")
        + repo_block(
            "r",
            {
                **REPO_COMMON,
                "unprivileged-check-script": "false" if privileged else "true",
                "install-script": "echo script-with-privileges",
                "install-script-unprivileged": "echo script-without-privileges",
                "purge-script": "echo purge-with-privileges",
                "purge-script-unprivileged": "echo purge-without-privileges",
                "launch-script": "x",
            },
        ),
    )
    repo = core.parse_config_file(path).repo_list[0]
    for mode, word in ((ManageMode.Install, "script"), (ManageMode.Purge, "purge")):
        log = io.StringIO()
        GlobalData.log_file = log
        window = types.SimpleNamespace(
            choose_installation_page=types.SimpleNamespace(manageMode=lambda m=mode: m),
            chosen_repo=repo,
            switch_to_page=lambda page: None,
            show_software_changes_complete=lambda: None,
            arg_filter_switch=present.BrowserChoiceWindow.arg_filter_switch,
            execute_process_completed=lambda *args: None,
            execute_process_output_received=lambda: None,
        )
        present.BrowserChoiceWindow.apply_software_changes(window)
        window.execute_process.waitForFinished(15000)
        want = "Executing command: echo " + word + (
            "-with-privileges" if privileged else "-without-privileges"
        )
        result(
            want in log.getvalue().splitlines(),
            f"{mode.name} with{'' if privileged else 'out'} privileges "
            "logs the command that runs",
            log.getvalue().splitlines()[-1],
        )

shutil.rmtree(WORK, ignore_errors=True)
sys.exit(1 if failures else 0)
