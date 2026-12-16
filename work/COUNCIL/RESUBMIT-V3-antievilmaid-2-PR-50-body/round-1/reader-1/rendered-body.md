Kernel and Xen updates on R4.4 print GRUB deprecation warnings when anti-evil-maid is installed. Every `grub2-mkconfig` run prints warnings such as "Warning: version_find_latest() is deprecated. Use version_sort() instead." GRUB 2.14 removed these helpers, so this script will make `grub2-mkconfig` fail there.

`19_linux_xen_tboot` now uses `version_sort` to sort the Xen and kernel lists once each, newest first. The original `20_linux_xen` has done this since GRUB commit 32d97497.  Old-file markers omit spaces so the sort ignores suffixes such as .gz. `tac` reverses the lists because GRUB 2.06 ignores `version_sort -r`. Menu order changes only for names Qubes packages don't install: an unversioned /boot/xen.gz now comes last, and, as in `20_linux_xen`, kernels under several path prefixes are ordered by path first.

[collapsed: Testing and verification]

[collapsed: R4.4, warnings per grub2-mkconfig run]

[collapsed: R4.4, the three helpers deleted from the library]

[collapsed: R4.4, grub.cfg of the test layouts, shipped vs fix (same result on R4.3)]

Fixes QubesOS/qubes-issues#11415

Written with AI assistance: AI models found the cause, wrote the patch and this text, and tested the built package in Qubes OS virtual machines, with nothing checked by hand.
