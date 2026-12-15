#!/usr/bin/python3
"""Find the smallest set of pool RPMs that installs i3, i3-settings-qubes and awesome on top of a
copy of dom0's RPM database (rpm -U --test --dbpath). Runs inside a Fedora 41 container."""
import glob
import os
import re
import shutil
import subprocess

POOL = sorted(p for p in glob.glob("/w/all/*.rpm") if not p.endswith(".src.rpm"))
TARGETS = ["i3", "i3-settings-qubes", "awesome"]


def qp(path, fmt):
    return subprocess.run(["rpm", "-qp", "--nosignature", "--qf", fmt, path],
                          capture_output=True, text=True).stdout


name_of = {p: qp(p, "%{NAME}") for p in POOL}
provides = {}
for p in POOL:
    out = subprocess.run(["rpm", "-qp", "--nosignature", "--provides", p],
                         capture_output=True, text=True).stdout.splitlines()
    files = subprocess.run(["rpm", "-qpl", "--nosignature", p],
                           capture_output=True, text=True).stdout.splitlines()
    for cap in out:
        provides.setdefault(cap.split(" ")[0], []).append(p)
    for f in files:
        provides.setdefault(f, []).append(p)

chosen = [p for p in POOL if name_of[p] in TARGETS]
for _ in range(40):
    r = subprocess.run(["rpm", "--dbpath", "/w/dom0db", "-U", "--test", "--nosignature"] + chosen,
                       capture_output=True, text=True)
    missing = re.findall(r"^\s+(\S+)(?: [<>=]+ \S+)? is needed by", r.stderr, re.M)
    if r.returncode == 0:
        break
    added = False
    for cap in sorted(set(missing)):
        cands = [p for p in provides.get(cap, []) if p not in chosen]
        if cands:
            chosen.append(cands[0])
            added = True
        else:
            print("UNRESOLVED", cap)
    if not added:
        print(r.stderr)
        break
print("rpm --test rc", r.returncode)
os.makedirs("/w/minset", exist_ok=True)
for p in chosen:
    shutil.copy(p, "/w/minset/")
    print(os.path.basename(p))
