# EXP-U39-05 (C6a/C6b): msixtbl_pt_register() dereferences NULL pdev->msix on MSI-only devices (host crash), and pt_irq_destroy_bind() unconditionally decrements msixtbl_entry->refcnt on gtable==0 unbinds

## Overview

- **Component:** `Xen x86 HVM vMSI-X & passthrough binding (xen/arch/x86/hvm/vmsi.c, xen/drivers/passthrough/x86/hvm.c, xen/arch/x86/include/asm/hvm/irq.h)`
- **Affected versions:** Xen 4.19.6 / Qubes xen-hypervisor-4.19.6-7 (9a0e6ec); also present on upstream xen.git staging fd1959f8f6f5
- **Code location:** `xen/arch/x86/hvm/vmsi.c:687-695 (msixtbl_pt_register), :751-764 (msixtbl_pt_unregister); xen/drivers/passthrough/x86/hvm.c:337, :707; staging fd1959f8f6f5 vmsi.c:594.`
- **Attacker:** Compromised PV device-model stubdomain (XSM_DM_PRIV) when its HVM target holds an MSI-only PCI device (e.g. SATA/AHCI or legacy USB/audio controller) and msixtbl_initialised(d) is true
- **Victim / affected state:** Xen hypervisor (entire host crash via NULL pointer dereference at address 0x0 in msixtbl_pt_register)
- **Configuration:** Qubes OS R4.3.2 HVM qube with PV stubdomain holding an MSI-only PCI device alongside any MSI-X device (or after an MSI-X device initialized msixtbl)
- **Boundary:** Device-model stubdomain (XSM_DM_PRIV) -> Xen hypervisor availability (Ring -1 host crash; Xen security DoS, non-QSB availability-only under Qubes threat model)
- **Severity / Kind:** `sec` — medium (Xen security host crash DoS on release builds for C6a; refcount imbalance bug for C6b)
- **Evidence tier:** live (C6a): nested Xen 4.19.6-7 (emulated Intel VT-d, KVM, KSM on at L0), debug and release builds, stock vs patched; source + regression-tested (C6b)
- **Reproduced live:** `true`
- **Upstream routing:** xen-devel + security@xenproject.org (Xen security host-crash DoS, RFC after Fable 5.2 final patch & council review); tracker-only for Qubes under DoS policy
- **Duplicate check:** Checked submissions.md, tracker/advisories/, tracker/proofs/, JUDGE-QUEUE, and EXP-U24 XSA table: zero overlap (upstream ea87662c fixed atomic_dec_and_test inversion in 4.19.6, not NULL pdev->msix or unconditional unregister on gtable==0).

## Mechanism and Before/After Result

**Before (stock Xen 4.19.6-7):**
Stubdomain d2 mapping plain MSI on MSI-only device 00:06.0 (ich9-ahci) and calling XEN_DOMCTL_bind_pt_irq(PT_IRQ_TYPE_MSI, gtable=0xf2000000) crashes stock-dbg with FATAL PAGE FAULT at 0x0 in msixtbl_pt_register+0xcd/0x1d4 and stock-rel with FATAL PAGE FAULT at 0x0 in msixtbl_pt_register+0x136/0x1b0. Additionally, unbinding any pirq bound with gtable==0 calls msixtbl_pt_unregister() unconditionally.

**After (patched Xen 4.19.6-7):**
With patch 0006 checking msi_desc->msi_attrib.type == PCI_CAP_ID_MSIX && msi_desc->dev && msi_desc->dev->msix in msixtbl_pt_register() and tracking gmsi.msix_registered before calling msixtbl_pt_unregister(), both patched-dbg and patched-rel return -22 (-EINVAL) with zero crash.

## Environment and Build Metadata

- **L0 host:** `aws3` (KVM `nested=Y`, `boot_id=b09c74d7-8e85-44e6-8f77-eae7f8c6831a`, `KSM on at L0`, `ksm_run=1`)
- **Hypervisor base:** Xen `RELEASE-4.19.6` (`54ee7c511a`) + `QubesOS/qubes-vmm-xen` `release4.3` (`9a0e6ec`, 80 patches, `4.19.6-7`)
- **Upstream drift check:** Verified present on `xen.git` `staging` `fd1959f8f6f5c9a7cb056eaae65884d9fa4824e4`
- **Stock binaries:** `stock-dbg` (`xen.gz` sha256 `6bc2bba551efb7593114ff7c77e3f0165ce351faed6e6bb873e7a2e25c473d3d`), `stock-rel` (`bb132c07281e3084877990569f1cefd323bfcbc343cef99cdafb8d1ed1f9cdc3`)
- **Patched binaries:** `patched-dbg` (`363ab09110edc3adf3f5cbaa5316558e26fe78a985172ffde495c77445908ddf`), `patched-rel` (`9a193be6fd3c96b9c4b84b207f277ae8759713cf8f96b29469095fbdff7c7087`), `f1-dbg` (`01826132687d9ba7b0a8b6c7b08941f84346450adc0fc8c8e68a40ef70f27c30`)
- **Normal-use regression:** Verified on `patched-dbg` and `patched-rel` with Linux HVM + `e1000e` `00:04.0` (`3 MSI-X vectors`, `3 packets transmitted, 3 packets received, 0% packet loss`, see `logs/reg-patched-dbg.log` and `logs/reg-patched-rel.log`) plus 6/6 assign/deassign cycles and 2,900 MSI-X toggle cycles.

## Prototype Patch and Submission Provenance

- **Prototype patch:** `patch/0006-x86-vmsi-validate-MSI-X-capability-and-balance-msixt.patch`
- **Submission note:** This patch was prototyped and verified during the EXP-U39 exploration lane (models active across lane attempts: Gemini 4 Neon, Gemini 4 Carbon, Kimi K3.1, Claude Opus 5.5, Claude Fable 5.2). Per standing rules (14 Dec 2026), any patch submitted upstream to `xen-devel` or `QubesOS/*` must have its final submission diff and prose authored by a Claude Fable 5.2 lane and reviewed via `qubes-submission-council`.

## Raw Evidence Logs

- `poc/dm6-stock-dbg.log`
- `poc/dm6-patched-dbg.log`
- `poc/dm6-stock-rel.log`
- `poc/dm6-patched-rel.log`
