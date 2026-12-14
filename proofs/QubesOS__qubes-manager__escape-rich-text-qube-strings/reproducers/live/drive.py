#!/usr/bin/python3
"""Drive the real Qubes GUI tools on the dom0 screen with mouse and keyboard input (xdotool),
the way a user does, and record what the screen shows after each step.

usage: drive.py <output dir> <scenario>...
The coordinates are for a 1280x800 screen with the windows moved to fixed places.
"""
import os
import subprocess
import sys
import time

import grab

OUT = sys.argv[1]
START = time.time()
PASSPHRASE = "backup-passphrase"
WHITE = (255, 255, 255)


def log(*parts):
    print("[%7.1f]" % (time.time() - START), *parts, flush=True)


def run(*cmd):
    return subprocess.run(cmd, capture_output=True, text=True, stdin=subprocess.DEVNULL, check=False).stdout.strip()


def in_qube(qube, command, user="user"):
    return run("qvm-run", "--pass-io", "--no-gui", "-q", "-u", user, qube, command)


def calls(qube, service):
    return int(in_qube(qube, "cat /tmp/standin-%s-calls 2>/dev/null | wc -l" % service))


def windows(pid):
    found = {}
    for win in run("xdotool", "search", "--pid", str(pid), "--onlyvisible").split():
        found[run("xdotool", "getwindowname", win)] = win
    return found


def geometry(win):
    values = dict(line.split("=") for line in run("xdotool", "getwindowgeometry", "--shell", win).splitlines())
    return int(values["X"]), int(values["Y"]), int(values["WIDTH"]), int(values["HEIGHT"])


def pixel(x, y):
    colour = grab.capture().pixelColor(x, y)
    return colour.red(), colour.green(), colour.blue()


def shot(name):
    image = grab.capture()
    image.save(os.path.join(OUT, name + ".png"))
    log("SCREEN %s.png  %s" % (name, grab.describe(image)))


def wait_for(what, condition, timeout=300):
    deadline = time.time() + timeout
    while time.time() < deadline:
        result = condition()
        if result:
            return result
        time.sleep(1)
    log("TIMEOUT waiting for", what)
    shot("timeout")
    raise SystemExit(1)


def wait_window(pid, title):
    return wait_for("window '%s'" % title, lambda: windows(pid).get(title))


def wait_white(x, y, what):
    wait_for(what, lambda: pixel(x, y) == WHITE)
    time.sleep(1.5)


def click(x, y, what):
    log("click  (%d, %d)  %s" % (x, y, what))
    run("xdotool", "mousemove", str(x), str(y), "click", "1")
    time.sleep(0.8)


def click_in(win, dx, dy, what):
    x, y, width, height = geometry(win)
    click(x + (dx if dx >= 0 else width + dx), y + (dy if dy >= 0 else height + dy), what)


def type_text(text, what):
    log("type   %r  %s" % (text, what))
    run("xdotool", "type", "--delay", "40", text)
    time.sleep(0.8)


def key(combo, what):
    log("key    %s  %s" % (combo, what))
    run("xdotool", "key", combo)
    time.sleep(0.8)


def start(program, title, x, y, width=None, height=None):
    log("start  %s" % program)
    with open(os.path.join(OUT, os.path.basename(program) + ".stderr"), "ab") as stderr:
        process = subprocess.Popen([program], stdin=subprocess.DEVNULL, stdout=stderr, stderr=stderr)
    win = wait_window(process.pid, title)
    args = ["xdotool", "windowmove", win, str(x), str(y)]
    if width:
        args += ["windowsize", win, str(width), str(height)]
    run(*args, "windowactivate", "--sync", win)
    time.sleep(1.5)
    return process


def finish(process, what):
    try:
        code = process.wait(timeout=30)
    except subprocess.TimeoutExpired:
        process.terminate()
        code = "still running, terminated"
    log("exit   %s: %s" % (what, code))


def capture_box_and_click_ok(pid, title, name):
    box = wait_window(pid, title)
    time.sleep(1.5)
    shot(name)
    click_in(box, -52, -24, "OK in the '%s' box" % title)


