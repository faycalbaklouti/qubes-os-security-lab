# XSA-537 (CVE-2026-119786) is unpatched in Qubes OS R4.3 and R4.4 Xen packages

A compromised PCI-passthrough qube can retain stale IOMMU access to host memory it no longer owns. Qubes OS R4.3 and R4.4 Xen packages do not carry the XSA-537 fix yet.

Recommended handling: tracker-only. Qubes applies upstream Xen advisories through its own packaging and QSB process, so no pull request or issue is planned.

## Security grounds

A compromised HVM or PVH qube with an assigned PCI device can exploit this bug. Default Qubes OS installs assign PCI controllers to sys-net and sys-usb.

This flaw crosses the guest-to-hypervisor boundary. Upstream XSA-537 reports privilege escalation, information leaks, and host denial of service.

The bug affects default Qubes OS R4.3 and R4.4 installations on both Intel VT-d and AMD-Vi hardware. There is no mitigation.

Source and patch checks show the fix is absent from both Qubes branches and all published packages. We ran no exploit.

## Verification

I tested the official advisory patches against both Qubes Xen trees. Both patches match the SHA-256 sums in the published advisory.

On `release4.3` (`9a0e6ec386ae`), `xsa537-4.19.patch` applies cleanly forward and fails in reverse. On `main` (`9b0525df4bcc`), `xsa537.patch` applies cleanly forward and fails in reverse.

Both IOMMU paths used by Qubes are affected. On AMD-Vi and non-shared Intel VT-d, `xenmem_add_to_physmap()` drops `IOMMU_FLUSHF_all` from page-table changes.

Intel VT-d with Shared EPT is also affected. While `iommu_dont_flush_iotlb` is set, `p2m-ept.c` skips per-entry flushes. If an iteration fails after unmapping an entry with zero completed items, `iommu_iotlb_flush()` returns without flushing.

Package and QSB state checked on 2026-12-15 at 12:41 UTC:

| Source | Latest version | Status |
|---|---|---|
| R4.3 current | `xen-hypervisor-4.19.6-5.fc41` | Unpatched |
| R4.3 security-testing and current-testing | `xen-hypervisor-4.19.6-7.fc41` | Unpatched |
| R4.4 rdevel current-testing | `xen-hypervisor-4.22.0-1.18.fc41` | Unpatched |
| Qubes security tracker and secpack | QSB-129 (`808dbca88743`) | XSA-537 not listed |

Models used: initial analysis and fetches by Claude Opus 5.5, continuation and kernel checks by GPT 6.3 Astra, final verification and internal reports by Gemini 4 Neon.
Written with AI assistance.
