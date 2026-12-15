#!/usr/bin/env python3
import sys

path = sys.argv[1]
t = open(path).read()


def sub(old, new, count=1):
    global t
    if t.count(old) != count:
        sys.exit("expected %d of %r, found %d" % (count, old[:70], t.count(old)))
    t = t.replace(old, new)


sub("<summary>Before: 4.3.26 with the second disk (no-hostonly, hostonly, unified image under UEFI)</summary>",
    "<summary>Before: 4.3.26 with the second disk (no-hostonly initramfs of the UKI, hostonly initramfs, UKI from the UEFI shell)</summary>")
sub("<summary>After: this commit with the second disk (no-hostonly, hostonly, unified image under UEFI)</summary>",
    "<summary>After: this commit with the second disk (no-hostonly initramfs of the UKI, hostonly initramfs, UKI from the UEFI shell)</summary>")
sub("<summary>Reverted: this commit reverted, with the second disk</summary>",
    "<summary>Reverted: this commit reverted, with the second disk (no-hostonly initramfs of the UKI, hostonly initramfs)</summary>")
sub("(GRUB, the stock unified image's no-hostonly initramfs in /boot, second disk attached; passphrase typed over QMP)",
    "(GRUB, the no-hostonly initramfs of the stock UKI in /boot, second disk attached; passphrase typed over QMP)")
sub("(OVMF starts the stock unified image: uki.efi -- <Xen options> -- <dom0 options>)",
    "(OVMF starts the stock UKI from the UEFI shell: uki.efi -- <Xen options> -- <dom0 options>)")
sub("(GRUB, the patched unified image's no-hostonly initramfs in /boot)",
    "(GRUB, the no-hostonly initramfs of the patched UKI in /boot)")
sub("(OVMF starts the patched unified image)", "(OVMF starts the patched UKI from the UEFI shell)")
sub("(GRUB, the reverted unified image's no-hostonly initramfs)", "(GRUB, the no-hostonly initramfs of the reverted UKI)")
sub("# after the patched unified image under UEFI (E2):", "# after the boot of the patched UKI from the UEFI shell (E2):")
sub("The unified images (U1-U3) start from OVMF.", "The UKIs (U1-U3) start from OVMF.")
sub("# a second LVM thin pool on its own disk, a qube on it, after R1 (hostonly) and R2 (no-hostonly):",
    "# a second LVM thin pool on its own disk, created with the package of this commit installed:")
sub("# run on this tree (f35a6e23) before the commit message was last edited; the commit ID in the next line is from then",
    "# run on tree f35a6e23, the tree of this commit")

qube = "### dom0: vgs; bash /root/pr255/qubetest.sh work-pool2 pool2\n"
if t.count(qube) != 2:
    sys.exit("expected two second-pool qube tests")
first = t.index(qube)
second = t.index(qube, first + 1)
r2 = ("# reboot R2: the no-hostonly initramfs of the patched UKI, second disk attached "
      "(dom0 boot_id=633e7492-2fe6-4b3b-b023-06543ebad2bc); then the same qube again:\n")
r1 = ("# reboot R1: the hostonly initramfs of this commit, second disk attached "
      "(dom0 boot_id=b2ca57ce-f47e-4c5d-bf4b-5991b2b5cb1b); then a qube on the second pool:\n")
t = t[:second] + r2 + t[second:]
t = t[:first] + r1 + t[first:]

head = "# stock package restored:\n"
run = '### dom0: bash /root/pr255/swap.sh stock; rpm -q qubes-core-dom0-linux; rpm -V qubes-core-dom0-linux && echo "stock package restored, rpm -V clean"\n'
uefi = "# after the boot of the patched UKI from the UEFI shell (E2):\n"
if t.count(head) != 1 or t.count(run) != 2 or t.count(uefi) != 1:
    sys.exit("restore blocks not as expected")
h = t.index(head)
a = t.index(run, h)
b = t.index(run, a + 1)
end = t.index("```", b)
restore_grub = t[a:b]
restore_uefi = t[b:end]
u = t.index(uefi)
uefi_block = t[u:h]
if "d2e729ad" not in restore_grub or "99e24aad" not in restore_uefi:
    sys.exit("restore blocks are not the two expected boots")
t = (t[:u]
     + "# stock package restored after the boots through GRUB:\n" + restore_grub.rstrip("\n") + "\n\n"
     + uefi_block
     + "# stock package restored after the boots from the UEFI shell:\n" + restore_uefi
     + t[end:])

sub("</details>\n<details>", "</details>\n\n<details>", 5)
open(path, "w").write(t)
print("folds: %d characters, %d folds" % (len(t), t.count("<details>")))
