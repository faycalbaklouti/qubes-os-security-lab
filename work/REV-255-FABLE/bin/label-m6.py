#!/usr/bin/env python3
import sys

path = sys.argv[1] + "/pr-body-folds.md"
t = open(path).read()
pairs = [
    ("# result of every boot (M = normal boot without the second disk; R1-R3 with the second pool)",
     "# result of every boot (M = normal boot without the second disk; R1-R3 with the second pool; M5 and M6 are from\n"
     "# the UEFI part of the run, which prints no ramdisk size)"),
    ("# stock package restored at the end (it was restored the same way once before, after the boots through GRUB):",
     "# stock package restored at the end, in the dom0 of boot M6, a normal boot from the hostonly initramfs of this commit\n"
     "# (boot_id=99e24aad-...); it was restored the same way once before, after the boots through GRUB:"),
]
for old, new in pairs:
    if t.count(old) != 1:
        sys.exit("expected one %r" % old[:60])
    t = t.replace(old, new)
if "== swap to stock (dom0 boot_id=99e24aad-222d-40b7-91ad-3ec8180fde2d)" not in t:
    sys.exit("the final restore block is not the M6 dom0")
open(path, "w").write(t)
print("labels set")
