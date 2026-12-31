#!/usr/bin/env python3
"""Run the real qubes-pciback.sh when hiding one of two PCI devices fails.

Usage: pciback_fail_open.py TREE

TREE holds qubes-core-admin-linux. The script runs with stand-ins for the dracut
helpers, lspci, modprobe and systemctl, and /sys is a scratch directory, so no
device of the host is touched. The kernel option lists two devices. The first
cannot be unbound from its driver, the second hides without a problem. Exit
code 1 means the script went on, hid the second device and reported success, so
dom0 would boot with the first device still in use by its own drivers. Exit code
0 means the script stopped with an error, 2 means the setup is wrong.
"""
import os
import subprocess
import sys
import tempfile

tree = os.path.abspath(sys.argv[1])
script = os.path.join(
    tree, "qubes-core-admin-linux/dracut/modules.d/90qubes-pciback/"
    "qubes-pciback.sh")
FIRST = "0000:00:14.0"
SECOND = "0000:00:1f.6"

WRAPPER = """
getargbool() { return 1; }
getarg() { [ "$1" = rd.qubes.hide_pci ] && echo "%s,%s"; return 0; }
lspci() { :; }
modprobe() { :; }
systemctl() { :; }
warn() { echo "WARN: $*" >&2; }
info() { :; }
die() { echo "DIE: $*" >&2; exit 1; }
"""

with tempfile.TemporaryDirectory() as work:
    pci = os.path.join(work, "sys/bus/pci")
    os.makedirs(os.path.join(pci, "devices", FIRST, "driver", "unbind"))
    os.makedirs(os.path.join(pci, "devices", SECOND))
    os.makedirs(os.path.join(pci, "drivers/pciback"))
    os.makedirs(os.path.join(work, "sys/hypervisor"))
    with open(os.path.join(work, "sys/hypervisor/type"), "w") as out:
        out.write("xen\n")
    for name in ("new_slot", "bind"):
        open(os.path.join(pci, "drivers/pciback", name), "w").close()

    with open(script, encoding="utf-8") as src:
        text = src.read().replace("/sys/", work + "/sys/")
    wrapper = os.path.join(work, "run.sh")
    with open(wrapper, "w", encoding="utf-8") as out:
        out.write("#!/bin/bash\n" + WRAPPER % (FIRST, SECOND) + text)
    result = subprocess.run(["bash", wrapper], capture_output=True, text=True,
                            check=False)
    print(result.stderr.replace(work, "TMP"), end="")
    print("exit code", result.returncode)
    with open(os.path.join(pci, "drivers/pciback/bind")) as bound:
        print("bound to pciback: %r" % bound.read())
    if result.returncode == 0:
        sys.exit(1)
    if "DIE: Cannot unbind PCI devices." not in result.stderr:
        sys.exit(2)
    sys.exit(0)
