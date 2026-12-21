# PLAN: XEN-QI-8-issue, new issue on QubesOS/qubes-issues

Problem: the kernel of an HVM qube with two or more vCPUs can race Xen's emulated PIC and make Xen panic the whole host. Upstream Xen has no fix or advisory yet, so the Qubes OS team needs an issue to track it at its real priority.

Reader first: what breaks and who can cause it, in one plain sentence. A compromised kernel in any HVM qube with two vCPUs (the default sys-net and sys-usb, Windows qubes) can crash the whole host. Right after it, "No security impact demonstrated": Qubes OS doesn't count denial of service as security (description skill D4.2).

Facts that carry the severity ([bug:mid], P: default): the default sys-net and sys-usb are such qubes; the effect is a panic of the whole host; no workaround is known; there is no upstream fix or XSA; the Xen security team has had the report since 16 Dec. What limits it: shown on upstream Xen staging nested in KVM, not on Qubes OS or real hardware; on Qubes it is known from the source only.

Options:
A. A short report under the six headings: the effect and its limits in Brief summary, the proof link and command names in Steps, the two decisive panic lines in Actual behavior, and the upstream status, source pointer and report date in Additional information.
B. A long report with the race spelled out, the test setup, the earlier test version that doesn't count, and every run in folds.
C. A pointer-only issue that links the proof page and the Xen report.

Choice: A. Human bug reports run a median of 144 words (templates.md, D3.4), and Additional information should point, not narrate (D3.7). A pointer-only issue (C) fits only when a Qubes PR carries the explanation (D3.1), and there is none: the bug is in Xen, which takes no patches from us. B buries the point (writer card: "what stays out").

Leaves out: KSM state (no timing or memory claim), the earlier `xke2e-vpic-race` test, the emulated PIT (not tested), the judge's notes, lab names, and any exploit steps or code. One clause keeps the limit that matters: whether a Qubes HVM qube has the emulated serial port used by the test wasn't checked.

Writer task (passed to prose_writer.py): Report to the Qubes OS team, so they can track it at normal priority, that the kernel of any HVM qube with two or more vCPUs (the default sys-net and sys-usb included) can crash the whole host through Xen's emulated PIC; open Brief summary with who can trigger it, the boundary, how common the precondition is and what was shown, then say "No security impact demonstrated" because Qubes OS doesn't count denial of service as security; Steps to reproduce gives only the proof link and the names of the script and test the proof runs, with no exploit steps or code; Additional information gives the upstream status with its refs, the 16 Dec report to the Xen security team and "No workaround known"; the last line is the disclosure sentence, saying the analysis, tests and text were AI work and naming Claude Opus 5.5 as the writer of this text and GPT 6.3 Astra as its reviewer.

Council: one round on the text (`--kind issue`), as the brief says; the judge already decided the tag, template and title, so the plan decides nothing a separate plan round would change.
