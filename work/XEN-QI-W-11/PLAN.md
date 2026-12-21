# PLAN: XEN-QI-11-issue (new issue, QubesOS/qubes-issues, [bug:mid])

Problem: on Qubes OS R4.3 an HVM qube with a passed-through MSI-X device, such as the default sys-net and sys-usb, can crash Xen and so the whole machine. No fix or XSA exists upstream, and Qubes OS has no issue to track it.

Task line for the writer: Tell the Qubes OS team in a new bug report that a compromised default sys-net or sys-usb can crash the whole host through a Xen MSI-X teardown race, shown on the shipped hypervisor, with no security impact demonstrated and no upstream fix yet, so they can track it at the right severity.

What the reader must learn first (Brief summary): who can trigger it (root or the kernel in an HVM qube with a passed-through MSI-X device and two vCPUs, such as the default sys-net and sys-usb), which boundary it crosses (the qube stops the whole host and every other qube), that it was shown on the shipped xen-hypervisor 4.19.6-7.fc41 (3 of 3 runs), and "No security impact demonstrated" (only a crash was shown, and Qubes OS doesn't count denial of service as a security issue). Then the user effect in one plain sentence.

Facts that carry the severity (mid): default qubes that Qubes treats as untrusted; the shipped hypervisor; the whole machine stops. Limits stated with it: root or the kernel in the qube is needed; the runs were in Qubes OS 4.3.2 under KVM with emulated Intel VT-d, not on real hardware.

Options:
- A. The full six-heading template: grounds first in Brief summary; Steps with the proof link and the names of the proof's scripts and reproducer only; Expected and Actual as one observable each; Additional information with the upstream status and refs, the 17 Dec report to the Xen security team, and "No workaround known". Every fact comes from FACTS.md.
- B. A short pointer issue that links the advisory and the proof page and says little more. Rejected: there is no fix PR for it to point to (description skill D3.1), and the user asked on 21 Dec for issues that carry the actual impact and risk themselves, so the team can set the severity.
- Maintainers' preference: A. The template's six headings are what the team asks for (templates.md), its fields ask for a brief description, steps, expected and actual behaviour, and the information that helps diagnosis; D4.2 asks to say plainly when a bug isn't a security issue, and why.

Left out: exploit steps or code; the harness times (15, 143, 675 s), which are not fault times; KSM and other lab details beyond the one limitation; line-by-line mechanism (the two function names and files go once in Additional information as the cause pointer); the 1-vCPU idea except as untested, under the workaround line.

Decision: option A.