def wait_for_qvm_template(what, made):
    wait_for(what + ": query made", lambda: calls("sys-firewall", "search") > made)
    wait_for(what + ": qvm-template ended", lambda: not run("pgrep", "-f", "qvm-template --yes"))


def select_template(prefix, name):
    key("Escape", "(end any earlier keyboard search)")
    type_text(prefix, "(keyboard search in the template list)")
    time.sleep(1.5)
    shot(name)


def start_template_manager():
    in_qube("sys-firewall", "rm -f /run/standin-mode", user="root")
    made = calls("sys-firewall", "search")
    gui = start("/usr/bin/qvm-template-gui", "Qubes Template Manager", 40, 60, 1100, 650)
    wait_for_qvm_template("template list", made)
    wait_white(400, 520, "template list shown")
    click(400, 520, "empty part of the template list")
    return gui


def template_manager():
    gui = start_template_manager()
    shot("template-1-list-and-help-text")
    select_template("debian", "template-2-installed-template")
    select_template("plain", "template-3-plain-description")
    select_template("svg", "template-4-svg-in-description")
    select_template("pdf", "template-5-pdf-in-description")

    log("the UpdateVM now fails template queries and writes to stderr")
    in_qube("sys-firewall", "echo fail > /run/standin-mode", user="root")
    select_template("svg", "template-6-before-install")
    click(916, 657, "Install Template")
    confirm = wait_window(gui.pid, "Template action confirmation")
    made = calls("sys-firewall", "search")
    click_in(confirm, 235, 103, "Install svg-in-description")
    progress = wait_window(gui.pid, "qubes-qube-manager")
    wait_for_qvm_template("template install", made)
    time.sleep(2)
    shot("template-7-failed-install")
    click_in(progress, -52, -24, "Close")
    capture_box_and_click_ok(gui.pid, "Failed to fetch template list!", "template-8-failed-refresh")
    in_qube("sys-firewall", "rm -f /run/standin-mode", user="root")
    time.sleep(1)
    run("wmctrl", "-c", "Qubes Template Manager")
    finish(gui, "qvm-template-gui")


def template_real_repository():
    log("the UpdateVM is now sys-net: its qubes.TemplateSearch is the real one and it reaches the Qubes repositories")
    run("qubes-prefs", "updatevm", "sys-net")
    try:
        gui = start("/usr/bin/qvm-template-gui", "Qubes Template Manager", 40, 60, 1100, 650)
        wait_for("qvm-template ended", lambda: not run("pgrep", "-f", "qvm-template --yes"))
        wait_white(400, 620, "template list shown")
        shot("template-real-repository-1-list")
        click(400, 300, "a row of the template list")
        key("End", "(last template of the list)")
        time.sleep(1.5)
        shot("template-real-repository-2-last-template")
        key("Up", "(the template above it)")
        time.sleep(1.5)
        shot("template-real-repository-3-template-above")
        run("wmctrl", "-c", "Qubes Template Manager")
        finish(gui, "qvm-template-gui")
    finally:
        run("qubes-prefs", "updatevm", "sys-firewall")
        log("the UpdateVM is sys-firewall again:", run("qubes-prefs", "updatevm"))


def template_marker_svg():
    gui = start_template_manager()
    select_template("marker", "template-marker-svg-in-description")
    time.sleep(3)
    code = gui.poll()
    if code is None:
        log("qvm-template-gui is still running")
        run("wmctrl", "-c", "Qubes Template Manager")
        finish(gui, "qvm-template-gui")
    else:
        log("qvm-template-gui has exited by itself, exit code %d%s" % (
            code, " (killed by signal %d)" % -code if code < 0 else ""))
        shot("template-marker-svg-after-exit")


