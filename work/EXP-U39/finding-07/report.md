# EXP-U39-07 (F1): msix_capability_init() leaks msix->host_maskall = 1 on five early error returns, permanently breaking subsequent device assignment with -EBUSY

## Overview

- **Component:** `Xen x86 MSI-X (xen/arch/x86/msi.c)`
- **Affected versions:** Xen 4.19.6 / Qubes xen-hypervisor-4.19.6-7 (9a0e6ec); also present on upstream xen.git staging fd1959f8f6f5
- **Code location:** `xen/arch/x86/msi.c:778-908 (msix_capability_init); staging fd1959f8f6f5 msi.c.`
- **Attacker:** Compromised stubdomain or HVM guest (clearing PCI_COMMAND_MEMORY or triggering !msix->table.first / invalid BIR during map_pirq), or Dom0 encountering an MSI-X setup error
- **Victim / affected state:** Future qubes assigned the same PCI device (assign_device permanently returns -EBUSY / -16 until host reboot)
- **Configuration:** Default Qubes OS R4.3.2 on both Intel VT-d and AMD-Vi
- **Boundary:** Device availability across domain lifecycles (reliability / persistent device DoS; non-security under Qubes threat model)
- **Severity / Kind:** `bug` — low-medium (reliability / persistent device DoS until host reboot)
- **Evidence tier:** live: nested Xen 4.19.6-7 on Intel VT-d (debug + release, KVM, KSM on at L0) AND AMD-Vi (QEMU TCG, emulated CPU, not hardware), stock vs patched
- **Reproduced live:** `true`
- **Upstream routing:** xen-devel RFC (after Fable 5.2 final patch & council review); tracker-only for Qubes (code analysis, no user report)
- **Duplicate check:** Checked submissions.md, tracker/advisories/, tracker/proofs/, JUDGE-QUEUE, and EXP-U24 XSA table: zero overlap; bug present on upstream staging fd1959f8f6f5.

## Mechanism and Before/After Result

**Before (stock Xen 4.19.6-7):**
Clearing PCI_COMMAND_MEMORY and calling xc_physdev_map_pirq_msi() fails with -ENXIO (errno=6) as expected, but leaves msix->host_maskall = 1 stuck. Subsequent config writes of 0x0004 read back 0x4004 (MASKALL forced) on VT-d stock-dbg, VT-d stock-rel, and AMD-Vi TCG stock-dbg, and assign_device to a fresh HVM guest fails with -16 (-EBUSY) in f1b-stock-dbg.

**After (patched Xen 4.19.6-7):**
With patch 0011 restoring msix->host_maskall = maskall on all five early error returns, post-error config writes read back 0x0004 cleanly on VT-d (f1-dbg, patched-dbg, patched-rel) and AMD-Vi TCG (patched-dbg), and fresh HVM guest assignment succeeds (create_rc=0).

## Environment and Build Metadata

- **L0 host:** `aws3` (KVM `nested=Y`, `boot_id=b09c74d7-8e85-44e6-8f77-eae7f8c6831a`, `KSM on at L0`, `ksm_run=1`)
- **Hypervisor base:** Xen `RELEASE-4.19.6` (`54ee7c511a`) + `QubesOS/qubes-vmm-xen` `release4.3` (`9a0e6ec`, 80 patches, `4.19.6-7`)
- **Upstream drift check:** Verified present on `xen.git` `staging` `fd1959f8f6f5c9a7cb056eaae65884d9fa4824e4`
- **Stock binaries:** `stock-dbg` (`xen.gz` sha256 `6bc2bba551efb7593114ff7c77e3f0165ce351faed6e6bb873e7a2e25c473d3d`), `stock-rel` (`bb132c07281e3084877990569f1cefd323bfcbc343cef99cdafb8d1ed1f9cdc3`)
- **Patched binaries:** `patched-dbg` (`363ab09110edc3adf3f5cbaa5316558e26fe78a985172ffde495c77445908ddf`), `patched-rel` (`9a193be6fd3c96b9c4b84b207f277ae8759713cf8f96b29469095fbdff7c7087`), `f1-dbg` (`01826132687d9ba7b0a8b6c7b08941f84346450adc0fc8c8e68a40ef70f27c30`)
- **Normal-use regression:** Verified on `patched-dbg` and `patched-rel` with Linux HVM + `e1000e` `00:04.0` (`3 MSI-X vectors`, `3 packets transmitted, 3 packets received, 0% packet loss`, see `logs/reg-patched-dbg.log` and `logs/reg-patched-rel.log`) plus 6/6 assign/deassign cycles and 2,900 MSI-X toggle cycles.

## Prototype Patch and Submission Provenance

- **Prototype patch:** `patch/0011-x86-msi-clear-host_maskall-on-msix_capability_init-error-F1.patch`
- **Submission note:** This patch was prototyped and verified during the EXP-U39 exploration lane (models active across lane attempts: Gemini 4 Neon, Gemini 4 Carbon, Kimi K3.1, Claude Opus 5.5, Claude Fable 5.2). Per standing rules (14 Dec 2026), any patch submitted upstream to `xen-devel` or `QubesOS/*` must have its final submission diff and prose authored by a Claude Fable 5.2 lane and reviewed via `qubes-submission-council`.

## Raw Evidence Logs

- `poc/f1b-stock-dbg.log`
- `poc/f1b-f1-dbg.log`
- `poc/c10v2-stock-dbg.log`
- `poc/c10v2-patched-dbg.log`
- `poc/c10v2-stock-rel.log`
- `poc/c10v2-patched-rel.log`
- `poc/amd-tcg-stock-dbg.log`
- `poc/amd-tcg-patched-dbg.log`
