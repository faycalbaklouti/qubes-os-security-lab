# Xen: an early MSI-X setup error leaves the device masked until reboot

When MSI-X setup fails early, here because memory decoding of the device was off, Xen leaves its own mask-all flag for the device set. From then on Xen forces MASKALL into every MSI-X control write of the device, and assigning the device to a new guest fails with `-EBUSY` until the host reboots. Stock source builds showed this on emulated Intel VT-d and on AMD under QEMU emulation (TCG). A prototype change that clears the flag on those error paths kept the device clean.

An MSI-X map request from dom0 triggered the error. This is a reliability bug (`bug:low`). See the [audit notes](../../docs/audits/exp-u39-2026-12-14.md).

## Results

| Run | Control write `0x0004` after the error reads back | New assignment of the device | Log |
|---|---|---|---|
| VT-d, stock debug | `0x4004`, MASKALL forced | fails, `assign (0000:00:04.0) failed (-16)` | `traces/01-vtd-before-stock-debug.log` |
| VT-d, debug with only this change | `0x0004` | works (`create_rc=0`) | `traces/02-vtd-after-patched-debug.log` |
| VT-d, stock release | `0x4004`, MASKALL forced | not tried | `traces/03-vtd-before-stock-release.log`, part 3 |
| VT-d, prototype release | `0x0004` | not tried | `traces/04-vtd-after-patched-release.log`, part 3 |
| AMD under TCG, stock debug | `0x4004`, MASKALL forced | not tried | `traces/05-amd-tcg-before-stock-debug.log` |
| AMD under TCG, prototype debug | `0x0004` | not tried | `traces/06-amd-tcg-after-patched-debug.log` |

## Why it happens

`msix_capability_init()` sets the mask-all flag before it checks memory decoding and the table address. Its early error returns restore the control register of the device but not the flag. Xen then keeps forcing MASKALL on later control writes, and the MSI-X state reset at assignment refuses the device while the flag is set.

## Setup

- Xen 4.19.6 with the 80 Qubes OS patches, built from source. The prototype builds have the changes for all eleven bugs of this audit.
- VT-d runs: nested under QEMU Q35 with KVM and emulated Intel VT-d. AMD runs: QEMU with TCG, an emulated EPYC CPU and the emulated AMD IOMMU, not hardware. KSM was on in the outer host, which can change timing but not these results.
- A small dom0 with the `xl` toolstack. The device is an emulated e1000e at `00:04.0`.

| Source build | Start of the `xen.gz` sha256 |
|---|---|
| Stock debug | `6bc2bba551efb759` |
| Stock release | `bb132c07281e3084` |
| Debug with only this change | `01826132687d9ba7` |
| Prototype debug | `363ab09110edc3ad` |
| Prototype release | `9a193be6fd3c96b9` |

## Reproduce

`poc/maskall_leak.py` runs the check in dom0. Run it only on a test system, because the device stays masked until reboot.

## Must keep working

Linux in an HVM test guest still gets 3 MSI-X vectors on its passed-through e1000e and answers 3 of 3 pings on the prototype release build (`traces/07-regression-patched-release.log`).

## Not tested

- The shipped hypervisor and real hardware.
- Whether a device model can reach the error path.

## Notes on the logs

Only part 3 of traces `03` and `04` concerns this bug. Part 1 checked a reference count issue of the [passthrough MSI bind proof](../xenproject__xen__pt-irq-msi-type-checks/README.md) and shows the same state before and after on both builds. Part 2 tried the stale MSI-X table entry that [advisory 86](../../advisories/02-outside-threat-model-worth-fixing/86-LOW-xen-msix-stale-entry-after-forced-pci-detach.md) later showed. Its heading says "cross-domain MSI-X masking", but the second guest was never created (`test-c10b is an invalid domain identifier`) and the MSI-X state didn't change, so that part shows nothing about that bug.

The AMD logs also contain an attempt at the [page 0 quarantine bug](../xenproject__xen__quarantine-mfn0-wipe/README.md), but Xen had rejected the IVMD at boot, so the case wasn't set up.

Only the check script's name changed, to `maskall_leak.py`.

Models used: finding, these runs and the script by Gemini 4 Neon, Gemini 4 Carbon, Kimi K3.1, Claude Opus 5.5 and Claude Fable 5.2, review of these logs by Claude Opus 5.5 and Claude Fable 5.2, text by Claude Opus 5.5, review of this text by GPT 6.3 Astra.

Written with AI assistance.
