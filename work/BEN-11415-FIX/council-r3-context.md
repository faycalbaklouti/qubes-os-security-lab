Context for round 3 (patch, revision 2), BEN-11415-FIX.

Revision 2 is commit 6b1dd6085d0e2f268669c7c3bbd79d0dc360c665, tree 448417784ed0aec99668919ade69992e9e74c1d7,
on base c085d776c499618cffbb4de062a43c39dd85920d (main and release4.3). It answers round 2 as recorded in
round-2-RESPONSES.md: the '.old' marker is now '.~2' on every name and '.~1' in place of '.old' (exact reverse
step), the two sort lines stay inline as in upstream 32d97497, and the commit message is rewritten and scoped.

Package: built from the commit with the spec in a Fedora 41 container (rpmbuild, dist .1.fc41.t3 so dnf sees an
upgrade): anti-evil-maid-4.2.1-1.1.fc41.t3.noarch.rpm, sha256 3fa6cf19...; its 19_linux_xen_tboot equals the
commit's file apart from Fedora's shebang rewrite (sha256 b1f1b716...). The same build of unmodified c085d77
reproduces the shipped script (sha256 ff12baec...).

R4.4 dom0 (Qubes 4.4.1 Rdevel, grub2-tools-2.12-1.5.fc41, xen-hypervisor-4.22.0-1.18, kernel 6.18.66-2.qubes.33,
dnf5 <public-ip>, coreutils 9.5-12), same boot for every run:
- Shipped anti-evil-maid-4.2.1-1.1.fc41 (current-testing, signed): one grub2-mkconfig run on the installed /boot
  prints 9/15/6 warnings (version_find_latest/version_test_gt/version_test_numeric); five kernels 18/51/33.
- `qubes-dom0-update --enablerepo=qubes-dom0-current-testing --action=reinstall -y kernel-6.18.66-2.qubes.33.fc41`
  in an 80x24 pty: 180 warnings in the terminal stream (54/90/36, six redraw copies) with the shipped package,
  0 with the fix.
- `dnf --disablerepo='*' upgrade -y` of the fix in an 80x24 pty: 0 warnings, `rpm -V` clean.
- grub2-mkconfig on the installed /boot and seven fixture layouts (five kernels; two Xen releases with X.Y
  aliases; a kernel with a .old copy; xen-hypervisor-debug ~debug files; the X.Y alias; a Xen .old copy; no Xen
  file at all): every grub.cfg byte-identical between the shipped package and the fix; the no-Xen layout is
  rejected by grub2-script-check identically with both (the AEM block is an empty `if`, an existing behaviour).
  /boot/grub2/grub.cfg written by each package's %post has the same sha256 before, after and after the revert.
- GRUB 2.12 library with the three helpers deleted (a simulation of their removal in 2.14): exit 127
  ("line 222: version_find_latest: command not found", no config) with the shipped script; exit 0 and a config
  byte-identical to the normal run with the fix.
- Third arm: `dnf --disablerepo='*' downgrade -y` to the cached signed shipped package: 120 warnings in the dnf
  stream again (36/60/24) and every grub.cfg byte-identical to the first run.

R4.3 dom0 (Qubes 4.3.2, grub2-tools-2.06-8.fc41, whose version_sort runs `LC_ALL=C sort -V` without "$@";
xen-hypervisor-4.19.6-7; shipped anti-evil-maid-4.2.1-1.fc41 from current, signed): 0 warnings with both
packages (GRUB 2.06 doesn't warn); after the upgrade to the same fix RPM and after the downgrade back, all eight
layouts give a grub.cfg byte-identical to the shipped package's.

Order checks on the R4.4 dom0 (old helper against the new expression, every non-empty subset of each pool, plus a
check that each input name comes back exactly once): Xen names Qubes installs 511/511 same; Xen names with .old
copies 255/255; kernel names 127/127; kernel names with .old copies 127/127; no name lost or doubled anywhere. Names
that themselves end in '.~1' (none exist in practice) can sort differently (16 of 63 lists of such names) but are
never lost or doubled. Names Qubes doesn't install: an unversioned /boot/xen.gz moves from first to last;
kernels under other prefixes (/boot/kernel-*, /vmlinuz-*) are ordered by path, as in 20_linux_xen of GRUB.

Lint: `sh -n` passes; `shellcheck -s sh` 70 findings on base, 62 on head, no new kind; both CI shellcheck
commands pass (they don't cover etc/grub.d); style_check --kind shape and --kind commit-msg: 0 failures, 0
warnings. Not tested: an AEM boot with TPM and TXT hardware (none available); the boot reads only grub.cfg,
which is byte-identical in every tested layout.
