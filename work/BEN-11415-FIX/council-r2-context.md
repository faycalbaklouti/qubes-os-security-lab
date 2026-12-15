Context for round 2 (patch), BEN-11415-FIX.

The patch is option C' from PLAN.md, chosen after round 1 (see round-1 RESPONSES.md). Measurements so far, on the
private R4.4 lab dom0 (grub2-tools-2.12-1.5.fc41, anti-evil-maid-4.2.1-1.1.fc41 installed from current-testing):

- Prototype file with the same code lines as the commit (only the comment wording differs), bind-mounted over the
  installed /etc/grub.d/19_linux_xen_tboot: 0 deprecation warnings and a grub.cfg byte-identical to the shipped
  package's for seven /boot layouts: installed, five-kernels, two-xen (with X.Y aliases), old-kernel (a .old copy),
  debug-xen (~debug files from xen-hypervisor-debug), alias, xen-old (xen-X.Y.Z.gz.old).
- Order checks against the old helper (same dom0): 511/511 subsets of the Xen names Qubes installs; 255/255 Xen lists
  and 127/127 kernel lists with .old copies; the only difference found is /boot/xen.gz (from Xen's make install,
  deleted by the Qubes Xen package), which moves from first to last.
- shellcheck -s sh on the file: 70 findings on the base, 62 on the head, no new kind. Both CI shellcheck commands
  pass (they don't cover etc/grub.d). sh -n passes. style_check --kind shape: 0 failures, 0 warnings.
- Pending: the RPM built from this commit installed with dnf on R4.4 and on a private R4.3 lab (GRUB 2.06), the
  kernel reinstall from the issue, the GRUB 2.14 library simulation, and the third arm.
