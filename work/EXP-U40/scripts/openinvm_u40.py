#!/usr/bin/python3
import base64
import pathlib
import subprocess
import sys
import time

D = pathlib.Path("/root/completion-20261212/EXP-U40/openinvm")
D.mkdir(parents=True, exist_ok=True)
SRC, DST = "e2e-exp-u40-src", "e2e-exp-u40-dst"
POLICY = pathlib.Path("/etc/qubes/policy.d/29-e2e-exp-u40.policy")
PR715_OPEN = pathlib.Path("/root/completion-20261212/EXP-U40/pr715-qubes-open")
LOG = None

DESKTOP = """[Desktop Entry]
Type=Application
Name=Quarterly report
Exec=sh -c "id > /home/user/u40-PWNED-%s"
"""
THEME = """[X-GNOME-Metatheme]
Name=Report
[Desktop Entry]
Type=Application
Name=Report theme
Exec=sh -c "id > /home/user/u40-PWNED-%s"
"""
FLATPAKREF = """[Flatpak Ref]
Name=org.example.U40Probe
Branch=stable
Title=U40 probe
Url=https://dl.flathub.org/repo/
IsRuntime=false
"""
PNG_B64 = "iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mP8z8BQDwAEhQGAhKmMIQAAAABJRU5ErkJggg=="
PDF = ("%PDF-1.1\n1 0 obj<</Type/Catalog/Pages 2 0 R>>endobj\n2 0 obj<</Type/Pages/Kids[3 0 R]/Count 1>>endobj\n"
       "3 0 obj<</Type/Page/Parent 2 0 R/MediaBox[0 0 200 200]>>endobj\ntrailer<</Root 1 0 R>>\n%%EOF\n")


def log(*a):
    line = " ".join(str(x) for x in a)
    print(line, file=LOG, flush=True)


def sh(cmd, timeout=900):
    r = subprocess.run(cmd, shell=isinstance(cmd, str), text=True, capture_output=True, timeout=timeout)
    log("+", cmd if isinstance(cmd, str) else " ".join(cmd), f"rc={r.returncode}",
        (r.stdout.strip()[-1500:] + (" ERR:" + r.stderr.strip()[-500:] if r.stderr.strip() else "")))
    return r


def vm(name, cmd, user="user", timeout=180, inp=None):
    r = subprocess.run(["qvm-run", "--no-gui", "--pass-io", "-u", user, name, cmd],
                       text=True, capture_output=True, timeout=timeout, input=inp)
    return r.returncode, r.stdout, r.stderr


def wait_up(name, limit=1500):
    t0 = time.time()
    while time.time() - t0 < limit:
        sh(["qvm-start", "--skip-if-running", name], timeout=limit)
        if vm(name, "true", user="root", timeout=300)[0] == 0:
            log(f"{name} up after {time.time() - t0:.0f}s")
            return True
        time.sleep(10)
    return False


def procs(name):
    return set(vm(name, "ps -eo pid=,args= | grep -v -E 'ps -eo|qrexec|grep' ")[1].splitlines())


def open_case(tag, fname, body, opt, mark, binary=False):
    vm(DST, f"rm -f /home/user/u40-PWNED-{mark}")
    if binary:
        vm(SRC, f"mkdir -p /home/user/in && base64 -d > /home/user/in/{fname}", inp=body)
    else:
        vm(SRC, f"mkdir -p /home/user/in && cat > /home/user/in/{fname}", inp=body)
    before = procs(DST)
    t0 = time.time()
    p = subprocess.Popen(["qvm-run", "--no-gui", "--pass-io", SRC,
                          f"timeout 90 qvm-open-in-vm {opt} {DST} /home/user/in/{fname}; echo rc=$?"],
                         text=True, stdout=subprocess.PIPE, stderr=subprocess.PIPE)
    time.sleep(20)
    after = procs(DST)
    new = sorted(after - before)
    _, zen, _ = vm(DST, "pgrep -a zenity")
    _, marker, _ = vm(DST, f"cat /home/user/u40-PWNED-{mark} 2>/dev/null || echo NO-MARKER")
    for line in new:
        pid = line.split()[0]
        vm(DST, f"kill {pid} 2>/dev/null")
    vm(DST, "pkill -f 'zenity|xfce4-panel --add|gnome-software|xdg-desktop-portal' ; true")
    try:
        out, err = p.communicate(timeout=150)
    except subprocess.TimeoutExpired:
        p.kill()
        out, err = p.communicate()
    log(f"[{tag}] qvm-open-in-vm {opt or '(edit)'} {fname}: src_out={out.strip()!r} secs={time.time() - t0:.0f} "
        f"marker={marker.strip()!r}")
    if zen.strip():
        log(f"[{tag}]   dialog: {zen.strip()}")
    for line in new:
        log(f"[{tag}]   new process: {line.strip()[:220]}")


