#!/usr/bin/env python3
import glob
import hashlib
import os
import re
import shutil
import sys

WORK = "/srv/lanes/EXP-U45-01-FABLE-A2/work"
SRC = f"{WORK}/e2e/U45A2"
DST = sys.argv[1]

ROLE_MAP = [
    ("e2e-u45a2-long-target-name-31ch", "longtarget-name-with-31-chars-x"),
    ("e2e-u45a2-lo-", "longtarget-n-"),
    ("e2e-u45a2-mtpl", "fedora-44-mgmt"),
    ("e2e-u45a2-mdvm", "mgmt-dvm"),
    ("e2e-u45a2-mgmt", "mgmtvm"),
    ("e2e-u45a2-mt", "managed"),
    ("e2e-u45a2-store", "backups"),
    ("e2e-u45a2-wk", "work"),
    ("e2e-u45a2-", "test-"),
    ("/root/e2e/U45A2", "/root/run"),
    ("/root/e2e/", "/root/"),
    ("U45A2", "run"),
    ("EXP-U45-01-FABLE-A2", "this run"),
    ("perf3bm", "dom0"),
]
ANSI = re.compile(r"\x1b\[[0-9;]*[A-Za-z]")
BOOT_ID = re.compile(
    r"[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}"
)
OTHER_QUBE = re.compile(r"\be2e-[a-z0-9]+(?:-[a-z0-9]+)*")
SKIP = {"holder.log", "holder.pid", "tests.rc", "tests.done", "09b-runner.out"}
SKIP_DIRS = {"extra44", "xterm44", "policy-backup", "backup"}
EARLIER = {
    "backup-restore.log",
    "restore.first-backup.log",
    "arm-shipped.first-try.log",
    "mgmt-teardown.first-try.log",
    "template.log",
}
RENAME = {
    "mgmt-main.policy-file-root-owned.log": "mgmt-main.policy-setup-failed.log",
    "mgmt-fix.policy-file-root-owned.log": "mgmt-fix.policy-setup-failed.log",
}
EXTRA = [
    (f"{WORK}/build.sh", "build/build-dom0-rpms.sh"),
    (f"{WORK}/build.log", "build/build-dom0-rpms.log"),
    (f"{WORK}/build-vm.sh", "build/build-vm-rpms.sh"),
    (f"{WORK}/build-vm.log", "build/build-vm-rpms.log"),
    (f"{WORK}/lint/black-both-commits.log", "logs/black.log"),
]


def scrub(text, name):
    text = ANSI.sub("", text)
    for old, new in ROLE_MAP:
        text = text.replace(old, new)
    text = BOOT_ID.sub("<boot id>", text)
    text = OTHER_QUBE.sub("other-qube", text)
    if name == "backup.log":
        out, skipping = [], False
        for line in text.splitlines():
            if line.startswith("VMs not selected for backup:"):
                out.append(
                    "VMs not selected for backup: "
                    "(the other qubes on the host, names removed)"
                )
                skipping = True
                continue
            if skipping and line.startswith(" - "):
                continue
            skipping = False
            out.append(line)
        text = "\n".join(out) + "\n"
    return text


def place(rel_dir, name):
    if name in EARLIER:
        rel_dir = os.path.join(rel_dir, "earlier-tries")
    name = RENAME.get(name, name)
    for old, new in ROLE_MAP:
        name = name.replace(old, new)
    return os.path.normpath(os.path.join(DST, rel_dir, name))


def copy_text(src, dst):
    os.makedirs(os.path.dirname(dst), exist_ok=True)
    with open(src, "rb") as fh:
        raw = fh.read()
    try:
        text = raw.decode("utf-8")
    except UnicodeDecodeError:
        shutil.copyfile(src, dst)
        return dst, "binary"
    with open(dst, "w") as fh:
        fh.write(scrub(text, os.path.basename(src)))
    return dst, "text"


if os.path.exists(DST):
    shutil.rmtree(DST)
copied = []
for root, dirs, files in os.walk(SRC):
    dirs[:] = [d for d in dirs if d not in SKIP_DIRS]
    rel = os.path.relpath(root, SRC)
    for f in sorted(files):
        if f not in SKIP:
            copied.append(copy_text(os.path.join(root, f), place(rel, f)))
for src, rel in EXTRA:
    copied.append(copy_text(src, os.path.join(DST, rel)))
for p in sorted(glob.glob(f"{WORK}/out/*.patch")):
    copied.append(
        copy_text(p, os.path.join(DST, "patches", os.path.basename(p)))
    )
sums = []
for p in sorted(glob.glob(f"{WORK}/rpms/*.rpm") + glob.glob(f"{WORK}/rpms44/*.rpm")):
    with open(p, "rb") as fh:
        sums.append(f"{hashlib.sha256(fh.read()).hexdigest()}  {os.path.basename(p)}")
with open(os.path.join(DST, "logs", "rpm-sha256.txt"), "w") as fh:
    fh.write("\n".join(sums) + "\n")
copied.append((os.path.join(DST, "logs", "rpm-sha256.txt"), "text"))

IPV4 = re.compile(r"\b(?:\d{1,3}\.){3}\d{1,3}\b")
leaks, ips = [], set()
for dst, kind in copied:
    if "e2e-u45a2" in dst or "perf3bm" in dst:
        leaks.append((dst, "file name"))
    if kind != "text":
        continue
    with open(dst) as fh:
        text = fh.read()
    for pat in ("e2e-u45a2", "perf3bm", "perf2bm", "EXP-U45", "U45A2", "lanes4",
                "aws2", "aws3", "aws4", "e2e1", "qubes-lab", "/srv/lanes", "<local-dispvm>"):
        if pat in text:
            leaks.append((dst, pat))
    ips.update(IPV4.findall(text))
print(f"copied {len(copied)} files")
print("leaks:", leaks or "none")
print("dotted quads to review:", sorted(ips) or "none")
