# EXP-U39-04 (C5): pt_irq_create_bind() and pt_irq_destroy_bind() (PT_IRQ_TYPE_MSI) dereference NULL desc->msi_desc on a mapped GSI pirq, crashing Xen

## Overview

- **Component:** `Xen x86 HVM passthrough IRQ binding (xen/drivers/passthrough/x86/hvm.c)`
- **Affected versions:** Xen 4.19.6 / Qubes xen-hypervisor-4.19.6-7 (9a0e6ec); also present on upstream xen.git staging fd1959f8f6f5
- **Code location:** `xen/drivers/passthrough/x86/hvm.c:288-415 (pt_irq_create_bind), :602-625 (pt_irq_destroy_bind); staging fd1959f8f6f5 hvm.c:620.`
- **Attacker:** Compromised PV device-model stubdomain (XSM_DM_PRIV) holding GSI permission for a passed-through PCI device (granted by libxl_pci.c on every default sys-net / sys-usb qube)
- **Victim / affected state:** Xen hypervisor (entire host crash via NULL pointer dereference at address 0x2 in guest_mask_msi_irq)
- **Configuration:** Default Qubes OS R4.3.2 (sys-net / sys-usb HVM with PV stubdomain)
- **Boundary:** Device-model stubdomain (XSM_DM_PRIV) -> Xen hypervisor availability (Ring -1 host crash; Xen security DoS, non-QSB availability-only under Qubes threat model)
- **Severity / Kind:** `sec` — medium (Xen security host crash DoS on release builds; non-QSB availability-only under Qubes threat model)
- **Evidence tier:** live: nested Xen 4.19.6-7 (emulated Intel VT-d, KVM, KSM on at L0), debug and release builds, stock vs patched
- **Reproduced live:** `true`
- **Upstream routing:** xen-devel + security@xenproject.org (Xen security host-crash DoS, RFC after Fable 5.2 final patch & council review); tracker-only for Qubes under DoS policy
- **Duplicate check:** Checked submissions.md, tracker/advisories/ (including advisory 37 S1B-01 which covers u.pci.device/intx bounds, not PT_IRQ_TYPE_MSI desc->msi_desc), JUDGE-QUEUE, and EXP-U24 XSA table: zero overlap; bug present on upstream staging fd1959f8f6f5.

## Mechanism and Before/After Result

**Before (stock Xen 4.19.6-7):**
Stubdomain d2 binding e1000e's mapped GSI pirq (20) with XEN_DOMCTL_bind_pt_irq(PT_IRQ_TYPE_MSI, UNMASKED) crashes stock-dbg with Assertion 'MSI_IRQ(desc - irq_desc)' at hvm.c:477 (hvm_migrate_pirq) and crashes stock-rel with FATAL PAGE FAULT at 0x0000000000000002 in guest_mask_msi_irq+0x8/0x20.

**After (patched Xen 4.19.6-7):**
With patch 0005 verifying desc && desc->msi_desc under desc->lock in both pt_irq_create_bind() and pt_irq_destroy_bind(), both patched-dbg and patched-rel refuse the bind cleanly with -22 (-EINVAL).

## Environment and Build Metadata

- **L0 host:** `aws3` (KVM `nested=Y`, `boot_id=b09c74d7-8e85-44e6-8f77-eae7f8c6831a`, `KSM on at L0`, `ksm_run=1`)
- **Hypervisor base:** Xen `RELEASE-4.19.6` (`54ee7c511a`) + `QubesOS/qubes-vmm-xen` `release4.3` (`9a0e6ec`, 80 patches, `4.19.6-7`)
- **Upstream drift check:** Verified present on `xen.git` `staging` `fd1959f8f6f5c9a7cb056eaae65884d9fa4824e4`
- **Stock binaries:** `stock-dbg` (`xen.gz` sha256 `6bc2bba551efb7593114ff7c77e3f0165ce351faed6e6bb873e7a2e25c473d3d`), `stock-rel` (`bb132c07281e3084877990569f1cefd323bfcbc343cef99cdafb8d1ed1f9cdc3`)
- **Patched binaries:** `patched-dbg` (`363ab09110edc3adf3f5cbaa5316558e26fe78a985172ffde495c77445908ddf`), `patched-rel` (`9a193be6fd3c96b9c4b84b207f277ae8759713cf8f96b29469095fbdff7c7087`), `f1-dbg` (`01826132687d9ba7b0a8b6c7b08941f84346450adc0fc8c8e68a40ef70f27c30`)
- **Normal-use regression:** Verified on `patched-dbg` and `patched-rel` with Linux HVM + `e1000e` `00:04.0` (`3 MSI-X vectors`, `3 packets transmitted, 3 packets received, 0% packet loss`, see `logs/reg-patched-dbg.log` and `logs/reg-patched-rel.log`) plus 6/6 assign/deassign cycles and 2,900 MSI-X toggle cycles.

## Prototype Patch and Submission Provenance

- **Prototype patch:** `patch/0005-x86-hvm-verify-desc-msi_desc-in-PT_IRQ_TYPE_MSI-bind.patch`
- **Submission note:** This patch was prototyped and verified during the EXP-U39 exploration lane (models active across lane attempts: Gemini 4 Neon, Gemini 4 Carbon, Kimi K3.1, Claude Opus 5.5, Claude Fable 5.2). Per standing rules (14 Dec 2026), any patch submitted upstream to `xen-devel` or `QubesOS/*` must have its final submission diff and prose authored by a Claude Fable 5.2 lane and reviewed via `qubes-submission-council`.

## Raw Evidence Logs

- `poc/dm5-stock-dbg.log`
- `poc/dm5-patched-dbg.log`
- `poc/dm5-stock-rel.log`
- `poc/dm5-patched-rel.log`
