
import re, os, sys
base = "/srv/lanes/xenwave/trees/r44"
files = []
for d in ["xen/drivers/passthrough", "xen/drivers/vpci", "xen/arch/x86/msi.c", "xen/arch/x86/physdev.c", "xen/arch/x86/irq.c", "xen/drivers/pci", "xen/arch/x86/hvm/vmsi.c", "xen/arch/x86/domctl.c", "xen/common/domctl.c"]:
    p = os.path.join(base, d)
    if os.path.isfile(p):
        files.append(p)
    else:
        for root, _, fs in os.walk(p):
            for f in fs:
                if f.endswith(".c"):
                    files.append(os.path.join(root, f))
for f in sorted(files):
    lines = open(f, errors="replace").read().split("\n")
    unlocked_at = None
    depth_fn = 0
    for i, l in enumerate(lines):
        if re.match(r"^[a-zA-Z].*\(", l) and not l.rstrip().endswith(";"):
            unlocked_at = None
        if "pcidevs_unlock()" in l:
            unlocked_at = i
            continue
        if "pcidevs_lock()" in l or l.startswith("}"):
            unlocked_at = None
            continue
        if unlocked_at is not None and re.search(r"\bpdev->|\bpdev\b\)|&pdev->sbdf|pdev, |\(pdev\)", l) and i - unlocked_at < 25:
            print(os.path.relpath(f, base) + ":" + str(i+1) + ": [unlock at " + str(unlocked_at+1) + "] " + l.strip()[:150])
