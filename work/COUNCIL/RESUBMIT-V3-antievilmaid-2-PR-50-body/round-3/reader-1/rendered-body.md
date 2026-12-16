On R4.4 with anti-evil-maid installed, `grub2-mkconfig` warns on every run, including during kernel and Xen updates: "Warning: version_find_latest() is deprecated. Use version_sort() instead." GRUB 2.14 removed these helpers, so this script will make `grub2-mkconfig` fail there.

`19_linux_xen_tboot` now calls `version_sort` once per Xen and kernel list, newest first. Old-file markers omit spaces so the sort ignores suffixes such as .gz. `tac` reverses the lists because GRUB 2.06 ignores `version_sort -r`. Menu order changes only for names Qubes packages don't install: an unversioned /boot/xen.gz comes last, and kernels under multiple prefixes sort by path first, as in GRUB's `20_linux_xen`.

[collapsed: Testing and verification]

[collapsed: R4.4, warnings per grub2-mkconfig run]

[collapsed: R4.4, three helpers removed]

[collapsed: Test layouts, shipped vs fixed grub.cfg (R4.4 and R4.3 identical)]

Fixes QubesOS/qubes-issues#11415

Written with AI assistance: AI models found the cause, wrote the patch and this text, and tested the built package in Qubes OS virtual machines, with nothing checked by hand.
