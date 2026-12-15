# Switching from MSI-X to MSI drops mmio_ro_ranges protection for the physical MSI-X table

A compromised PV device-model stubdomain can strip read-only MMIO protection from the physical MSI-X table of its passed-through PCI device and map that page read-write. It controls hypercall arguments across the stubdomain-to-hypervisor boundary on default Qubes OS 4.3 installs for any device exposing both MSI and MSI-X, such as Intel `e1000e`. On nested Xen 4.19.6-7 debug and release builds, we showed the stubdomain gaining direct write access to the physical MSI-X table and verified the fix rejects the switch.

When a stubdomain requests plain MSI while MSI-X descriptors remain mapped, Xen disables MSI-X and decrements the used-entry counter without unlinking the old descriptor. Repeating the call drops the counter to zero and removes the MSI-X table and PBA pages from the read-only MMIO set.

## Versions and environment

Tested on Xen 4.19.6 with the Qubes OS 4.3 patch queue (`4.19.6-7`). The same code is present on upstream Xen staging commit `fd1959f8f6f5`. Runs executed in nested Xen under QEMU Q35 KVM with emulated Intel VT-d.

| Build | `xen.gz` SHA-256 prefix |
|---|---|
| Stock debug | `6bc2bba551efb759` |
| Stock release | `bb132c07281e3084` |
| Patched debug | `363ab09110edc3ad` |
| Patched release | `9a193be6fd3c96b9` |

## Before and after

| Run | Mode switch rc | Write probe before | Write probe after | Result |
|---|---|---|---|---|
| Stock debug | `0` | `#PF` (`rw=0`) | `0x0` (`rw=1`) | stubdom got RW access to MFN `0xfebd0` |
| Patched debug | `-16` (`-EBUSY`) | `#PF` (`rw=0`) | `#PF` (`rw=0`) | blocked, MFN stayed RO |
| Stock release | `0` | `#PF` (`rw=0`) | `0x0` (`rw=1`) | stubdom got RW access to MFN `0xfebd0` |
| Patched release | `-16` (`-EBUSY`) | `#PF` (`rw=0`) | `#PF` (`rw=0`) | blocked, MFN stayed RO |

## Must keep working

- Normal Linux HVM network passthrough boots with 3 MSI-X vectors and 0% ping loss (`traces/05-regression-patched-release.log`).
- Unmapping MSI-X vectors before switching modes still works as expected.

## What was not covered

These runs used emulated Intel VT-d under KVM rather than bare-metal hardware. The prototype patch in `patch/` proves the fix here. A dedicated writer will produce the final submission patch before upstream mailing.

## Files

- `traces/01-before-stock-debug.log` and `traces/02-after-patched-debug.log`
- `traces/03-before-stock-release.log` and `traces/04-after-patched-release.log`
- `traces/05-regression-patched-release.log`
- `poc/dmprobe-main.c`
- `patch/0002-x86-msi-reject-MSI-MSI-X-mode-switch-while-vectors-a.patch`

Models used: analysis and prototype patches by Gemini 4 Neon, Gemini 4 Carbon, Kimi K3.1, and Claude Opus 5.5, verification by Gemini 4 Neon and Claude Opus 5.5, text by Claude Opus 5.5.
Written with AI assistance.