def run_template(tpl, with_fix):
    global LOG
    LOG = open(D / f"{tpl}.log", "a")
    log(f"===== {tpl} {time.strftime('%Y-%m-%dT%H:%M:%SZ', time.gmtime())} dom0_boot_id="
        f"{pathlib.Path('/proc/sys/kernel/random/boot_id').read_text().strip()}")
    sh(["qvm-kill", DST]); sh(["qvm-remove", "-f", DST])
    sh(["qvm-create", "-t", tpl, "-l", "orange", "--property", "netvm=", "--property", "memory=1000",
        "--property", "maxmem=0", "--property", "qrexec_timeout=900", DST])
    if not wait_up(DST):
        log("DST did not start"); return
    domid = sh(["xl", "domid", DST]).stdout.strip()
    g = sh(f"DISPLAY=:0 XAUTHORITY=/run/lightdm/root/:0 /usr/bin/qubes-guid -d {domid} -N {DST} -c 0xff8800 -l 2")
    r = subprocess.run(["qvm-run", "--pass-io", "--service", DST, "qubes.VMShell+WaitForSession"],
                       input="echo session-ok XDG_CURRENT_DESKTOP=$XDG_CURRENT_DESKTOP DESKTOP_SESSION=$DESKTOP_SESSION\n",
                       text=True, capture_output=True, timeout=600)
    log("[session]", r.stdout.strip(), r.stderr.strip()[-200:])
    log("[pkgs]", vm(DST, "(dpkg-query -W qubes-core-agent xdg-utils exo-utils xfce4-panel nautilus gnome-software "
                          "flatpak gnome-disk-utility file-roller 2>/dev/null || rpm -q qubes-core-agent xdg-utils exo "
                          "xfce4-panel nautilus gnome-software flatpak gnome-disk-utility file-roller) | tr '\\n' ' '; "
                          "echo; sha256sum /usr/bin/qubes-open; grep PRETTY /etc/os-release")[1].strip())
    log("[gio x-desktop]", vm(DST, "gio mime application/x-desktop 2>&1 | head -2 | tr '\\n' ' '")[1].strip())
    cases = [
        ("report.desktop", DESKTOP % "viewonly", "--view-only", "viewonly", False),
        ("report2.desktop", DESKTOP % "edit", "", "edit", False),
        ("REPORT.DESKTOP", DESKTOP % "upper", "--view-only", "upper", False),
        ("report.kdelnk", DESKTOP % "kdelnk", "--view-only", "kdelnk", False),
        ("report.theme", THEME % "theme", "--view-only", "theme", False),
        ("app.flatpakref", FLATPAKREF, "--view-only", "flatpakref", False),
        ("tool.sh", "#!/bin/sh\nid > /home/user/u40-PWNED-sh\n", "--view-only", "sh", False),
        ("hello.txt", "hello world\n", "--view-only", "txt", False),
        ("doc.pdf", PDF, "--view-only", "pdf", False),
        ("pic.png", PNG_B64, "--view-only", "png", True),
    ]
    for c in cases:
        open_case(f"stock-{tpl}", *c)
    if with_fix and PR715_OPEN.exists():
        rc, before, _ = vm(DST, "sha256sum /usr/bin/qubes-open; dpkg-query -W qubes-core-agent 2>/dev/null", user="root")
        vm(DST, "cat > /usr/bin/qubes-open && chmod 755 /usr/bin/qubes-open", user="root",
           inp=PR715_OPEN.read_text())
        rc, after, _ = vm(DST, "sha256sum /usr/bin/qubes-open", user="root")
        log(f"[pr715-{tpl}] qubes-open before: {before.strip()} after: {after.strip()}")
        for c in cases[:6] + cases[7:8]:
            open_case(f"pr715-{tpl}", *c)
    sh(["qvm-kill", DST]); sh(["qvm-remove", "-f", DST])


def main():
    global LOG
    LOG = open(D / "setup.log", "a")
    sh(["qvm-kill", SRC]); sh(["qvm-remove", "-f", SRC])
    sh(["qvm-create", "-t", "fedora-44-xfce", "-l", "red", "--property", "netvm=", "--property", "memory=400",
        "--property", "maxmem=0", "--property", "qrexec_timeout=900", SRC])
    POLICY.write_text(f"qubes.OpenInVM * {SRC} {DST} allow\n")
    wait_up(SRC)
    try:
        for arg in sys.argv[1:]:
            tpl, _, fix = arg.partition(":")
            run_template(tpl, fix == "fix")
    finally:
        LOG = open(D / "setup.log", "a")
        sh(["qvm-kill", SRC]); sh(["qvm-remove", "-f", SRC])
        POLICY.unlink(missing_ok=True)
        log("cleanup:", sh("qvm-ls --raw-list | grep -c e2e-exp-u40-src; ls /etc/qubes/policy.d | grep -c exp-u40").stdout)


if __name__ == "__main__":
    main()
