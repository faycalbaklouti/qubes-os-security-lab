On R4.4 with anti-evil-maid installed, `grub2-mkconfig` warns on every run, including during kernel and Xen updates: "Warning: version_find_latest() is deprecated. Use version_sort() instead." GRUB 2.14 removed these helpers, so this script will make `grub2-mkconfig` fail there.

`19_linux_xen_tboot` now calls `version_sort` once per Xen and kernel list, newest first. Old-file markers omit spaces so the sort ignores suffixes such as .gz. `tac` reverses the lists because GRUB 2.06 ignores `version_sort -r`. Menu order changes only for names Qubes packages don't install: an unversioned /boot/xen.gz comes last, and kernels under multiple prefixes sort by path first, as in GRUB's `20_linux_xen`.

<details><summary><strong>Testing and verification</strong></summary>

I built and installed this branch's RPM with dnf in R4.4 and R4.3 KVM guests. On R4.4 with two kernels, `grub2-mkconfig` printed 30 warnings before the fix, 0 after and 30 on rollback. A `qubes-dom0-update` kernel reinstall went from 30 to 0. On both releases, grub.cfg was byte-identical before and after for the installed /boot and each test layout. To simulate GRUB 2.14, I removed the three helpers from a copy of the GRUB 2.12 library. The shipped script exited 127, and the fix wrote the same grub.cfg. Untested: AEM boot on TPM and TXT hardware. Full logs: [proof page](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/2463613b56dfd2e5c796afce4f283867abef7ca1/proofs/QubesOS__qubes-antievilmaid__grub-version-sort/README.md)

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

<details><summary>R4.4, three helpers removed</summary>

```
shipped: /etc/grub.d/19_linux_xen_tboot: line 222: version_find_latest: command not found
         [exit status 127]
fix:     $ cmp sim/fix.cfg /boot/grub2/grub.cfg && echo identical
         identical
```

</details>

<details><summary>Test layouts, shipped vs fixed grub.cfg (R4.4 and R4.3 identical)</summary>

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
