#!/usr/bin/env python3
"""Three-arm test for fwupd contrib/qubes FwupdUpdate._check_updatevm() with a fake `xl` that takes 0.3 s and exits 0.

Usage: check_updatevm_arms.py <fwupd checkout> <patch file>
Arms: upstream as-is (expect False), upstream + patch (expect True), patch reverted (expect False).
"""
import os
import shutil
import subprocess
import sys
import tempfile

repo, patch = os.path.abspath(sys.argv[1]), os.path.abspath(sys.argv[2])
work = tempfile.mkdtemp(prefix="checkvm-")
bindir = os.path.join(work, "bin")
os.makedirs(bindir)
with open(os.path.join(bindir, "xl"), "w") as f:
    f.write("#!/bin/sh\nsleep 0.3\necho 'Name ID Mem VCPUs State Time(s)'\nexit 0\n")
os.chmod(os.path.join(bindir, "xl"), 0o755)
env = dict(os.environ, PATH=bindir + os.pathsep + os.environ["PATH"])

probe = (
    "import sys; sys.path.insert(0, sys.argv[1]); import qubes_fwupd_update as m; "
    "u = m.FwupdUpdate(); u.updatevm = 'sys-firewall'; print(u._check_updatevm())"
)


def arm(label, srcdir):
    out = subprocess.run([sys.executable, "-c", probe, srcdir], env=env, capture_output=True, text=True)
    print(f"{label}: _check_updatevm() -> {out.stdout.strip() or out.stderr.strip()}")


src = os.path.join(work, "src")
shutil.copytree(os.path.join(repo, "contrib/qubes/src"), src)
head = subprocess.run(["git", "-C", repo, "rev-parse", "--short", "HEAD"], capture_output=True, text=True).stdout.strip()
print(f"fwupd {head}, fake xl: sleeps 0.3 s, exits 0 (VM running)")
arm("1 baseline (upstream as-is)", src)
subprocess.run(["patch", "-s", "-p4", "-d", src, "-i", patch], check=True)
arm("2 patched", src)
subprocess.run(["patch", "-s", "-R", "-p4", "-d", src, "-i", patch], check=True)
arm("3 patch reverted", src)
shutil.rmtree(work)
