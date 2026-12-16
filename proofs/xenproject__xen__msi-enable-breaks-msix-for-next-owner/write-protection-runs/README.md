# Earlier runs: the same bug drops the write protection of the MSI-X table

The 14 December 2026 runs show the [same bug](../README.md) from a device model. When a device model asks for MSI while MSI-X vectors of the device are still mapped, Xen drops the MSI-X table and PBA of the device from its read-only list. A domain with I/O memory access to the table page can then write to it. A prototype change made Xen refuse the request with `-EBUSY`, and the page stayed read-only.

This effect gives no reach into other qubes. With interrupt remapping on, MSIs from rewritten table entries still pass the source-ID check of the IOMMU. Without remapping, the assigned device can already send any MSI by DMA. The main proof shows that the next guest loses MSI-X. See [advisory 87](../../../advisories/02-outside-threat-model-worth-fixing/87-LOW-xen-msi-enable-leaves-next-qube-without-msix.md).

## Results

The emulated e1000e has its MSI-X table at MFN `0xfebd0`. The test domain requests MSI twice while MSI-X vectors are mapped, then tries to write to the table page.

| Build | MSI requests | Write test before | Write test after | Log |
|---|---|---|---|---|
| Stock debug | `rc=0` | fault (`rw=0`) | write works (`rw=1`) | `traces/01-before-stock-debug.log` |
| Prototype debug | `rc=-16` | fault (`rw=0`) | fault (`rw=0`) | `traces/02-after-patched-debug.log` |
| Stock release | `rc=0` | fault (`rw=0`) | write works (`rw=1`) | `traces/03-before-stock-release.log` |
| Prototype release | `rc=-16` | fault (`rw=0`) | fault (`rw=0`) | `traces/04-after-patched-release.log` |

## Setup

- Xen 4.19.6 with the 80 Qubes OS patches, built from source in debug and release, stock and with prototype changes for all eleven bugs of this audit.
- Nested under QEMU Q35 with KVM and emulated Intel VT-d. KSM was on in the outer host, which can change timing but not these results.
- A small dom0 with the `xl` toolstack and an HVM test guest that holds the e1000e. A Xen Test Framework PV domain played the device model. The lab gave it device-model rights over the test guest with `xc_domain_set_target`. It also gave it I/O memory access to the table page, as `iomem_permission(d2, 0xfebd0, 4) rc=0` in each log shows.

| Source build | Start of the `xen.gz` sha256 |
|---|---|
| Stock debug | `6bc2bba551efb759` |
| Stock release | `bb132c07281e3084` |
| Prototype debug | `363ab09110edc3ad` |
| Prototype release | `9a193be6fd3c96b9` |

## Reproduce

`poc/dmprobe-main.c` is the Xen Test Framework domain.

## Must keep working

Linux in an HVM test guest still gets 3 MSI-X vectors on its passed-through e1000e and answers 3 of 3 pings on the prototype release build (`traces/05-regression-patched-release.log`).

## Not tested

- This write-protection effect on the shipped hypervisor. The main proof ran there.
- Real hardware. These runs used emulated VT-d.

## Notes on the logs

Only internal names changed. Lab paths became `lab`, and the identifiers and keys of the test program use `probe`.

Models used: finding, these runs and their test domain by Gemini 4 Neon, Gemini 4 Carbon, Kimi K3.1, Claude Opus 5.5 and Claude Fable 5.2, review of these logs by Claude Opus 5.5 and Claude Fable 5.2, text by Claude Opus 5.5, review of this text by GPT 6.3 Astra.

Written with AI assistance.
