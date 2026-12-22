# MSI-X: Xen leaves the last PBA page out of the read-only range

When an MSI-X pending bit array (PBA) spans two pages, Xen can leave the last page out of its read-only range.

In `xen/arch/x86/msi.c`, Xen uses the count of `unsigned long` values as a byte length. That count can put the recorded end of the array too low.

## Observed result

A debug build with diagnostic logging recorded a mismatch for the two-page array. Its last page did not appear in `mmio_ro_ranges`. The single-page control showed no mismatch and its page appeared in that list. In the unmodified debug build, Xen logged read-only enforcement on the first page and on the single-page control.

[Selected log output](observations.txt) separates the range diagnostics from the messages emitted by the unmodified build. The excerpts omit memory locations and probe details.

## Test environment

Nested x86-64 Xen 4.22.0 (`RELEASE-4.22.0`, `qubes-vmm-xen` revision `9b0525df4bcc`), with Debian 13 dom0 and QEMU 8.2.2. KSM was off on both the host and dom0 (`0`). QEMU memory merging was off.

The test demonstrated no security boundary crossing under the Xen or Qubes OS threat models. It did not cover a shipped Qubes OS installation or a fix.

## Models used

| Step | Model |
| --- | --- |
| Source inspection and live tests | Neon |
| Proof page and excerpt checks | Sol |
| Independent prose review | Neon |

Written with AI assistance: GPT 6.2 Sol wrote the page and checked its excerpts against the logs, and Gemini 4 Neon ran the lab tests and reviewed the prose.
