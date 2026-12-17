# EXP-U67-02 Benign Verification Evidence

This directory holds non-weaponized source, git-history, and nested VT-d environment evidence only (no active DMA use-after-free exploit).
- Nested Xen `4.19.6-9` release serial log confirming Intel VT-d enabled (`iommu_hap_pt_share`) and PCI device `0000:00:03.0` (`0x1234:0x11e8`): `../../nested/run-4.19.6-9-release/serial.log`
- Source worktrees on `aws`: `../../src/wt-4.19.6-9`, `../../src/wt-4.22.0`, `../../src/wt-stable-4.22`, `../../src/wt-staging`
- Git history commits confirming ordering inversion: `db74dfce1649` (2005, original post-relinquish order) vs `b1ee10be5625` (2021, XSA-380 move into `domain_teardown` before `pci_release_devices` and `iommu_free_pgtables`)
