On R4.4, every `grub2-mkconfig` run with anti-evil-maid installed prints GRUB deprecation warnings, such as "Warning: version_find_latest() is deprecated. Use version_sort() instead." Kernel and Xen updates run `grub2-mkconfig`, so they print the warnings too. On a dom0 with two kernels, one run prints 30 of them. GRUB 2.14 removes these helpers, so with GRUB 2.14 this script will make `grub2-mkconfig` fail.

This PR changes `19_linux_xen_tboot` to sort the Xen list and the kernel list once, newest first, with `version_sort`, and then loop over the result. GRUB's own `20_linux_xen`, which this script was copied from, has worked this way since GRUB commit 32d97497. The code comment explains the two places where it differs from upstream: the `.old` markers, which keep the `.gz` suffix out of the sort, and `tac`, which replaces `version_sort -r` because GRUB 2.06 ignores the option. For the file names that Qubes packages install, the menu order stays the same. The only differences are for names that no Qubes package installs, and they match upstream: an unversioned /boot/xen.gz now comes last instead of first.

<details><summary><strong>Testing and verification</strong></summary>

I built the RPM from this branch and installed it with dnf on R4.4 and R4.3, both running in KVM virtual machines. On R4.4, `grub2-mkconfig` printed 30 deprecation warnings with the shipped package, 0 with the fix, and 30 again after I reinstalled the shipped package. A kernel reinstall with `qubes-dom0-update` went from 30 warnings to 0. On both releases, grub.cfg was byte-identical between the shipped package and the fix, for the installed /boot and for six test layouts. I simulated GRUB 2.14 by deleting the three helpers from a copy of the GRUB 2.12 library: the shipped script then exits with status 127, and the fix writes the same grub.cfg. I didn't test an AEM boot on TPM and TXT hardware, which only reads grub.cfg. Full logs are on the [proof page](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/2463613b56dfd2e5c796afce4f283867abef7ca1/proofs/QubesOS__qubes-antievilmaid__grub-version-sort/README.md).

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
