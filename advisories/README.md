# Security reports and workarounds

Start with the [ranked observations](../README.md) or [check your system and use a tested workaround](WORKAROUNDS.md). These are independent lab reports, **not official Qubes Security Bulletins**. A reported severity or an old filename does not make an untested attack or patch real.

> **Confidentiality:** This audit used third-party AI services. Material shared with them and published here cannot be treated as confidential; see [security and disclosure guidance](../SECURITY.md).

| Where to look | What matters to a Qubes user | Evidence and limits |
|---|---|---|
| [Qubes threat-model reports](01-in-qubes-threat-model-qsb/README.md) | A named disposable leaked traffic after `qubesd` restarted; an expired allow rule stayed active; existing connections survived a firewall change. | [Live Qubes traces](../traces/README.md) show the **pre-fix** effects. No patched Qubes installation was tested for these reports. Other pages in the same folder are source/model candidates or visible retractions. |
| [Community VPN guides](03-community-vpn-guides-leaks/01-HIGH-forum-vpn-netvm-guides-leak-audit.md) | Two tested user-made VPN setups sent traffic outside the tunnel under specific failures. | [Packet captures and the tested fail-closed setup](WORKAROUNDS.md) cover those setups, not every guide or the default Qubes network. The [guide index](03-community-vpn-guides-leaks/02-HIGH-popular-forum-netvm-guides-ranked-by-views.md) separates live tests from source review. |
| [Other bugs and hardening notes](02-outside-threat-model-worth-fixing/) | These include a [dom0 userspace QubesDB leak](02-outside-threat-model-worth-fixing/18-MEDIUM-qubesdb-dom0-stack-aslr-leak.md), [preloaded disposable firewall behavior](02-outside-threat-model-worth-fixing/01-MEDIUM-startapp-app-dispvm-check-and-preload-firewall.md), and local or opt-in cases. | The folder holds all 31 specialist pages. Each page states whether its evidence is live, source-bound, or only a model. None should be read as a proven default-install takeover from its filename. |

The [Xen page-lifetime observation](01-in-qubes-threat-model-qsb/00a-CRITICAL-xen-ioreq-p2m-host-page-uaf.md) also has a [live cross-domain trace](../traces/23-live-xen-m5-01-host-page-uaf-and-lab-assisted-dom0-rce.txt), but its dom0 execution proof needed lab assistance. The [NetVM backend crash](01-in-qubes-threat-model-qsb/00d-CRITICAL-xen-netback-multiqueue-mcast-double-free-and-panics.md) has a [pre-fix panic trace](../traces/25-live-netback-m4-01-pre-fix-kernel-panic.txt), not a verified post-fix kernel. Read these scopes before using a historical CRITICAL label.

## Corrections and patch safety

- **Withdrawn QSB claims:** [QEMU #11326 and reverse-boundary #11329](../verification/maintainer-triage/2026-12-02-qemu-and-frontends-correction.md) did not demonstrate the advertised default-install effect. The [Xen #11327 historical QSB labels](../verification/maintainer-triage/11327-bounded-xen-source-notes.md) also lack live guest-to-Xen proof. Those old pages remain as correction notices, not active QSBs.
- **Other retractions:** The [assisted backup observation](../verification/maintainer-triage/11317-bounded-restore-observation.md) did not demonstrate a malicious-archive attack. [Device-policy report #11323](02-outside-threat-model-worth-fixing/19-HIGH-OPTIN-sys-gui-device-backend-domain-check.md) was closed as working as intended.
- **Do not apply withdrawn patches.** [The withdrawal list](../patches/WITHDRAWN.md) identifies unsafe or incomplete bundles and preserves their original bytes for review. A linked diff is not a verified fix. [Replacement candidates](../verification/maintainer-triage/candidates/README.md) are review-only and have not passed a live installed-package check.

The [issue-by-issue maintainer matrix](../verification/maintainer-triage/README.md) records evidence levels and missing checks. [Recorded traces](../traces/README.md) and [bounded reproducers](../reproducers/README.md) are for reviewing exact results; the NetVM kernel-panic test must run only in a throwaway guest/NetVM pair.
