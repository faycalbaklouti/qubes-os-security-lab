# IOMMU basic quarantine zeroes host physical page 0 on second deassign of RMRR or IVMD devices

Restarting a passthrough qube twice on a system whose PCI device has an ACPI RMRR or AMD IVMD region silently zeroes host physical page 0 under default basic IOMMU quarantine. That page holds the real-mode interrupt vector table and low BIOS data.

On the first deassign, Xen builds a quarantine page table for the unity-mapped device and keeps it, but leaves the scratch-page frame number zero because scratch-page quarantine is off. On the second deassign, Xen sees the existing root table and clears frame zero without checking whether it allocated a scratch page. Both Intel VT-d and AMD-Vi share the same code pattern.

## Versions and environment

Tested on Xen 4.19.6 with the Qubes OS 4.3 patch queue (`4.19.6-7`). The same code is present on upstream Xen staging commit `fd1959f8f6f5`. Runs executed in nested Xen under QEMU Q35 KVM with emulated Intel VT-d and `rmrr=0x7ffd9=00:04.0`.

| Build | `xen.gz` SHA-256 prefix |
|---|---|
| Stock debug | `6bc2bba551efb759` |
| Stock release | `bb132c07281e3084` |
| Patched debug | `363ab09110edc3ad` |
| Patched release | `9a193be6fd3c96b9` |

## Before and after

| Run | MFN 0 at boot | MFN 0 after 1st deassign | MFN 0 after 2nd deassign |
|---|---|---|---|
| Stock debug | `0xf000ff53f000ff53 ...` | unchanged | all zeroes (`0x0000000000000000`) |
| Patched debug | `0xf000ff53f000ff53 ...` | unchanged | unchanged |
| Stock release | `0xf000ff53f000ff53 ...` | unchanged | all zeroes (`0x0000000000000000`) |
| Patched release | `0xf000ff53f000ff53 ...` | unchanged | unchanged |

## Must keep working

- Repeated PCI assign and deassign cycles (`6/6`) succeed on patched debug and release builds.
- Normal Linux HVM network passthrough boots with 3 MSI-X vectors and 0% ping loss (`traces/05-regression-patched-release.log`).

## What was not covered

AMD-Vi was verified by source inspection because QEMU 8.2's emulated `amd-iommu` advertises zero address bits in IVRS, causing Xen to ignore `ivmd=` boot parameters. The prototype patch in `patch/` proves the fix here. A dedicated writer will produce the final submission patch before upstream mailing.

## Files

- `traces/01-before-stock-debug.log` and `traces/02-after-patched-debug.log`
- `traces/03-before-stock-release.log` and `traces/04-after-patched-release.log`
- `traces/05-regression-patched-release.log`
- `poc/run_vtd_c7.sh`
- `patch/0007-x86-iommu-avoid-clearing-MFN-0-in-quarantine_init-wh.patch`

Models used: analysis and prototype patches by Gemini 4 Neon, Gemini 4 Carbon, Kimi K3.1, and Claude Opus 5.5, verification by Gemini 4 Neon and Claude Opus 5.5, text by Claude Opus 5.5.
Written with AI assistance.
