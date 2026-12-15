# Intel VT-d Multi-MSI IRTE allocation overwrites live adjacent IRTEs

A compromised PV device-model stubdomain can overwrite live Intel VT-d interrupt remapping entries belonging to dom0 or another qube. It controls hypercall arguments for its passed-through PCI device across the stubdomain-to-hypervisor boundary. Default Qubes OS 4.3 installs on Intel VT-d hardware hit this whenever a passed-through device supports Multi-MSI, such as an xHCI USB controller. On nested Xen 4.19.6-7 debug and release builds, we showed the stubdomain overwriting a live dom0 IRTE and verified the fix keeps it intact.

The allocator scans for contiguous free entries and stops at the last free slot. The function returns that last index instead of the start of the free block. The caller then writes the full block forward from that index, overwriting active entries after the gap with the stubdomain device's source ID and vector. AMD-Vi does not share this bug because its allocator already returns the start index.

## Versions and environment

Tested on Xen 4.19.6 with the Qubes OS 4.3 patch queue (`4.19.6-7`). The same code is present on upstream Xen staging commit `fd1959f8f6f5`. Runs executed in nested Xen under QEMU Q35 KVM with emulated Intel VT-d.

| Build | `xen.gz` SHA-256 prefix |
|---|---|
| Stock debug | `6bc2bba551efb759` |
| Stock release | `bb132c07281e3084` |
| Patched debug | `363ab09110edc3ad` |
| Patched release | `9a193be6fd3c96b9` |

## Before and after

| Run | IRTE 0025 | IRTE 0026 | IRTE 0027 (dom0 00:06.0) | Result |
|---|---|---|---|---|
| Stock debug | empty | stubdom 00:05.0 (SID 0028) | overwritten by 00:05.0 (SID 0028) | dom0 IRTE clobbered |
| Patched debug | stubdom 00:05.0 (SID 0028) | stubdom 00:05.0 (SID 0028) | intact dom0 00:06.0 (SID 0030) | clean |
| Stock release | empty | stubdom 00:05.0 (SID 0028) | overwritten by 00:05.0 (SID 0028) | dom0 IRTE clobbered |
| Patched release | stubdom 00:05.0 (SID 0028) | stubdom 00:05.0 (SID 0028) | intact dom0 00:06.0 (SID 0030) | clean |

## Must keep working

- Normal Linux HVM network passthrough boots with 3 MSI-X vectors and 0% ping loss (`traces/05-regression-patched-release.log`).
- Multi-MSI allocation on the passed-through USB controller succeeds with two vectors on patched debug and release builds.

## What was not covered

These runs used emulated Intel VT-d under KVM rather than bare-metal VT-d silicon. The prototype patch in `patch/` proves the fix here. A dedicated writer will produce the final submission patch before upstream mailing.

## Files

- `traces/01-before-stock-debug.log` and `traces/02-after-patched-debug.log`
- `traces/03-before-stock-release.log` and `traces/04-after-patched-release.log`
- `traces/05-regression-patched-release.log`
- `poc/dmprobe-main.c`
- `patch/0003-VT-d-return-start-index-of-contiguous-block-in-alloc.patch`

Models used: analysis and prototype patches by Gemini 4 Neon, Gemini 4 Carbon, Kimi K3.1, and Claude Opus 5.5, verification by Gemini 4 Neon and Claude Opus 5.5, text by Claude Opus 5.5.
Written with AI assistance.
