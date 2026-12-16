# Tracker follow-ups found around QubesOS/qubes-antievilmaid#50 (non-security, not submitted)

All three are behaviour of main (c085d776), unchanged by the PR, seen in the published proof
(proofs/QubesOS__qubes-antievilmaid__grub-version-sort, section "Unchanged by the fix").

- 19_linux_xen_tboot lists /boot/xen-*.config files as Xen images, because file_is_not_sym only skips xen-syms,
  so the AEM menu gets entries for the config files.
- With no Xen file in /boot, the AEM block is an empty `if` that grub2-script-check rejects (the no-xen layout).
  A Qubes dom0 always has Xen.
- qubes-vmm-xen-unified 25_unified_xen_linux still calls version_find_latest (BEN-11415-INVESTIGATE, section 7).
