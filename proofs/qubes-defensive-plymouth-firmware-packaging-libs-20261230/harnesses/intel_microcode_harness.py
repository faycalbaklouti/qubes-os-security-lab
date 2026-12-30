#!/usr/bin/env python3
"""Runs the %post scriptlet and Makefile.ucode of REPO_DIR in a sandbox.

The scriptlet comes from the expanded spec (rpmspec). Its absolute paths
(/boot, /lib/modules, /etc/default/grub) are moved into a scratch directory,
and dracut, grub2-mkconfig and uname are small stand-ins that log their
arguments. dracut fails for a kernel without /lib/modules/<version>, like the
real one. Makefile.ucode runs on a small archive. Needs rpmspec, make and tar.
"""
import os
import re
import shutil
import subprocess
import sys
import tempfile

repo = os.environ["REPO_DIR"]
root = tempfile.mkdtemp(prefix="microcode", dir=os.environ.get("VERIFY_TMP") or None)
failed = 0


def check(label, ok, detail=""):
    global failed
    print("    %s   %s" % ("ok  " if ok else "FAIL", label))
    if not ok:
        failed += 1
        if detail:
            print("         " + detail)


def write(path, text="", mode=None):
    os.makedirs(os.path.dirname(path), exist_ok=True)
    with open(path, "w") as f:
        f.write(text)
    if mode:
        os.chmod(path, mode)


def post_script():
    text = open(os.path.join(repo, "microcode_ctl.spec.in"), encoding="utf-8").read()
    text = text.replace("@VERSION@", "20261110").replace("@CHANGELOG@", "")
    spec = os.path.join(root, "microcode_ctl.spec")
    write(spec, text)
    out = subprocess.run(["rpmspec", "-q", "--qf", "%{POSTIN}", spec],
                         check=True, capture_output=True, text=True).stdout
    return out


def run_post(name, files, grub=None, running="6.1.0-run"):
    """files: paths below the sandbox root. Returns (dracut calls, grub file text)."""
    sb = os.path.join(root, name)
    for f in files:
        write(os.path.join(sb, f))
    if grub is not None:
        write(os.path.join(sb, "etc/default/grub"), grub)
    log = os.path.join(sb, "dracut.log")
    write(os.path.join(sb, "bin/dracut"),
          '#!/bin/sh\necho "$@" >> %s\n'
          'while [ $# -gt 1 ]; do [ "$1" = --kver ] && kver=$2; shift; done\n'
          '[ -d %s/lib/modules/$kver ] || { echo "dracut: no modules for $kver" >&2; exit 1; }\n'
          'exit 0\n' % (log, sb), 0o755)
    write(os.path.join(sb, "bin/grub2-mkconfig"), "#!/bin/sh\necho grub2-mkconfig >> %s\n" % log, 0o755)
    write(os.path.join(sb, "bin/uname"), "#!/bin/sh\necho %s\n" % running, 0o755)
    script = re.sub(r"(?<![\w$])/(boot|lib/modules|etc/default)", sb + r"/\1", post_script())
    subprocess.run(["sh", "-c", script], env=dict(os.environ, PATH=sb + "/bin:" + os.environ["PATH"]),
                   capture_output=True, text=True)
    calls = open(log).read().splitlines() if os.path.exists(log) else []
    grubtext = open(os.path.join(sb, "etc/default/grub")).read() if grub is not None else None
    return calls, grubtext


# the initramfs of the running kernel is missing, another installed kernel has one
calls, _ = run_post("other-kernel", ["boot/initramfs-5.15.0.img", "lib/modules/5.15.0/.keep"])
check("the initramfs of an installed kernel is rebuilt when the running kernel has none",
      any("--kver 5.15.0" in c for c in calls), "dracut calls: %r" % calls)

# the rescue image has no kernel modules
calls, _ = run_post("rescue", ["boot/initramfs-6.1.0-run.img", "lib/modules/6.1.0-run/.keep",
                               "boot/initramfs-0-rescue-0123abcd.img"])
check("the initramfs of the running kernel is rebuilt", any("--kver 6.1.0-run" in c for c in calls),
      "dracut calls: %r" % calls)
check("an image of no installed kernel, like rescue, is left alone",
      not any("--kver 0-rescue" in c for c in calls), "dracut calls: %r" % calls)

# system installation: no initramfs yet
calls, _ = run_post("installation", ["lib/modules/6.1.0-run/.keep"])
check("no initramfs is generated when none exists", not calls, "dracut calls: %r" % calls)

active = 'GRUB_CMDLINE_XEN_DEFAULT="console=none ucode=scan"\n'
_, g = run_post("grub-commented", [], grub='#GRUB_CMDLINE_XEN_DEFAULT="console=none ucode=scan"\n')
check("a commented ucode=scan does not count as set", g.count("ucode=scan") == 2, "grub: %r" % g)
calls, g = run_post("grub-active", [], grub=active)
check("an active ucode=scan is not added twice", g == active and "grub2-mkconfig" not in calls,
      "grub: %r, calls: %r" % (g, calls))

# Makefile.ucode on an archive with the same file in both directories
arc = os.path.join(root, "arc")
for d, body in (("intel-ucode", "safe"), ("intel-ucode-with-caveats", "caveat")):
    write(os.path.join(arc, "microcode-1", d, "06-4f-01"), body)
subprocess.run(["tar", "czf", os.path.join(root, "microcode-1.tar.gz"), "-C", arc, "microcode-1"], check=True)
build = os.path.join(root, "build")
os.makedirs(build)
shutil.copy(os.path.join(repo, "Makefile.ucode"), os.path.join(build, "Makefile"))
# this tar needs --wildcards to match the member patterns of the Makefile
subprocess.run(["make", "all", "MICROCODE_INTEL=../microcode-1.tar.gz"], cwd=build, check=True,
               capture_output=True, env=dict(os.environ, TAR_OPTIONS="--wildcards"))
found = sorted(n for _, _, names in os.walk(build) for n in names if n != "Makefile")
check("the files that the install target copies have no backup file among them",
      found == ["06-4f-01"], "found: %r" % found)

shutil.rmtree(root)
print("    %d checks failed" % failed if failed else "    all checks passed")
sys.exit(1 if failed else 0)
