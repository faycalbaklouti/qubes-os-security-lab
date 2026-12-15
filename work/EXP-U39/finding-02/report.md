# EXP-U39-02 (C2): __pci_enable_msi() calls __pci_disable_msix() without unlinking old_desc, stripping mmio_ro_ranges protection from physical MSI-X table and PBA

## Overview

- **Component:** `Xen x86 MSI/MSI-X (xen/arch/x86/msi.c)`
- **Affected versions:** Xen 4.19.6 / Qubes xen-hypervisor-4.19.6-7 (9a0e6ec); also present on upstream xen.git staging fd1959f8f6f5
- **Code location:** `xen/arch/x86/msi.c:1039-1044 (__pci_enable_msi), :1100-1105 (__pci_enable_msix), :1110-1171 (_pci_cleanup_msix / __pci_disable_msix); staging fd1959f8f6f5 msi.c:1018.`
- **Attacker:** Compromised PV device-model stubdomain (XSM_DM_PRIV, e.g. sys-net-dm) managing a passed-through PCI device supporting both MSI and MSI-X (such as Intel e1000e)
- **Victim / affected state:** Xen hypervisor mmio_ro_ranges read-only protection of the physical MSI-X table and PBA
- **Configuration:** Default Qubes OS R4.3.2 (sys-net / sys-usb HVM with PV stubdomain and dual MSI/MSI-X PCI device)
- **Boundary:** Device-model stubdomain (XSM_DM_PRIV) -> Xen hypervisor mmio_ro_ranges write-protection boundary for physical MSI-X table
- **Severity / Kind:** `sec` — high (Xen security: unprivileged stubdomain strips mmio_ro_ranges and obtains direct _PAGE_RW write access to physical MSI-X table)
- **Evidence tier:** live: nested Xen 4.19.6-7 (emulated Intel VT-d, KVM, KSM on at L0), debug and release builds, stock vs patched
- **Reproduced live:** `true`
- **Upstream routing:** xen-devel + security@xenproject.org (RFC after Fable 5.2 final patch & council review); QubesOS/qubes-vmm-xen tracking
- **Duplicate check:** Checked submissions.md, tracker/advisories/, tracker/proofs/, JUDGE-QUEUE, and EXP-U24 XSA table: zero overlap; bug present on upstream staging fd1959f8f6f5.

## Mechanism and Before/After Result

**Before (stock Xen 4.19.6-7):**
Before switching modes, update_va_mapping(0xfebd0, _PAGE_RW) from stubdom d2 is forced read-only (write_fault=0x800e0003, rw=0). Calling PHYSDEVOP_map_pirq(MSI) while MSI-X is active decrements msix->used_entries to 0 without unlinking old_desc and removes 0xfebd0 from mmio_ro_ranges; subsequent update_va_mapping(_PAGE_RW) succeeds with write_fault=0x0 (rw=1) on both debug and release builds.

**After (patched Xen 4.19.6-7):**
With patch 0002, __pci_enable_msi() and __pci_enable_msix() reject mode switching while descriptors of the other mode remain mapped (-EBUSY / -16). MFN 0xfebd0 remains write-protected (write_fault=0x800e0003, rw=0) on both debug and release builds.

## Environment and Build Metadata

- **L0 host:** `aws3` (KVM `nested=Y`, `boot_id=b09c74d7-8e85-44e6-8f77-eae7f8c6831a`, `KSM on at L0`, `ksm_run=1`)
- **Hypervisor base:** Xen `RELEASE-4.19.6` (`54ee7c511a`) + `QubesOS/qubes-vmm-xen` `release4.3` (`9a0e6ec`, 80 patches, `4.19.6-7`)
- **Upstream drift check:** Verified present on `xen.git` `staging` `fd1959f8f6f5c9a7cb056eaae65884d9fa4824e4`
- **Stock binaries:** `stock-dbg` (`xen.gz` sha256 `6bc2bba551efb7593114ff7c77e3f0165ce351faed6e6bb873e7a2e25c473d3d`), `stock-rel` (`bb132c07281e3084877990569f1cefd323bfcbc343cef99cdafb8d1ed1f9cdc3`)
- **Patched binaries:** `patched-dbg` (`363ab09110edc3adf3f5cbaa5316558e26fe78a985172ffde495c77445908ddf`), `patched-rel` (`9a193be6fd3c96b9c4b84b207f277ae8759713cf8f96b29469095fbdff7c7087`), `f1-dbg` (`01826132687d9ba7b0a8b6c7b08941f84346450adc0fc8c8e68a40ef70f27c30`)
- **Normal-use regression:** Verified on `patched-dbg` and `patched-rel` with Linux HVM + `e1000e` `00:04.0` (`3 MSI-X vectors`, `3 packets transmitted, 3 packets received, 0% packet loss`, see `logs/reg-patched-dbg.log` and `logs/reg-patched-rel.log`) plus 6/6 assign/deassign cycles and 2,900 MSI-X toggle cycles.

## Prototype Patch and Submission Provenance

- **Prototype patch:** `patch/0002-x86-msi-reject-MSI-MSI-X-mode-switch-while-vectors-a.patch`
- **Submission note:** This patch was prototyped and verified during the EXP-U39 exploration lane (models active across lane attempts: Gemini 4 Neon, Gemini 4 Carbon, Kimi K3.1, Claude Opus 5.5, Claude Fable 5.2). Per standing rules (14 Dec 2026), any patch submitted upstream to `xen-devel` or `QubesOS/*` must have its final submission diff and prose authored by a Claude Fable 5.2 lane and reviewed via `qubes-submission-council`.

## Raw Evidence Logs

- `poc/c2-stock-dbg.log`
- `poc/c2-patched-dbg.log`
- `poc/c2-stock-rel.log`
- `poc/c2-patched-rel.log`
