# DoS: explicit pirq in Multi-MSI map_pirq bypasses validation and panics Xen

A compromised PV device-model stubdomain controlling hypercall arguments for its target domain can crash the Xen host across the stubdomain-to-hypervisor boundary whenever that domain owns an MSI-capable PCI device. Default Qubes OS 4.3 net and USB qubes hit this as a Xen host denial of service. Under the Qubes threat model it is availability-only. On nested Xen 4.19.6-7 debug and release builds, we reproduced the host general protection fault and verified the fix refuses the hypercall cleanly.

Xen only validates the Multi-MSI vector count, interrupt remapping support, and free pirq range when the caller asks Xen to pick a pirq. Passing a valid explicit pirq with a zero entry count skips those checks, allocates zero entries, and triggers a general protection fault inside the hypervisor.

## Versions and environment

Tested on Xen 4.19.6 with the Qubes OS 4.3 patch queue (`4.19.6-7`). The same code is present on upstream Xen staging commit `fd1959f8f6f5`. Runs executed in nested Xen under QEMU Q35 KVM with emulated Intel VT-d.

| Build | `xen.gz` SHA-256 prefix |
|---|---|
| Stock debug | `6bc2bba551efb759` |
| Stock release | `bb132c07281e3084` |
| Patched debug | `363ab09110edc3ad` |
| Patched release | `9a193be6fd3c96b9` |

## Before and after

| Run | Hypercall input | Outcome |
|---|---|---|
| Stock debug | `MULTI_MSI`, `pirq=30`, `entry_nr=0` | Xen panic (`GENERAL PROTECTION FAULT` in `alloc_msi_entry`) |
| Patched debug | `MULTI_MSI`, `pirq=30`, `entry_nr=0` | Host stays up, call refused (`-EDOM`) |
| Stock release | `MULTI_MSI`, `pirq=30`, `entry_nr=0` | Xen panic (`GENERAL PROTECTION FAULT` in `pci_enable_msi`) |
| Patched release | `MULTI_MSI`, `pirq=30`, `entry_nr=0` | Host stays up, call refused (`-EDOM`) |

## Must keep working

- Normal Linux HVM network passthrough boots with 3 MSI-X vectors and 0% ping loss (`traces/05-regression-patched-release.log`).
- Valid Multi-MSI allocations with automatic pirq assignment and two vectors continue to succeed.

## What was not covered

These runs used emulated Intel VT-d under KVM rather than bare-metal hardware. The prototype patch in `patch/` proves the fix here. A dedicated writer will produce the final submission patch before upstream mailing.

## Files

- `traces/01-before-stock-debug.log` and `traces/02-after-patched-debug.log`
- `traces/03-before-stock-release.log` and `traces/04-after-patched-release.log`
- `traces/05-regression-patched-release.log`
- `poc/dmprobe-main.c`
- `patch/0004-x86-irq-validate-MULTI_MSI-count-and-pirq-range-when.patch`

Models used: analysis and prototype patches by Gemini 4 Neon, Gemini 4 Carbon, Kimi K3.1, and Claude Opus 5.5, verification by Gemini 4 Neon and Claude Opus 5.5, text by Claude Opus 5.5.
Written with AI assistance.
