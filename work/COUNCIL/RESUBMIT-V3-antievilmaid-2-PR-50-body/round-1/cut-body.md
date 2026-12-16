Kernel and Xen updates on R4.4 print GRUB deprecation warnings when anti-evil-maid is installed. Every `grub2-mkconfig` run prints warnings such as "Warning: version_find_latest() is deprecated. Use version_sort() instead." GRUB 2.14 removed these helpers, so this script will make `grub2-mkconfig` fail there.

`19_linux_xen_tboot` now uses `version_sort` to sort the Xen and kernel lists once each, newest first. The original `20_linux_xen` has done this since GRUB commit 32d97497.  Old-file markers omit spaces so the sort ignores suffixes such as .gz. `tac` reverses the lists because GRUB 2.06 ignores `version_sort -r`. Menu order changes only for names Qubes packages don't install: an unversioned /boot/xen.gz now comes last, and, as in `20_linux_xen`, kernels under several path prefixes are ordered by path first.

<details><summary><strong>Testing and verification</strong></summary>

I built the RPM from this branch and installed it with dnf in R4.4 and R4.3 KVM guests. On R4.4 with two kernels, `grub2-mkconfig` printed 30 warnings before the fix, 0 after and 30 on rollback. A `qubes-dom0-update` kernel reinstall went from 30 to 0. On both releases, grub.cfg was byte-identical with either package for the installed /boot and the test layouts below. To simulate GRUB 2.14, I removed the three helpers from a copy of the GRUB 2.12 library. The shipped script exited 127; the fix wrote the same grub.cfg. An AEM boot on TPM and TXT hardware wasn't tested. Full logs: [proof page](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/2463613b56dfd2e5c796afce4f283867abef7ca1/proofs/QubesOS__qubes-antievilmaid__grub-version-sort/README.md)

</details>

<details><summary>R4.4, warnings per grub2-mkconfig run</summary>

```
$ rpm -q anti-evil-maid
anti-evil-maid-4.2.1-1.1.fc41.noarch
$ grep -o 'is deprecated' shipped/grub2-mkconfig.log | wc -l
30
$ rpm -q anti-evil-maid
anti-evil-maid-4.2.1-1.1.fc41.t3.noarch
$ grep -o 'is deprecated' fix/grub2-mkconfig.log | wc -l
0
$ rpm -q anti-evil-maid
anti-evil-maid-4.2.1-1.1.fc41.noarch
$ grep -o 'is deprecated' shipped-again/grub2-mkconfig.log | wc -l
30
```

</details>

<details><summary>R4.4, the three helpers deleted from the library</summary>

```
shipped: /etc/grub.d/19_linux_xen_tboot: line 222: version_find_latest: command not found
         [exit status 127]
fix:     $ cmp sim/fix.cfg /boot/grub2/grub.cfg && echo identical
         identical
```

</details>

<details><summary>R4.4, grub.cfg of the test layouts, shipped vs fix (same result on R4.3)</summary>

```
alias.cfg: identical, 26465 bytes
debug-xen.cfg: identical, 37641 bytes
five-kernels.cfg: identical, 52926 bytes
no-xen.cfg.new: identical, 5138 bytes
old-kernel.cfg: identical, 35411 bytes
two-xen.cfg: identical, 44467 bytes
xen-old.cfg: identical, 33747 bytes
```

</details>

Fixes QubesOS/qubes-issues#11415

Written with AI assistance: AI models found the cause, wrote the patch and this text, and tested the built package in Qubes OS virtual machines, with nothing checked by hand.
