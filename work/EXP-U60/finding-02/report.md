# XSA-538 (CVE-2026-119787) is unpatched in Qubes OS R4.3 and R4.4 Xen packages

A compromised HVM or PVH qube on an AMD or Hygon host can corrupt its guest physical mappings and trigger a host use-after-free. Qubes OS R4.3 and R4.4 Xen packages do not carry the XSA-538 fix yet.

Recommended handling: tracker-only. Qubes applies upstream Xen advisories through its own packaging and QSB process, so no pull request or issue is planned.

## Security grounds

Any compromised HVM or PVH qube on an AMD or Hygon host can trigger this bug. Default Qubes OS installs run AppVMs and ServiceVMs as PVH, and run sys-net and sys-usb as HVM with PCI passthrough.

This flaw crosses the guest-to-hypervisor boundary. Upstream XSA-538 reports privilege escalation, information leaks, and host denial of service.

The bug affects default Qubes OS R4.3 and R4.4 installations on AMD and Hygon hardware. Intel systems use EPT and are unaffected. There is no mitigation.

Source and patch checks show the bounds check is absent from both Qubes branches and all published packages. We ran no exploit.

## Verification

I tested `xsa538.patch` against both Qubes Xen trees. Its SHA-256 sum matches the published advisory.

On `release4.3` (`9a0e6ec386ae`) and `main` (`9b0525df4bcc`), the patch applies cleanly forward and fails in reverse.

On AMD and Hygon hosts, `p2m_pt_init()` selects `p2m_pt_set_entry()` for NPT domains. Inside that path, `p2m_find_entry()` truncates the shifted guest frame number to 32 bits without validating the upper bits. With PCI passthrough, removing an aliasing frame clears the P2M entry while leaving the page mapped in the IOMMU.

Package and QSB state checked on 2026-12-15 at 12:41 UTC:

| Source | Latest version | Status |
|---|---|---|
| R4.3 current | `xen-hypervisor-4.19.6-5.fc41` | Unpatched |
| R4.3 security-testing and current-testing | `xen-hypervisor-4.19.6-7.fc41` | Unpatched |
| R4.4 rdevel current-testing | `xen-hypervisor-4.22.0-1.18.fc41` | Unpatched |
| Qubes security tracker and secpack | QSB-129 (`808dbca88743`) | XSA-538 not listed |

Models used: initial analysis and fetches by Claude Opus 5.5, continuation and kernel checks by GPT 6.3 Astra, final verification and internal reports by Gemini 4 Neon.
Written with AI assistance.
