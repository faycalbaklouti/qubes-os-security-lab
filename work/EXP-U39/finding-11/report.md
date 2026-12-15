# EXP-U39-11 (C9): msix_capability_init() omits sizeof(unsigned long) when computing msix->pba.last for mmio_ro_ranges

## Overview

- **Component:** `Xen x86 MSI-X (xen/arch/x86/msi.c)`
- **Affected versions:** Xen 4.19.6 / Qubes xen-hypervisor-4.19.6-7 (9a0e6ec); also present on upstream xen.git staging fd1959f8f6f5
- **Code location:** `xen/arch/x86/msi.c:865-868 (msix_capability_init); staging fd1959f8f6f5 msi.c:847.`
- **Attacker:** Compromised stubdomain or HVM guest with a passed-through MSI-X device whose Pending Bit Array (PBA) spans a 4 KiB page boundary beyond pba_paddr + BITS_TO_LONGS(nr_entries) bytes
- **Victim / affected state:** Xen mmio_ro_ranges read-only protection of the trailing MSI-X PBA page(s)
- **Configuration:** Systems passing through a high-vector MSI-X PCI device whose PBA crosses a 4 KiB page boundary (QEMU emulated e1000e/xhci have <= 16 entries, so PBA fits in 8 bytes inside 1 page)
- **Boundary:** Latent mmio_ro_ranges PBA protection under-coverage (8x byte-length under-calculation)
- **Severity / Kind:** `bug` — low (latent 8x PBA size under-calculation for devices with PBA spanning a 4 KiB page boundary)
- **Evidence tier:** source-verified in 4.19.6-7 and staging fd1959f8f6f5 + patched & regression-tested on nested Xen 4.19.6-7 VT-d (debug + release)
- **Reproduced live:** `false`
- **Upstream routing:** xen-devel RFC bugfix (after Fable 5.2 final patch & council review); tracker-only for Qubes (code analysis, no user report)
- **Duplicate check:** Checked submissions.md, tracker/advisories/, tracker/proofs/, JUDGE-QUEUE, and EXP-U24 XSA table: zero overlap; bug present on upstream staging fd1959f8f6f5.

## Mechanism and Before/After Result

**Before (stock Xen 4.19.6-7):**
In xen/arch/x86/msi.c:866-867, msix->pba.last = PFN_DOWN(pba_paddr + BITS_TO_LONGS(msix->nr_entries) - 1) adds an unsigned-long count directly to a byte physical address without multiplying by sizeof(unsigned long) (8 on x86_64). For a device with e.g. 2048 entries (256-byte PBA) starting at page offset 0xfd0, pba_paddr + 32 - 1 stays on the first page while the real PBA extends to offset 0x10d0 on the second page, leaving the second PBA page out of mmio_ro_ranges.

**After (patched Xen 4.19.6-7):**
Patch 0009 multiplies BITS_TO_LONGS(msix->nr_entries) by sizeof(unsigned long) before subtracting 1. Verified builds cleanly and passes all VT-d debug and release passthrough regression tests.

## Environment and Build Metadata

- **L0 host:** `aws3` (KVM `nested=Y`, `boot_id=b09c74d7-8e85-44e6-8f77-eae7f8c6831a`, `KSM on at L0`, `ksm_run=1`)
- **Hypervisor base:** Xen `RELEASE-4.19.6` (`54ee7c511a`) + `QubesOS/qubes-vmm-xen` `release4.3` (`9a0e6ec`, 80 patches, `4.19.6-7`)
- **Upstream drift check:** Verified present on `xen.git` `staging` `fd1959f8f6f5c9a7cb056eaae65884d9fa4824e4`
- **Stock binaries:** `stock-dbg` (`xen.gz` sha256 `6bc2bba551efb7593114ff7c77e3f0165ce351faed6e6bb873e7a2e25c473d3d`), `stock-rel` (`bb132c07281e3084877990569f1cefd323bfcbc343cef99cdafb8d1ed1f9cdc3`)
- **Patched binaries:** `patched-dbg` (`363ab09110edc3adf3f5cbaa5316558e26fe78a985172ffde495c77445908ddf`), `patched-rel` (`9a193be6fd3c96b9c4b84b207f277ae8759713cf8f96b29469095fbdff7c7087`), `f1-dbg` (`01826132687d9ba7b0a8b6c7b08941f84346450adc0fc8c8e68a40ef70f27c30`)
- **Normal-use regression:** Verified on `patched-dbg` and `patched-rel` with Linux HVM + `e1000e` `00:04.0` (`3 MSI-X vectors`, `3 packets transmitted, 3 packets received, 0% packet loss`, see `logs/reg-patched-dbg.log` and `logs/reg-patched-rel.log`) plus 6/6 assign/deassign cycles and 2,900 MSI-X toggle cycles.

## Prototype Patch and Submission Provenance

- **Prototype patch:** `patch/0009-x86-msi-scale-PBA-size-by-sizeof-unsigned-long-for-m.patch`
- **Submission note:** This patch was prototyped and verified during the EXP-U39 exploration lane (models active across lane attempts: Gemini 4 Neon, Gemini 4 Carbon, Kimi K3.1, Claude Opus 5.5, Claude Fable 5.2). Per standing rules (14 Dec 2026), any patch submitted upstream to `xen-devel` or `QubesOS/*` must have its final submission diff and prose authored by a Claude Fable 5.2 lane and reviewed via `qubes-submission-council`.

## Raw Evidence Logs

- `poc/reg-patched-dbg.log`
- `poc/reg-patched-rel.log`
