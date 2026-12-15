# EXP-U39-08 (C1 / H3): msi_free_irq() unlinks and frees struct msi_desc non-RCU while HVM msixtbl_addr_to_desc() walks pdev->msi_list under msixtbl_rcu_lock only (H3 patch 04-msix-desc-rcu)

## Overview

- **Component:** `Xen x86 MSI / HVM vMSI-X (xen/arch/x86/msi.c, xen/arch/x86/hvm/vmsi.c, xen/arch/x86/include/asm/msi.h)`
- **Affected versions:** Xen 4.19.6 / Qubes xen-hypervisor-4.19.6-7 (9a0e6ec); also present on upstream xen.git staging fd1959f8f6f5
- **Code location:** `xen/arch/x86/msi.c:545-567 (msi_free_irq), :643, :917; xen/arch/x86/hvm/vmsi.c:201-222 (msixtbl_addr_to_desc), :506-525 (msixtbl_write); staging fd1959f8f6f5 msi.c:564.`
- **Attacker:** Unprivileged 2+ vCPU HVM guest (or its stubdomain) with a passed-through MSI-X PCI device (sys-net / sys-usb default)
- **Victim / affected state:** Xen hypervisor (concurrent list walk over list_del() LIST_POISON1 / freed struct msi_desc in Ring -1)
- **Configuration:** Default Qubes OS R4.3.2 (sys-net / sys-usb HVM with >=2 vCPUs and passed-through MSI-X device)
- **Boundary:** HVM guest with PCI passthrough -> Xen hypervisor Ring -1 memory safety (source-verified race; uninstrumented stock did not crash in nested KVM stress runs)
- **Severity / Kind:** `sec` — medium (source-verified UAF/poison-pointer race; H3 RCU patch live-tested end-to-end on VT-d debug+release with zero regressions)
- **Evidence tier:** source-verified + live end-to-end patch verification on nested Xen 4.19.6-7 VT-d (debug + release, KVM, KSM on at L0); stock crash not observed in nested KVM
- **Reproduced live:** `false`
- **Upstream routing:** existing H3-xen-boundary kit 04-msix-desc-rcu (deferred by XK-review-carbon pending nested VT-d MSI-X teardown run; see XK-review-carbon gate note in report)
- **Duplicate check:** Explicitly assigned re-verification of existing H3-xen-boundary kit 04-msix-desc-rcu (post-saturation/p1-xen-419/0013); not yet mailed upstream (held pending nested VT-d run per XK-review-carbon/verdicts.json).

## Mechanism and Before/After Result

**Before (stock Xen 4.19.6-7):**
Source review confirms msi_free_irq() (msi.c:564-566) calls non-RCU list_del(&entry->list) + xfree(entry) while msixtbl_addr_to_desc() (vmsi.c:216) walks entry->pdev->msi_list under rcu_read_lock(&msixtbl_rcu_lock) only, and msixtbl_write() double-reads msi_desc->irq. Under 15,000 direct stubdom map_pirq/unmap_pirq cycles against 3 AP msixtbl_read threads plus 2,900 guest MSI-X toggles (240k+ reads, 4k+ writes), uninstrumented stock-dbg and stock-rel did not hit the narrow nanosecond race window.

**After (patched Xen 4.19.6-7):**
Patch 0001 (H3 04-msix-desc-rcu) switches msi_list mutations to list_add_tail_rcu/list_del_rcu, frees msi_desc via call_rcu(), uses list_for_each_entry_rcu() in msixtbl_addr_to_desc(), and reads msi_desc->irq once with read_atomic(). Verified end-to-end on patched-dbg and patched-rel across all 15,000 stubdom cycles, 2,900 guest toggle cycles, 10 destroy-mid-hammer cycles, 4 destroy-under-interrupt-load cycles, 6/6 assign/deassign cycles, and normal Linux HVM e1000e MSI-X networking (3 MSI-X vectors, 0% packet loss) with zero errors or regressions.

## Environment and Build Metadata

- **L0 host:** `aws3` (KVM `nested=Y`, `boot_id=b09c74d7-8e85-44e6-8f77-eae7f8c6831a`, `KSM on at L0`, `ksm_run=1`)
- **Hypervisor base:** Xen `RELEASE-4.19.6` (`54ee7c511a`) + `QubesOS/qubes-vmm-xen` `release4.3` (`9a0e6ec`, 80 patches, `4.19.6-7`)
- **Upstream drift check:** Verified present on `xen.git` `staging` `fd1959f8f6f5c9a7cb056eaae65884d9fa4824e4`
- **Stock binaries:** `stock-dbg` (`xen.gz` sha256 `6bc2bba551efb7593114ff7c77e3f0165ce351faed6e6bb873e7a2e25c473d3d`), `stock-rel` (`bb132c07281e3084877990569f1cefd323bfcbc343cef99cdafb8d1ed1f9cdc3`)
- **Patched binaries:** `patched-dbg` (`363ab09110edc3adf3f5cbaa5316558e26fe78a985172ffde495c77445908ddf`), `patched-rel` (`9a193be6fd3c96b9c4b84b207f277ae8759713cf8f96b29469095fbdff7c7087`), `f1-dbg` (`01826132687d9ba7b0a8b6c7b08941f84346450adc0fc8c8e68a40ef70f27c30`)
- **Normal-use regression:** Verified on `patched-dbg` and `patched-rel` with Linux HVM + `e1000e` `00:04.0` (`3 MSI-X vectors`, `3 packets transmitted, 3 packets received, 0% packet loss`, see `logs/reg-patched-dbg.log` and `logs/reg-patched-rel.log`) plus 6/6 assign/deassign cycles and 2,900 MSI-X toggle cycles.

## Prototype Patch and Submission Provenance

- **Prototype patch:** `patch/0001-x86-msi-free-MSI-descriptors-via-RCU-H3-C1.patch`
- **Submission note:** This patch was prototyped and verified during the EXP-U39 exploration lane (models active across lane attempts: Gemini 4 Neon, Gemini 4 Carbon, Kimi K3.1, Claude Opus 5.5, Claude Fable 5.2). Per standing rules (14 Dec 2026), any patch submitted upstream to `xen-devel` or `QubesOS/*` must have its final submission diff and prose authored by a Claude Fable 5.2 lane and reviewed via `qubes-submission-council`.

## Raw Evidence Logs

- `poc/h3full-stock-dbg.log`
- `poc/h3full-patched-dbg.log`
- `poc/h3full-stock-rel.log`
- `poc/h3full-patched-rel.log`
- `poc/h3b-stock-dbg.log`
- `poc/h3b-patched-dbg.log`
- `poc/reg-patched-dbg.log`
- `poc/reg-patched-rel.log`
- `poc/c1-stock-rel.log`
