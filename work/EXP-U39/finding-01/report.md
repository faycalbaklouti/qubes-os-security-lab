# EXP-U39-01 (C3): Intel VT-d alloc_remap_entry() returns last index of free block instead of start index, overwriting up to nr-1 live IRTEs including Dom0 or other qubes' interrupts

## Overview

- **Component:** `Xen Intel VT-d interrupt remapping (xen/drivers/passthrough/vtd/intremap.c)`
- **Affected versions:** Xen 4.19.6 / Qubes xen-hypervisor-4.19.6-7 (9a0e6ec); also present on upstream xen.git staging fd1959f8f6f5
- **Code location:** `xen/drivers/passthrough/vtd/intremap.c:257-292 (alloc_remap_entry) and :576-578 (msi_msg_to_remap_entry); staging fd1959f8f6f5 intremap.c:255-268. AMD-Vi amd/iommu_intr.c:152 correctly returns i - nr + 1.`
- **Attacker:** Compromised PV device-model stubdomain (XSM_DM_PRIV, e.g. sys-usb-dm or sys-net-dm) with a passed-through PCI device supporting Multi-MSI (msi_maxvec >= 2, such as USB xHCI or NIC/storage controllers)
- **Victim / affected state:** Dom0 and other qubes sharing the same Intel VT-d IOMMU unit's Interrupt Remapping Table
- **Configuration:** Default Qubes OS R4.3.2 on Intel VT-d hardware whenever any passthrough qube holds a Multi-MSI capable PCI device (e.g. sys-usb xHCI)
- **Boundary:** Device-model stubdomain (XSM_DM_PRIV) -> Xen hypervisor VT-d hardware Interrupt Remapping Table -> Dom0 / cross-qube interrupt integrity
- **Severity / Kind:** `sec` — high (Xen security: cross-domain hardware IRTE integrity corruption on Intel VT-d; AMD-Vi verified clean)
- **Evidence tier:** live: nested Xen 4.19.6-7 (emulated Intel VT-d, KVM, KSM on at L0), debug and release builds, stock vs patched
- **Reproduced live:** `true`
- **Upstream routing:** xen-devel + security@xenproject.org (RFC after Fable 5.2 final patch & council review); QubesOS/qubes-vmm-xen tracking
- **Duplicate check:** Checked /srv/qubes-lab/tracker/docs/submissions.md, tracker/advisories/, tracker/proofs/, JUDGE-QUEUE, and EXP-U24 XSA table (XSA-1..551): zero overlap; bug present on upstream staging fd1959f8f6f5.

## Mechanism and Before/After Result

**Before (stock Xen 4.19.6-7):**
On stock debug and release VT-d, unmapping IRTEs 0025..0026 before Dom0's live 00:06.0 IRTE 0027 (SID 0030) and calling PHYSDEVOP_map_pirq(MULTI_MSI, nr=2) on 00:05.0 writes IRTEs 0026 and 0027 (SID 0028), overwriting Dom0's live IRTE 0027 while leaving 0025 unused.

**After (patched Xen 4.19.6-7):**
With patch 0003, alloc_remap_entry() returns i - (nr - 1) and guards nr == 0. MULTI_MSI(nr=2) allocates 0025 and 0026, leaving Dom0's live IRTE 0027 (SID 0030) intact on both debug and release builds.

## Environment and Build Metadata

- **L0 host:** `aws3` (KVM `nested=Y`, `boot_id=b09c74d7-8e85-44e6-8f77-eae7f8c6831a`, `KSM on at L0`, `ksm_run=1`)
- **Hypervisor base:** Xen `RELEASE-4.19.6` (`54ee7c511a`) + `QubesOS/qubes-vmm-xen` `release4.3` (`9a0e6ec`, 80 patches, `4.19.6-7`)
- **Upstream drift check:** Verified present on `xen.git` `staging` `fd1959f8f6f5c9a7cb056eaae65884d9fa4824e4`
- **Stock binaries:** `stock-dbg` (`xen.gz` sha256 `6bc2bba551efb7593114ff7c77e3f0165ce351faed6e6bb873e7a2e25c473d3d`), `stock-rel` (`bb132c07281e3084877990569f1cefd323bfcbc343cef99cdafb8d1ed1f9cdc3`)
- **Patched binaries:** `patched-dbg` (`363ab09110edc3adf3f5cbaa5316558e26fe78a985172ffde495c77445908ddf`), `patched-rel` (`9a193be6fd3c96b9c4b84b207f277ae8759713cf8f96b29469095fbdff7c7087`), `f1-dbg` (`01826132687d9ba7b0a8b6c7b08941f84346450adc0fc8c8e68a40ef70f27c30`)
- **Normal-use regression:** Verified on `patched-dbg` and `patched-rel` with Linux HVM + `e1000e` `00:04.0` (`3 MSI-X vectors`, `3 packets transmitted, 3 packets received, 0% packet loss`, see `logs/reg-patched-dbg.log` and `logs/reg-patched-rel.log`) plus 6/6 assign/deassign cycles and 2,900 MSI-X toggle cycles.

## Prototype Patch and Submission Provenance

- **Prototype patch:** `patch/0003-VT-d-return-start-index-of-contiguous-block-in-alloc.patch`
- **Submission note:** This patch was prototyped and verified during the EXP-U39 exploration lane (models active across lane attempts: Gemini 4 Neon, Gemini 4 Carbon, Kimi K3.1, Claude Opus 5.5, Claude Fable 5.2). Per standing rules (14 Dec 2026), any patch submitted upstream to `xen-devel` or `QubesOS/*` must have its final submission diff and prose authored by a Claude Fable 5.2 lane and reviewed via `qubes-submission-council`.

## Raw Evidence Logs

- `poc/c3-stock-dbg.log`
- `poc/c3-patched-dbg.log`
- `poc/c3-stock-rel.log`
- `poc/c3-patched-rel.log`
