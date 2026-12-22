# AMD IOMMU: Xen uses the wrong ID for interrupt remapping

Xen can stop during interrupt setup when a PCI device behind a bridge uses a different requestor ID from its own PCI address.

The interrupt setup uses the device's PCI address instead of the requestor ID to allocate the remapping entry. The call is in `update_intremap_entry_from_msi_msg()` in `iommu_intr.c`. Source inspection found the same ID mismatch in `amd_setup_hpet_msi()`. The live runs did not test HPET.

## Observed result

The unmodified release build reported `FATAL PAGE FAULT`. The unmodified debug build reported `Assertion 'va >= XEN_VIRT_START' failed`. The lab report records that dom0 booted in the non-aliased debug control.

[Selected serial output](observations.txt) shows the two failures and IOMMU initialization in the control. The excerpts omit the trigger setup and address dumps.

## Test environment

Nested x86-64 Xen 4.22.0 (`RELEASE-4.22.0`, `qubes-vmm-xen` revision `9b0525df4bcc`), with Debian 13 dom0 and QEMU 8.2.2. KSM was off on both the host and dom0 (`0`). QEMU memory merging was off.

The test demonstrated no security boundary crossing under the Xen or Qubes OS threat models. It did not cover physical AMD hardware, a shipped Qubes OS installation, or a fix.

## Models used

| Step | Model |
| --- | --- |
| Source inspection and live tests | Neon |
| Proof page and excerpt checks | Sol |
| Independent prose review | Neon |

Written with AI assistance: GPT 6.2 Sol wrote the page and checked its excerpts against the logs, and Gemini 4 Neon ran the lab tests and reviewed the prose.
