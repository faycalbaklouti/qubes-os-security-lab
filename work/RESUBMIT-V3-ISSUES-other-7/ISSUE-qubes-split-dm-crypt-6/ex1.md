<!-- https://github.com/rustybird/qubes-split-dm-crypt/issues/5 -->
# After Upgrade to R4.3

Hi there,
some of you may run in an issue when using qvm-block-split under Qubes-4.3

reason is the patch in commit 17f8800 ([QubesOS/qubes-linux-utils@17f8800](https://github.com/QubesOS/qubes-linux-utils/commit/17f88002f704404a451b206bb8fff946737f6a90))
"Hide disks that other udev rules marked as hidden from udisks"

This hides the mounted device in the disp-vm.

As workaround:
`# in DispVM-Template (z. B. fedora-XX), as root: sed -i 's/, ENV{UDISKS_IGNORE}="1"//' /usr/lib/udev/rules.d/00-blockdev-parsing-disabled.rules`

this disabled it in the DispVM.
this keeps a risk when using unknown disk...
