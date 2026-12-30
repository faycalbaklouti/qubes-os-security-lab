#!/usr/bin/env python3
"""Reads the scriptlets of every package that linux-firmware.spec.in builds.

The spec is expanded with rpmspec and the scriptlets come from the package
headers of the expansion, so the macro that holds the initramfs rebuild is
checked as rpm would build it. Needs rpmspec.
"""
import os
import subprocess
import sys

spec = os.path.join(os.environ["REPO_DIR"], "linux-firmware.spec.in")
tmp = os.environ.get("VERIFY_TMP") or None
failed = 0


def scriptlets(fedora):
    text = open(spec, encoding="utf-8").read()
    text = text.replace("@VERSION@", "20261124").replace("@REL@", "1").replace("@CHANGELOG@", "")
    path = os.path.join(tmp or ".", "linux-firmware-expanded.spec")
    open(path, "w", encoding="utf-8").write(text)
    out = subprocess.run(
        ["rpmspec", "-q", "-D", "fedora %d" % fedora, "--qf",
         "<<PKG>>%{name}<<IN>>%{POSTIN}<<TRANS>>%{POSTTRANS}", path],
        check=True, capture_output=True, text=True).stdout
    result = {}
    for record in out.split("<<PKG>>")[1:]:
        name, rest = record.split("<<IN>>")
        postin, posttrans = rest.split("<<TRANS>>")
        result[name] = (postin, posttrans)
    return result


def check(label, ok):
    global failed
    print("    %s   %s" % ("ok  " if ok else "FAIL", label))
    if not ok:
        failed += 1


new, old = scriptlets(41), scriptlets(36)
EARLY = ["amd-ucode-firmware", "amd-gpu-firmware", "intel-gpu-firmware", "nvidia-gpu-firmware"]
rebuild = "dracut -f --kver"
check("linux-firmware still rebuilds the initramfs in %post", rebuild in new["linux-firmware"][0])
for name in EARLY:
    check("%s rebuilds the initramfs in %%posttrans on Fedora 41" % name, rebuild in new[name][1])
check("the update of other firmware does not rebuild the initramfs",
      rebuild not in new["atheros-firmware"][1] + new["atheros-firmware"][0])
check("the subpackages have no scriptlet where linux-firmware requires them (Fedora 36)",
      all(rebuild not in old[name][1] for name in EARLY))
print("    %d checks failed" % failed if failed else "    all checks passed")
sys.exit(1 if failed else 0)