def backup(mode, directory="/home/user"):
    def progress_bar_full():
        red, _green, blue = pixel(900, 116)
        return blue > 180 and red < 120

    in_qube("sys-usb", "rm -f /run/standin-mode; [ %s != hostile ] || echo hostile > /run/standin-mode" % mode,
            user="root")
    gui = start("/usr/bin/qubes-backup", "Qubes Backup", 260, 60)
    shot("backup-%s-1-select-qubes" % mode)
    key("alt+n", "Next")
    click(685, 156, "Backup directory")
    type_text(directory, "")
    click(679, 294, "Encryption passphrase")
    type_text(PASSPHRASE, "")
    click(679, 327, "Confirm passphrase")
    type_text(PASSPHRASE, "")
    click(299, 404, "untick 'Save settings as default backup profile'")
    shot("backup-%s-2-destination" % mode)
    key("alt+n", "Next")
    wait_white(640, 400, "backup summary shown")
    shot("backup-%s-3-summary" % mode)
    key("alt+n", "Next (start the backup)")
    if mode == "normal":
        wait_for("progress bar at 100%", progress_bar_full)
        time.sleep(1.5)
        log("windows:", sorted(windows(gui.pid)))
        shot("backup-normal-4-finished")
    else:
        capture_box_and_click_ok(gui.pid, "Backup error", "backup-%s-4-error-box" % mode)
    key("alt+f", "Finish")
    finish(gui, "qubes-backup")
    in_qube("sys-usb", "rm -f /run/standin-mode", user="root")


def restore(mode, backup_file=None):
    in_qube("sys-usb", "rm -f /run/standin-mode; case %s in hostile-*) echo %s > /run/standin-mode;; esac"
            % (mode, mode), user="root")
    backup_file = backup_file or "/home/user/" + in_qube("sys-usb", "ls /home/user | grep qubes-backup | tail -1")
    gui = start("/usr/bin/qubes-backup-restore", "Qubes Backup Restore", 260, 60)
    click(698, 128, "Qube")
    type_text("sys-usb", "(pick the qube in the list)")
    key("Return", "")
    click(698, 172, "Backup file")
    type_text(backup_file, "")
    click(606, 261, "tick 'Test restore to verify backup integrity'")
    click(690, 387, "Decryption passphrase")
    type_text(PASSPHRASE, "")
    shot("restore-%s-1-source" % mode)
    key("alt+n", "Next (read the backup header)")
    if mode in ("hostile-header", "missing-file"):
        capture_box_and_click_ok(gui.pid, "Restore error!", "restore-%s-2-error-box" % mode)
        run("wmctrl", "-c", "Qubes Backup Restore")
    else:
        wait_white(455, 300, "list of qubes in the backup shown")
        click(637, 212, "'>>' (select all qubes)")
        shot("restore-%s-2-qubes" % mode)
        key("alt+n", "Next")
        wait_white(637, 350, "restore summary shown")
        shot("restore-%s-3-summary" % mode)
        key("alt+n", "Next (start)")
        capture_box_and_click_ok(gui.pid, "Restore qubes", "restore-%s-4-result-box" % mode)
        time.sleep(1)
        shot("restore-%s-5-log" % mode)
        key("alt+f", "Finish")
    finish(gui, "qubes-backup-restore")
    in_qube("sys-usb", "rm -f /run/standin-mode", user="root")


SCENARIOS = {
    "template": template_manager,
    "template-marker-svg": template_marker_svg,
    "template-real-repository": template_real_repository,
    "backup-normal": lambda: backup("normal"),
    "backup-hostile": lambda: backup("hostile"),
    "backup-missing-directory": lambda: backup("missing-directory", "/home/user/no-such-directory"),
    "restore-normal": lambda: restore("normal"),
    "restore-hostile-header": lambda: restore("hostile-header"),
    "restore-missing-file": lambda: restore("missing-file", "/home/user/no-such-backup"),
    "restore-hostile-data": lambda: restore("hostile-data"),
}

os.makedirs(OUT, exist_ok=True)
log("package:", run("rpm", "-q", "qubes-manager"), "| rpm -V lines:", len(run("rpm", "-V", "qubes-manager").splitlines()))
for scenario in sys.argv[2:]:
    log("=== scenario", scenario)
    SCENARIOS[scenario]()
log("=== done")
