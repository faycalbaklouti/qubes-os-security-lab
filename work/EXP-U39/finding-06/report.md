# EXP-U39-06 (C7): intel_iommu_quarantine_init() and amd_iommu_quarantine_init() zero host physical page MFN 0 on the second deassign_device() of an RMRR or IVMD PCI device under default CONFIG_IOMMU_QUARANTINE_BASIC=y

## Overview

- **Component:** `Xen Intel VT-d & AMD-Vi IOMMU quarantine (xen/drivers/passthrough/vtd/iommu.c, amd/iommu_map.c, x86/iommu.c)`
- **Affected versions:** Xen 4.19.6 / Qubes xen-hypervisor-4.19.6-7 (9a0e6ec); also present on upstream xen.git staging fd1959f8f6f5
- **Code location:** `xen/drivers/passthrough/vtd/iommu.c:3199-3256, xen/drivers/passthrough/amd/iommu_map.c:854-886, xen/drivers/passthrough/x86/iommu.c:533-536; staging fd1959f8f6f5 vtd/iommu.c:3173 & amd/iommu_map.c:848.`
- **Attacker:** No untrusted attacker required; triggered during normal qube stop/restart lifecycle (or repeated PCI detach/attach) on any system whose passed-through device has an ACPI RMRR (Intel) or IVMD (AMD) unity mapping under default CONFIG_IOMMU_QUARANTINE_BASIC=y
- **Victim / affected state:** Host physical page 0 (0x00000000..0x00000fff: BIOS IVT / real-mode low memory used by S3 resume and firmware)
- **Configuration:** Default Qubes OS R4.3.2 build (CONFIG_IOMMU_QUARANTINE_BASIC=y, scratch_page=false) on Intel/AMD hardware with RMRR/IVMD on a passed-through PCI device (common on laptop USB controllers)
- **Boundary:** Host hypervisor physical memory integrity (not cross-qube attacker controlled, so bug rather than sec unless combined with attacker-triggered qube restart, e.g. USB/NIC RMRR)
- **Severity / Kind:** `bug` — medium (functional / host low-memory integrity corruption on every second deassign of an RMRR/IVMD device)
- **Evidence tier:** live (Intel VT-d): nested Xen 4.19.6-7 (KVM, KSM on at L0), debug and release builds, stock vs patched via QEMU HMP xp /8gx 0x0; source-equivalent (AMD-Vi: QEMU 8.2 amd-iommu IVRS PASize=0 rejects ivmd= CLI)
- **Reproduced live:** `true`
- **Upstream routing:** xen-devel RFC (after Fable 5.2 final patch & council review); QubesOS/qubes-vmm-xen tracker-only unless linked to an existing S3-resume/RMRR user issue
- **Duplicate check:** Checked submissions.md, tracker/advisories/, tracker/proofs/ (including XKe2e2 xen-vtd-fault-regs-rmrr which touches dmar.h RMRR macro only), JUDGE-QUEUE, and EXP-U24 XSA table: zero overlap; bug present on upstream staging fd1959f8f6f5.

## Mechanism and Before/After Result

**Before (stock Xen 4.19.6-7):**
With rmrr=0x7ffd9=00:04.0 under default CONFIG_IOMMU_QUARANTINE_BASIC=y, physical MFN 0 holds BIOS IVT vectors (0xf000ff53f000ff53 ...) at boot and after 1st deassign (xl pci-assignable-add). Immediately after the 2nd deassign (destroying guest #1), QEMU HMP xp /8gx 0x0 reads all zeroes (0x0000000000000000) across physical page 0 on both stock-dbg and stock-rel.

**After (patched Xen 4.19.6-7):**
With patch 0007 initializing pdev->arch.leaf_mfn = INVALID_MFN in arch_pci_init_pdev() and guarding clear_domain_page() with scratch_page && !mfn_eq(pdev->arch.leaf_mfn, INVALID_MFN) in both VT-d and AMD-Vi quarantine_init(), physical MFN 0 stays byte-for-byte intact across 3 deassign cycles on both patched-dbg and patched-rel.

## Environment and Build Metadata

- **L0 host:** `aws3` (KVM `nested=Y`, `boot_id=b09c74d7-8e85-44e6-8f77-eae7f8c6831a`, `KSM on at L0`, `ksm_run=1`)
- **Hypervisor base:** Xen `RELEASE-4.19.6` (`54ee7c511a`) + `QubesOS/qubes-vmm-xen` `release4.3` (`9a0e6ec`, 80 patches, `4.19.6-7`)
- **Upstream drift check:** Verified present on `xen.git` `staging` `fd1959f8f6f5c9a7cb056eaae65884d9fa4824e4`
- **Stock binaries:** `stock-dbg` (`xen.gz` sha256 `6bc2bba551efb7593114ff7c77e3f0165ce351faed6e6bb873e7a2e25c473d3d`), `stock-rel` (`bb132c07281e3084877990569f1cefd323bfcbc343cef99cdafb8d1ed1f9cdc3`)
- **Patched binaries:** `patched-dbg` (`363ab09110edc3adf3f5cbaa5316558e26fe78a985172ffde495c77445908ddf`), `patched-rel` (`9a193be6fd3c96b9c4b84b207f277ae8759713cf8f96b29469095fbdff7c7087`), `f1-dbg` (`01826132687d9ba7b0a8b6c7b08941f84346450adc0fc8c8e68a40ef70f27c30`)
- **Normal-use regression:** Verified on `patched-dbg` and `patched-rel` with Linux HVM + `e1000e` `00:04.0` (`3 MSI-X vectors`, `3 packets transmitted, 3 packets received, 0% packet loss`, see `logs/reg-patched-dbg.log` and `logs/reg-patched-rel.log`) plus 6/6 assign/deassign cycles and 2,900 MSI-X toggle cycles.

## Prototype Patch and Submission Provenance

- **Prototype patch:** `patch/0007-x86-iommu-avoid-clearing-MFN-0-in-quarantine_init-wh.patch`
- **Submission note:** This patch was prototyped and verified during the EXP-U39 exploration lane (models active across lane attempts: Gemini 4 Neon, Gemini 4 Carbon, Kimi K3.1, Claude Opus 5.5, Claude Fable 5.2). Per standing rules (14 Dec 2026), any patch submitted upstream to `xen-devel` or `QubesOS/*` must have its final submission diff and prose authored by a Claude Fable 5.2 lane and reviewed via `qubes-submission-council`.

## Raw Evidence Logs

- `poc/c7vtd-stock-dbg.log`
- `poc/c7vtd-patched-dbg.log`
- `poc/c7vtd-stock-rel.log`
- `poc/c7vtd-patched-rel.log`
