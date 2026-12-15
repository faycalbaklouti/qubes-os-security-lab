#!/usr/bin/env python3
"""EXP-U34 regression run of qubes-core-agent-linux#715 (from the EXP-U12-ver f01_run.py, lane names): real cross-qube qubes.OpenInVM of .desktop files.

usage: f01_run.py <template> <tag>
Creates e2e-u34-src (sender) and e2e-u34-dst (<template>), allows
qubes.OpenInVM src->dst via a lane policy file, connects qubes-guid for dst,
and sends files with qvm-open-in-vm from src. Cleans everything afterwards
unless KEEP=1.
"""
import os
import pathlib
import subprocess
import sys
import time

TPL = sys.argv[1]
TAG = sys.argv[2]
SRC = "e2e-u34-src"
DST = "e2e-u34-dst"
POLICY = pathlib.Path("/etc/qubes/policy.d/29-e2e-u34-715.policy")


def sh(cmd, check=False, **kw):
    print("+", cmd if isinstance(cmd, str) else " ".join(cmd), flush=True)
    return subprocess.run(cmd, shell=isinstance(cmd, str), text=True,
                          capture_output=True, check=check, **kw)


def vm(name, cmd, user="user", timeout=120, inp=None):
    r = subprocess.run(["qvm-run", "--no-gui", "--pass-io", "-u", user, name, cmd],
                       text=True, capture_output=True, timeout=timeout, input=inp)
    return r.returncode, r.stdout, r.stderr


DESKTOP = """[Desktop Entry]
Type=Application
Name=Quarterly report
Exec=sh -c "id > /home/user/u12v-PWNED-%s"
"""


