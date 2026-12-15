# Failed MSI-X initialization leaks host_maskall and blocks future PCI device assignment

An early error during MSI-X setup leaves the device permanently masked in Xen. Future attempts to assign that PCI device to a qube then fail until the host reboots.

Xen sets `host_maskall` before checking whether memory decoding is on or whether the MSI-X table is mapped. Five early error returns restore the PCI control register without restoring `host_maskall`, so Xen keeps forcing `MASKALL` on later writes and rejects MSI-X state reset on reassignment.

## Versions and environment

Tested on Xen 4.19.6 with the Qubes OS 4.3 patch queue (`4.19.6-7`). The same code is present on upstream Xen staging commit `fd1959f8f6f5`. Runs executed in nested Xen under QEMU Q35 KVM with emulated Intel VT-d, and under QEMU TCG (`emulated CPU, not hardware`) with emulated AMD-Vi.

| Build | `xen.gz` SHA-256 prefix |
|---|---|
| Stock debug | `6bc2bba551efb759` |
| Stock release | `bb132c07281e3084` |
| Isolated F1 patched debug | `01826132687d9ba7` |
| Full patched debug | `363ab09110edc3ad` |
| Full patched release | `9a193be6fd3c96b9` |

## Before and after

| Run | Post-error MSI-X control readback | Fresh HVM assign result |
|---|---|---|
| VT-d stock debug | `0x4004` (`MASKALL` forced) | failed (`-16` / `-EBUSY`) |
| VT-d patched debug | `0x0004` (clean) | succeeded (`create_rc=0`) |
| VT-d stock release | `0x4004` (`MASKALL` forced) | leak reproduced |
| VT-d patched release | `0x0004` (clean) | clean |
| AMD-Vi TCG stock debug (emulated CPU) | `0x4004` (`MASKALL` forced) | leak reproduced |
| AMD-Vi TCG patched debug (emulated CPU) | `0x0004` (clean) | clean |

## Must keep working

- Normal Linux HVM network passthrough boots with 3 MSI-X vectors and 0% ping loss (`traces/07-regression-patched-release.log`).
- Repeated assign and deassign cycles (`6/6`) succeed on patched builds.

## What was not covered

Runs used emulated Intel VT-d under KVM and emulated AMD-Vi under QEMU TCG (`emulated CPU, not hardware`) rather than bare-metal hardware. The prototype patch in `patch/` proves the fix here. A dedicated writer will produce the final submission patch before upstream mailing.

## Files

- `traces/01-vtd-before-stock-debug.log` through `traces/04-vtd-after-patched-release.log`
- `traces/05-amd-tcg-before-stock-debug.log` and `traces/06-amd-tcg-after-patched-debug.log`
- `traces/07-regression-patched-release.log`
- `poc/u39_maskall_leak.py`
- `patch/0011-x86-msi-clear-host_maskall-on-msix_capability_init-error-F1.patch`

Models used: analysis and prototype patches by Gemini 4 Neon, Gemini 4 Carbon, Kimi K3.1, and Claude Opus 5.5, verification by Gemini 4 Neon and Claude Opus 5.5, text by Claude Opus 5.5.
Written with AI assistance.
