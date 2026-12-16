# Xen: basic IOMMU quarantine zeroes host page 0 on the second deassign of an RMRR device

Basic IOMMU quarantine is the default. On stock debug and release source builds, the start of page 0 (the BIOS interrupt vector table) was intact after the first deassign and all zeros after the second. Prototype builds kept it intact through three deassigns.

No attacker is involved. By the same code path, stopping a qube with an RMRR USB controller twice can trigger this in normal use. That scenario wasn't tested on Qubes OS. Xen keeps page 0 out of its heap allocator, so the page never belongs to a qube and no qube memory changes. Firmware that later reads page 0, such as legacy BIOS resume, wasn't tested. This is a reliability bug (`bug:low`). See the [audit notes](../../docs/audits/exp-u39-2026-12-14.md).

## Results

| Build | Page 0 at boot | After the first deassign | After the second | After the third | Log |
|---|---|---|---|---|---|
| Stock debug | `0xf000ff53f000ff53 ...` | unchanged | all zeros | not read | `traces/01-before-stock-debug.log` |
| Prototype debug | `0xf000ff53f000ff53 ...` | unchanged | unchanged | unchanged | `traces/02-after-patched-debug.log` |
| Stock release | `0xf000ff53f000ff53 ...` | unchanged | all zeros | all zeros | `traces/03-before-stock-release.log` |
| Prototype release | `0xf000ff53f000ff53 ...` | unchanged | unchanged | unchanged | `traces/04-after-patched-release.log` |

The first deassign is `xl pci-assignable-add`, which hands the device to the quarantine. The second and third come from destroying a test guest that held the device.

## Why it happens

On the first deassign of an RMRR device, Xen builds a quarantine page table for the device and keeps it. Basic quarantine allocates no scratch page, so the field for the scratch page stays 0. On the second deassign, Xen sees the existing page table and clears the scratch page without checking that it ever allocated one, which is page 0. Intel VT-d and AMD have the same code, in `intel_iommu_quarantine_init()` and `amd_iommu_quarantine_init()`.

## Setup

- Xen 4.19.6 with the 80 Qubes OS patches, built from source in debug and release, stock and with prototype changes for all eleven bugs of this audit. The prototype change for this bug skips the clear when no scratch page was allocated.
- Nested under QEMU Q35 with KVM and emulated Intel VT-d. KSM was on in the outer host, which can change timing but not these results.
- `rmrr=0x7ffd9=00:04.0` on the Xen command line gives the test device an RMRR. Page 0 was read from the monitor of the outer QEMU (`xp /8gx 0x0`), so the logs contain the terminal control characters of that monitor.
- Xen rejected the `iommu=` option of these runs (`parameter "iommu" has invalid value "force,verbose,quarantine=basic", rc=-22!`). The runs therefore used basic quarantine, the default on both the test builds and the shipped hypervisor.

| Source build | Start of the `xen.gz` sha256 |
|---|---|
| Stock debug | `6bc2bba551efb759` |
| Stock release | `bb132c07281e3084` |
| Prototype debug | `363ab09110edc3ad` |
| Prototype release | `9a193be6fd3c96b9` |

## Reproduce

`poc/run_vtd_c7.sh` runs one sequence. Run it only on a test system.

## Must keep working

Linux in an HVM test guest still gets 3 MSI-X vectors on its passed-through e1000e and answers 3 of 3 pings on the prototype release build (`traces/05-regression-patched-release.log`).

## Not tested

- AMD. The emulated AMD IOMMU of QEMU reports no address bits, so Xen rejected the IVMD that would set up the same case (`IVMD: [9ffd9000,9ffda000) is not IOMMU addressable` in the AMD logs of the [MSI-X mask-all proof](../xenproject__xen__msix-host-maskall-leak/README.md)). Page 0 stayed intact there because the case wasn't set up.
- The shipped hypervisor and real hardware.
- Anything that reads page 0 after it was cleared.

Models used: finding, these runs and the script by Gemini 4 Neon, Gemini 4 Carbon, Kimi K3.1, Claude Opus 5.5 and Claude Fable 5.2, review of these logs by Claude Opus 5.5 and Claude Fable 5.2, text by Claude Opus 5.5, review of this text by GPT 6.3 Astra.

Written with AI assistance.
