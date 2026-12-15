# EXP-U39-10 (C8): pci_clean_dpci_irq() clears pirq_dpci->flags before returning -ERESTART (freeing hvm_irq_dpci while dpci_softirq is still queued), and free_hvm_irq_dpci() leaks girq mappings

## Overview

- **Component:** `Xen x86 HVM passthrough teardown (xen/drivers/passthrough/x86/hvm.c)`
- **Affected versions:** Xen 4.19.6 / Qubes xen-hypervisor-4.19.6-7 (9a0e6ec); also present on upstream xen.git staging fd1959f8f6f5
- **Code location:** `xen/drivers/passthrough/x86/hvm.c:159-162 (free_hvm_irq_dpci), :837 (hvm_dirq_assist), :1013-1063 (pci_clean_dpci_irq / arch_pci_clean_pirqs); staging fd1959f8f6f5 hvm.c:1044.`
- **Attacker:** HVM guest with PCI passthrough destroyed while dpci_softirq is active (or repeatedly created/destroyed with active INTx bindings)
- **Victim / affected state:** Xen hypervisor debug ASSERT_UNREACHABLE() in hvm_dirq_assist() and Xen heap memory leak of hvm_girq_dpci_mapping entries
- **Configuration:** Default Qubes OS R4.3.2 (sys-net / sys-usb HVM destroy with active INTx/MSI bindings)
- **Boundary:** Domain destroy reliability and Xen heap accounting (source-verified; destroy-under-interrupt-load regression tested on patched builds)
- **Severity / Kind:** `bug` — low (domain-destroy softirq teardown race on preemption + Xen heap leak of girq list entries)
- **Evidence tier:** source-verified + patched & regression-tested on nested Xen 4.19.6-7 VT-d (debug + release, destroy-under-interrupt-load x4)
- **Reproduced live:** `false`
- **Upstream routing:** xen-devel RFC bugfix (after Fable 5.2 final patch & council review); tracker-only for Qubes (code analysis, no user report)
- **Duplicate check:** Checked submissions.md, tracker/advisories/, tracker/proofs/, JUDGE-QUEUE, and EXP-U24 XSA table: zero overlap; bug present on upstream staging fd1959f8f6f5.

## Mechanism and Before/After Result

**Before (stock Xen 4.19.6-7):**
In xen/drivers/passthrough/x86/hvm.c:1030-1032, pci_clean_dpci_irq() sets pirq_dpci->flags = 0 before returning -ERESTART when pt_pirq_softirq_active() is true. On pass 2, pt_pirq_iterate() skips entries with flags == 0, so arch_pci_clean_pirqs() immediately clears hvm_domain_irq(d)->dpci and calls free_hvm_irq_dpci() while dpci_softirq is still queued (hitting ASSERT_UNREACHABLE() in hvm_dirq_assist() at hvm.c:837). Additionally, free_hvm_irq_dpci() (hvm.c:159-162) frees dpci without freeing dpci->girq[] entries.

**After (patched Xen 4.19.6-7):**
Patch 0008 keeps HVM_IRQ_DPCI_MAPPED set (so pt_pirq_iterate() revisits the pirq without re-calling pirq_guest_unbind()) until pt_pirq_softirq_active() clears, and frees all dpci->girq[] list entries in free_hvm_irq_dpci(). Verified zero regressions across destroy-under-interrupt-load and all patched-dbg/patched-rel runs.

## Environment and Build Metadata

- **L0 host:** `aws3` (KVM `nested=Y`, `boot_id=b09c74d7-8e85-44e6-8f77-eae7f8c6831a`, `KSM on at L0`, `ksm_run=1`)
- **Hypervisor base:** Xen `RELEASE-4.19.6` (`54ee7c511a`) + `QubesOS/qubes-vmm-xen` `release4.3` (`9a0e6ec`, 80 patches, `4.19.6-7`)
- **Upstream drift check:** Verified present on `xen.git` `staging` `fd1959f8f6f5c9a7cb056eaae65884d9fa4824e4`
- **Stock binaries:** `stock-dbg` (`xen.gz` sha256 `6bc2bba551efb7593114ff7c77e3f0165ce351faed6e6bb873e7a2e25c473d3d`), `stock-rel` (`bb132c07281e3084877990569f1cefd323bfcbc343cef99cdafb8d1ed1f9cdc3`)
- **Patched binaries:** `patched-dbg` (`363ab09110edc3adf3f5cbaa5316558e26fe78a985172ffde495c77445908ddf`), `patched-rel` (`9a193be6fd3c96b9c4b84b207f277ae8759713cf8f96b29469095fbdff7c7087`), `f1-dbg` (`01826132687d9ba7b0a8b6c7b08941f84346450adc0fc8c8e68a40ef70f27c30`)
- **Normal-use regression:** Verified on `patched-dbg` and `patched-rel` with Linux HVM + `e1000e` `00:04.0` (`3 MSI-X vectors`, `3 packets transmitted, 3 packets received, 0% packet loss`, see `logs/reg-patched-dbg.log` and `logs/reg-patched-rel.log`) plus 6/6 assign/deassign cycles and 2,900 MSI-X toggle cycles.

## Prototype Patch and Submission Provenance

- **Prototype patch:** `patch/0008-x86-hvm-pt-re-check-dpci-softirq-after-ERESTART-and-.patch`
- **Submission note:** This patch was prototyped and verified during the EXP-U39 exploration lane (models active across lane attempts: Gemini 4 Neon, Gemini 4 Carbon, Kimi K3.1, Claude Opus 5.5, Claude Fable 5.2). Per standing rules (14 Dec 2026), any patch submitted upstream to `xen-devel` or `QubesOS/*` must have its final submission diff and prose authored by a Claude Fable 5.2 lane and reviewed via `qubes-submission-council`.

## Raw Evidence Logs

- `poc/h3b-stock-dbg.log`
- `poc/h3b-patched-dbg.log`