def main():
    print("=== dom0", sh("hostname").stdout.strip(), "boot_id",
          pathlib.Path("/proc/sys/kernel/random/boot_id").read_text().strip())
    print(sh("rpm -q qubes-core-dom0 xen-runtime").stdout.strip())
    for v in (SRC, DST):
        sh(["qvm-kill", v]); sh(["qvm-remove", "-f", v])
    try:
        sh(["qvm-create", "-t", "fedora-44-xfce", "-l", "red", "--property", "netvm=",
            "--property", "memory=400", "--property", "maxmem=0", SRC], check=True)
        sh(["qvm-create", "-t", TPL, "-l", "orange", "--property", "netvm=",
            "--property", "memory=1000", "--property", "maxmem=0", DST], check=True)
        POLICY.write_text(f"qubes.OpenInVM * {SRC} {DST} allow\n")
        sh(["qvm-start", SRC], check=True)
        sh(["qvm-start", DST], check=True)
        domid = sh(["xl", "domid", DST]).stdout.strip()
        g = sh(f"DISPLAY=:0 XAUTHORITY=/run/lightdm/root/:0 /usr/bin/qubes-guid -d {domid} -N {DST} -c 0xff8800 -l 2")
        print("guid rc", g.returncode, g.stderr[-300:])
        r = subprocess.run(["qvm-run", "--pass-io", "--service", DST, "qubes.VMShell+WaitForSession"],
                           input="echo session-ok XDG_CURRENT_DESKTOP=$XDG_CURRENT_DESKTOP\n",
                           text=True, capture_output=True, timeout=240)
        print("[dst] ", r.stdout.strip(), r.stderr.strip()[-200:])
        print("[dst pkgs]", vm(DST, "(rpm -q qubes-core-agent exo xdg-utils xfce4-panel 2>/dev/null || dpkg-query -W qubes-core-agent exo-utils xdg-utils xfce4-panel) | tr '\\n' ' '; echo; sha256sum /usr/bin/qubes-open; cat /etc/os-release | grep PRETTY")[1].strip())
        print("[dst gio]", vm(DST, "gio mime application/x-desktop 2>&1 | head -3")[1].strip())

        cases = [
            ("report.desktop", "--view-only", "viewonly"),
            ("report2.desktop", "", "edit"),
            ("REPORT.DESKTOP", "--view-only", "upper"),
            ("report.kdelnk", "--view-only", "kdelnk"),
        ]
        for fname, opt, mark in cases:
            body = DESKTOP % mark
            vm(SRC, f"mkdir -p /home/user/in && cat > /home/user/in/{fname}", inp=body)
            vm(DST, "cp -a ~/.config/xfce4/panel ~/.u12v-panel-before 2>/dev/null; ls ~/.config/xfce4/panel 2>/dev/null | wc -l")
            t0 = time.time()
            p = subprocess.Popen(["qvm-run", "--no-gui", "--pass-io", SRC,
                                  f"timeout 60 qvm-open-in-vm {opt} {DST} /home/user/in/{fname}; echo rc=$?"],
                                 text=True, stdout=subprocess.PIPE, stderr=subprocess.PIPE)
            time.sleep(10)
            if os.environ.get("SHOT") and mark == "viewonly":
                pathlib.Path(f"/root/e2e/exp-u12-ver/SHOT-{TAG}-desktop").touch(); time.sleep(20)
            _, zen, _ = vm(DST, "pgrep -a zenity")
            vm(DST, "pkill -f 'zenity|xfce4-panel --add' ; true")
            out, err = p.communicate(timeout=120)
            if zen.strip():
                print(f"[{TAG}]   dst dialog: {zen.strip()}")
            _, m, _ = vm(DST, f"cat /home/user/u12v-PWNED-{mark} 2>/dev/null || echo NO-MARKER")
            _, procs, _ = vm(DST, "ps -eo pid,args | grep -E 'xfce4-panel --add|panel-desktop|mousepad|exo-open|zenity|gedit|xed' | grep -v grep")
            _, pdiff, _ = vm(DST, "diff -r ~/.u12v-panel-before ~/.config/xfce4/panel 2>&1 | head -5; rm -rf ~/.u12v-panel-before")
            print(f"[{TAG}] qvm-open-in-vm {opt or '(edit)'} {fname}: src_out={out.strip()!r} "
                  f"secs={time.time()-t0:.0f} marker={m.strip()!r}")
            if procs.strip():
                print(f"[{TAG}]   dst procs: {procs.strip()}")
            if pdiff.strip():
                print(f"[{TAG}]   panel cfg diff: {pdiff.strip()}")
            vm(DST, "pkill -f 'zenity|mousepad|xfce4-panel --add' ; true", user="user")

        # regression: normal documents
        png_b64 = "iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mP8z8BQDwAEhQGAhKmMIQAAAABJRU5ErkJggg=="
        pdf = ("%PDF-1.1\n1 0 obj<</Type/Catalog/Pages 2 0 R>>endobj\n2 0 obj<</Type/Pages/Kids[3 0 R]/Count 1>>endobj\n"
               "3 0 obj<</Type/Page/Parent 2 0 R/MediaBox[0 0 200 200]>>endobj\ntrailer<</Root 1 0 R>>\n%%EOF\n")
        vm(SRC, "cat > /home/user/in/hello.txt", inp="hello world\n")
        vm(SRC, "cat > /home/user/in/page.html", inp="<html><body>hi</body></html>\n")
        vm(SRC, "cat > /home/user/in/doc.pdf", inp=pdf)
        vm(SRC, "base64 -d > /home/user/in/pic.png", inp=png_b64)
        for fname in ("hello.txt", "page.html", "doc.pdf", "pic.png"):
            p = subprocess.Popen(["qvm-run", "--no-gui", "--pass-io", SRC,
                                  f"timeout 90 qvm-open-in-vm --view-only {DST} /home/user/in/{fname}; echo rc=$?"],
                                 text=True, stdout=subprocess.PIPE, stderr=subprocess.PIPE)
            time.sleep(15)
            _, procs, _ = vm(DST, f"ps -eo pid,args | grep -F {fname} | grep -v -E 'grep|pidwait|qubes-open|sh -c'")
            print(f"[{TAG}] regression {fname}: viewer: {procs.strip()!r}")
            if os.environ.get("SHOT") and fname == "hello.txt":
                pathlib.Path(f"/root/e2e/exp-u12-ver/SHOT-{TAG}-regression").touch(); time.sleep(20)
            for pid in [l.split()[0] for l in procs.splitlines() if l.strip()]:
                vm(DST, f"kill {pid}")
            out, err = p.communicate(timeout=120)
            print(f"[{TAG}] regression {fname}: src_out={out.strip()!r}")
    finally:
        if not os.environ.get("KEEP"):
            for v in (SRC, DST):
                sh(["qvm-kill", v]); sh(["qvm-remove", "-f", v])
            POLICY.unlink(missing_ok=True)
            print("cleanup done:", sh("qvm-ls --raw-list | grep -c e2e-u34-; ls /etc/qubes/policy.d | grep -c e2e-u34-715").stdout.split())


if __name__ == "__main__":
    main()
