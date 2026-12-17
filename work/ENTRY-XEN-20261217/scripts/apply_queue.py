#!/usr/bin/env python3
import os
import re
import shutil
import subprocess
import sys

src, vmm, out, log = sys.argv[1:5]
if os.path.exists(out):
    shutil.rmtree(out)
shutil.copytree(src, out, symlinks=True)

spec = open(os.path.join(vmm, "xen.spec.in")).read()
patches = sorted((int(m.group(1)), m.group(2))
                 for m in re.finditer(r"^Patch(\d+):\s*(\S+)", spec, re.M))

with open(log, "w") as lf:
    for num, name in patches:
        path = os.path.join(vmm, name)
        if not os.path.exists(path):
            lf.write(f"MISSING {num} {name}\n")
            continue
        text = open(path, encoding="utf-8", errors="replace").read()
        files = sorted(set(re.findall(r"^\+\+\+ b/(\S+)", text, re.M)))
        present = [f for f in files if os.path.exists(os.path.join(out, f))
                   or os.path.isdir(os.path.join(out, os.path.dirname(f)))]
        absent = [f for f in files if f not in present]
        if not present:
            lf.write(f"SKIP-ABSENT {num} {name} files={files}\n")
            continue
        r = subprocess.run(["patch", "-p1", "-F0", "-E", "--forward",
                            "--no-backup-if-mismatch", "-r", "-", "-d", out],
                           input=text, text=True, capture_output=True)
        status = "OK" if r.returncode == 0 else "FAIL"
        lf.write(f"{status} {num} {name} present={len(present)} absent={absent}\n")
        if r.returncode != 0:
            lf.write(r.stdout[-3000:] + r.stderr[-1000:] + "\n")
print(open(log).read()[-6000:])
