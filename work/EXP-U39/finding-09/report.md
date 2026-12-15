# EXP-U39-09 (C10): deassign_device() leaves stale msixtbl_entry entries in d->arch.hvm.msixtbl_list without owner validation in msixtbl_find_entry()

## Overview

- **Component:** `Xen PCI passthrough & HVM vMSI-X (xen/drivers/passthrough/pci.c, xen/arch/x86/hvm/vmsi.c)`
- **Affected versions:** Xen 4.19.6 / Qubes xen-hypervisor-4.19.6-7 (9a0e6ec); also present on upstream xen.git staging fd1959f8f6f5
- **Code location:** `xen/drivers/passthrough/pci.c:904-969 (deassign_device); xen/arch/x86/hvm/vmsi.c:190-199 (msixtbl_find_entry), :780-805 (msixtbl_pt_cleanup); staging fd1959f8f6f5.`
- **Attacker:** Detached HVM guest whose device-model stubdomain did not invoke unbind_pt_irq before Dom0 deassigned the PCI device (e.g. libxl_pci detach timeout path)
- **Victim / affected state:** New domain assigned the same struct pci_dev (stale msixtbl_entry->pdev points to reassigned pdev; old owner can reach msixtbl_read/write against new owner's msi_list)
- **Configuration:** Live PCI hot-detach from a running HVM qube followed by reassignment to another HVM qube (opt-in workflow; normal destroy runs msixtbl_pt_cleanup)
- **Boundary:** Old PCI-holding HVM qube -> new PCI-holding HVM qube MSI-X masking state (source-verified; partial live proof of xc_deassign_device succeeding with stale entry present)
- **Severity / Kind:** `bug` — low-medium (source-verified cross-domain MSI-X lifetime bug on live detach + reassign without clean stubdom unbind)
- **Evidence tier:** source-verified + partial live VT-d (xc_deassign_device returns 0 while msixtbl_entry remains; libxl xenstore guard blocked raw xl create of guest B without xl pci-detach); patched and regression-tested on VT-d debug + release
- **Reproduced live:** `false`
- **Upstream routing:** xen-devel RFC hardening (after Fable 5.2 final patch & council review); tracker-only for Qubes (code analysis, no user report)
- **Duplicate check:** Checked submissions.md, tracker/advisories/, tracker/proofs/, JUDGE-QUEUE, and EXP-U24 XSA table: zero overlap; bug present on upstream staging fd1959f8f6f5.

## Mechanism and Before/After Result

**Before (stock Xen 4.19.6-7):**
deassign_device() (pci.c:904-969) reassigns pdev to dom_io without removing d's msixtbl_entry, and msixtbl_find_entry() (vmsi.c:190-199) walks msixtbl_list without checking entry->pdev->domain == d (and without list_for_each_entry_rcu). Confirmed live that unmapping pirqs + xc_deassign_device(d3, 00:04.0) returns 0 without clearing msixtbl_entry; full two-guest live masking requires bypassing libxl's xenstore PCI backend state.

**After (patched Xen 4.19.6-7):**
Patch 0010 adds msixtbl_pt_cleanup_pdev(d, pdev) in deassign_device() and switches msixtbl_find_entry() to list_for_each_entry_rcu() with ACCESS_ONCE(entry->pdev->domain) == d. Verified zero regressions across all patched-dbg and patched-rel passthrough and assign/deassign runs.

## Environment and Build Metadata

- **L0 host:** `aws3` (KVM `nested=Y`, `boot_id=b09c74d7-8e85-44e6-8f77-eae7f8c6831a`, `KSM on at L0`, `ksm_run=1`)
- **Hypervisor base:** Xen `RELEASE-4.19.6` (`54ee7c511a`) + `QubesOS/qubes-vmm-xen` `release4.3` (`9a0e6ec`, 80 patches, `4.19.6-7`)
- **Upstream drift check:** Verified present on `xen.git` `staging` `fd1959f8f6f5c9a7cb056eaae65884d9fa4824e4`
- **Stock binaries:** `stock-dbg` (`xen.gz` sha256 `6bc2bba551efb7593114ff7c77e3f0165ce351faed6e6bb873e7a2e25c473d3d`), `stock-rel` (`bb132c07281e3084877990569f1cefd323bfcbc343cef99cdafb8d1ed1f9cdc3`)
- **Patched binaries:** `patched-dbg` (`363ab09110edc3adf3f5cbaa5316558e26fe78a985172ffde495c77445908ddf`), `patched-rel` (`9a193be6fd3c96b9c4b84b207f277ae8759713cf8f96b29469095fbdff7c7087`), `f1-dbg` (`01826132687d9ba7b0a8b6c7b08941f84346450adc0fc8c8e68a40ef70f27c30`)
- **Normal-use regression:** Verified on `patched-dbg` and `patched-rel` with Linux HVM + `e1000e` `00:04.0` (`3 MSI-X vectors`, `3 packets transmitted, 3 packets received, 0% packet loss`, see `logs/reg-patched-dbg.log` and `logs/reg-patched-rel.log`) plus 6/6 assign/deassign cycles and 2,900 MSI-X toggle cycles.

## Prototype Patch and Submission Provenance

- **Prototype patch:** `patch/0010-x86-vmsi-drop-stale-msixtbl-entries-on-deassign-and-.patch`
- **Submission note:** This patch was prototyped and verified during the EXP-U39 exploration lane (models active across lane attempts: Gemini 4 Neon, Gemini 4 Carbon, Kimi K3.1, Claude Opus 5.5, Claude Fable 5.2). Per standing rules (14 Dec 2026), any patch submitted upstream to `xen-devel` or `QubesOS/*` must have its final submission diff and prose authored by a Claude Fable 5.2 lane and reviewed via `qubes-submission-council`.

## Raw Evidence Logs

- `poc/c10v2-stock-dbg.log`
- `poc/c10v2-patched-dbg.log`
