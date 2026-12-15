# DoS: missing MSI descriptor and MSI-X capability checks in bind_pt_irq panic Xen

A compromised PV device-model stubdomain can crash the Xen host by binding a legacy GSI or plain-MSI pirq through the MSI bind hypercall. It controls passthrough interrupt-binding arguments across the stubdomain-to-hypervisor boundary on Qubes OS 4.3 HVM passthrough qubes. Both bugs are a Xen host denial of service and availability-only under the Qubes threat model. On nested Xen 4.19.6-7 debug and release builds, we reproduced both fatal page faults and verified the fixes refuse both binds cleanly.

First, binding a mapped GSI pirq as an unmasked MSI dereferences a null MSI descriptor pointer in the masking helper. Second, binding a plain-MSI pirq from an MSI-only device with a non-zero table address dereferences a null MSI-X structure pointer during table registration. Unbinding a pirq bound with a zero table address also decrements the table reference count unconditionally.

## Versions and environment

Tested on Xen 4.19.6 with the Qubes OS 4.3 patch queue (`4.19.6-7`). The same code is present on upstream Xen staging commit `fd1959f8f6f5`. Runs executed in nested Xen under QEMU Q35 KVM with emulated Intel VT-d.

| Build | `xen.gz` SHA-256 prefix |
|---|---|
| Stock debug | `6bc2bba551efb759` |
| Stock release | `bb132c07281e3084` |
| Patched debug | `dc4311b87880fd2a` and `363ab09110edc3ad` |
| Patched release | `fd92b84c80a70322` and `9a193be6fd3c96b9` |

## Before and after

| Case | Stock debug | Stock release | Patched debug and release |
|---|---|---|---|
| GSI pirq bound as MSI | Xen panic (`Assertion 'MSI_IRQ'`) | Xen panic (`FATAL PAGE FAULT` at `0x2`) | refused (`-EINVAL`) |
| MSI-only pirq with `gtable != 0` | Xen panic (`FATAL PAGE FAULT` at `0x0`) | Xen panic (`FATAL PAGE FAULT` at `0x0`) | refused (`-EINVAL`) |

## Must keep working

- Normal Linux HVM network passthrough boots with 3 MSI-X vectors and 0% ping loss (`traces/09-regression-patched-release.log`).
- MSI-X enable, disable, mask, and unmask cycles pass on patched debug and release builds.

## What was not covered

These runs used emulated Intel VT-d under KVM rather than bare-metal hardware. The prototype patches in `patch/` prove both fixes here. A dedicated writer will produce the final submission patches before upstream mailing.

## Files

- `traces/01-c5-before-stock-debug.log` through `traces/04-c5-after-patched-release.log`
- `traces/05-c6a-before-stock-debug.log` through `traces/08-c6a-after-patched-release.log`
- `traces/09-regression-patched-release.log`
- `poc/dmprobe-main.c`
- `patch/0005-x86-hvm-verify-desc-msi_desc-in-PT_IRQ_TYPE_MSI-bind.patch`
- `patch/0006-x86-vmsi-validate-MSI-X-capability-and-balance-msixt.patch`

Models used: analysis and prototype patches by Gemini 4 Neon, Gemini 4 Carbon, Kimi K3.1, and Claude Opus 5.5, verification by Gemini 4 Neon and Claude Opus 5.5, text by Claude Opus 5.5.
Written with AI assistance.
