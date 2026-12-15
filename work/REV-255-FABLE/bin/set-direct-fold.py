#!/usr/bin/env python3
import re
import sys

lane = sys.argv[1]
path = lane + "/pr-body-folds.md"
t = open(path).read()
logs = lane + "/proof-for-publish/QubesOS__qubes-core-admin-linux__255-no-hostonly/logs/direct-boots/"
uuid = "c3d0a33b-7159-4200-a522-4572996039e7"


def sub(old, new, count=1):
    global t
    if t.count(old) != count:
        sys.exit("expected %d of %r, found %d" % (count, old[:70], t.count(old)))
    t = t.replace(old, new)


def boot(name, image, limit):
    log = open(logs + "boot-%s.txt" % name).read().rstrip("\n")
    if ("rd.luks.uuid=luks-" + uuid) not in log or ("initramfs-%s.img" % image) not in log or "```" in log:
        sys.exit("log of %s is not as expected" % name)
    return ('$ python3 bin/run-boot.py "$W" %s "$W/images/initramfs-%s.img" %d "rd.luks.uuid=luks-%s" '
            'disks/mixed-luks.qcow2 disks/mixed-plain.qcow2\n' % (name, image, limit, uuid)) + log


out = open(logs + "run-all-boots.out").read().rstrip("\n")
if "```" in out or out.count(" | as-expected") != 26:
    sys.exit("run-all-boots.out is not as expected")
body = "\n".join([
    "# run-boot.py boots Xen 4.19.6 and kernel 6.18.64 of the 4.3.2 dom0 with one image in QEMU, against test disks.",
    "# A test init on each root reports which root came up. The UKIs (U1-U3) start from OVMF. W is the work directory.",
    '$ bash bin/run-all-boots.sh "$W"',
    out,
    "",
    "# run-all-boots.sh starts each boot with one run-boot.py call. The two boots of the mixed volume group, with their output:",
    boot("L1b-noho-stock-mixed-vg", "noho-stock", 240),
    "",
    boot("L1-noho-patched-mixed-vg", "noho-patched", 200),
])
new = ("<details><summary>More layouts in direct boots (LUKS1, rd.luks.name=, two LUKS PVs, unencrypted, Btrfs, mixed VG)"
       "</summary>\n\n```\n" + body + "\n```\n\n</details>")
pattern = re.compile(r"<details><summary>More layouts in direct boots.*?</details>", re.S)
if len(pattern.findall(t)) != 1:
    sys.exit("direct-boot fold not found exactly once")
t = pattern.sub(lambda m: new, t)

uefi = "# KVM host: lab-boot-uefi.sh 1 (OVMF starts the patched UKI from the UEFI shell)\n"
swap = "### dom0: bash /root/pr255/swap.sh patched\n== swap to patched (dom0 boot_id=66a45971-1f72-4e8f-9d15-df070e115025)\n"
if t.count(swap) != 1 or t.count(uefi) != 1:
    sys.exit("swap block before the UEFI boot not found exactly once")
a = t.index(swap)
b = t.index(uefi)
if not 0 < b - a < 1400:
    sys.exit("unexpected distance between the swap block and the UEFI boot")
t = (t[:a] + "# dom0: swap.sh patched ran again here, with the same output as before the hostonly boot above "
     "(the stock package had been restored after the boots through GRUB)\n\n" + t[b:])

first = "# stock package restored after the boots through GRUB:\n"
after = "# after the boot of the patched UKI from the UEFI shell (E2):\n"
if t.count(first) != 1 or t.count(after) != 1:
    sys.exit("restore blocks not found")
a = t.index(first)
b = t.index(after)
if not 0 < b - a < 1300 or "d2e729ad" not in t[a:b]:
    sys.exit("unexpected first restore block")
t = t[:a] + t[b:]
sub("# stock package restored after the boots from the UEFI shell:",
    "# stock package restored at the end (it was restored the same way once before, after the boots through GRUB):")
sub("# run before signing: signing changes the commit ID in the first line, not the tree",
    "# compare the tree, f35a6e23: signing changes the commit ID in the next line, not the tree")
open(path, "w").write(t)
print("folds: %d characters, %d folds" % (len(t), t.count("<details>")))
