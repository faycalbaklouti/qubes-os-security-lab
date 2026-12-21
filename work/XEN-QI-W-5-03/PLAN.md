# PLAN: XEN-QI-5-03-issue

New issue on QubesOS/qubes-issues, tag `[bug:low]`, Minor bug report template, no @ben-grande mention (FACTS.md decision line).

## Problem

A compromised device model (QEMU) in the stub domain of an HVM qube with an attached MSI-capable PCI device can crash Xen, and with it every qube, with one multi-vector MSI request that names a pirq and asks for zero vectors. It is denial of service after a separate QEMU compromise, so it is filed for tracking at its real priority with "No security impact demonstrated" (user, 21 Dec: the issue "needs to contain information about actual impact / risk, verified").

## What the reader must learn first

What breaks (the whole host goes down), who can trigger it (only code already running as the device model in a stub domain, such as `sys-net-dm` or `sys-usb-dm`), and why it isn't a security issue (denial of service only, and only after a QEMU compromise that wasn't demonstrated).

## Facts that carry the severity

- Effect, shown live on the shipped R4.3 hypervisor (`xen-hypervisor-4.19.6-7.fc41`): `GENERAL PROTECTION FAULT` in `pci_enable_msi`, host down. A rebuild with a count check refused the request (`-EDOM`) and stayed up; an unmodified rebuild crashed the same way.
- Limits: needs a QEMU compromise first; the stock device model never makes this request; tested in Qubes OS 4.3.2 under KVM with emulated Intel VT-d, not on real hardware.
- Status: no upstream fix and no XSA (staging and stable refs from FACTS.md); not reported to the Xen Project, because Xen's contributor guide treats bugs that need device-model privileges as ordinary public bugs; no workaround known.

## Options

A. Pointer issue: two sentences and the proof link. Shortest, but it leaves out the affected releases, the upstream state and the cause pointer that the team needs to set a severity and follow the fix.
B. The six template headings filled from FACTS.md, near the size of human reports: the lead says who can trigger it, the precondition and "No security impact demonstrated"; Steps give the proof link and the names of the commands it runs; Actual quotes the one crash line; Additional information carries the cause pointer, upstream refs, report status and "No workaround known".
C. B plus folded traces and the full test-arm detail. FACTS.md has no verbatim trace beyond the crash line, the proof page keeps the logs, and the extra detail would take the text far past the template's typical size.

## Choice: B

Evidence: the template's typical sizes (description skill `references/templates.md`: human reports 144 visible words, Brief summary 36, Expected 9, Actual 11); D3.7 ("Additional information points, it doesn't narrate"); D4.2 (Qubes doesn't count denial of service as a security issue); marmarek's 15 Dec steer for concise text aimed at the package maintainer; and the user's 21 Dec request for verified impact and risk so the team can track the severity. The title stays the judge's unless the council cuts a word.

## Left out

Exploit steps or code and how the test program builds its request; lab, host and audit names; the judge's reasons for low rather than mid; commit 3b5ad9ef, unless one clause is needed to answer "wasn't this fixed on 10 Dec?".

## Council

One round on the text (brief, step 3): `--kind issue` on `body.md` and `title.txt`. No plan round, because the brief sets one round and the priority judge already decided kind, priority, template and title.

## Task line for prose_writer.py

Runs 3 and 4 use the clearer line in tmp/task2.txt (same content, with Expected and Actual as one line each). Run 4 gives the writer tmp/FACTS-writer.md, the subset of FACTS.md the text needs, after four runs on the full sheet were stopped by the provider's cyber filter (NOTES.md).

First version:

File this for tracking as a [bug:low] report with exactly the six headings of the Minor bug report template, in this order and no others: ### Qubes OS release, ### Brief summary, ### Steps to reproduce, ### Expected behavior, ### Actual behavior, ### Additional information. Brief summary opens with who can trigger it and what they control, the boundary, the precondition and how common it is, and what was shown, then says "No security impact demonstrated" and, in one plain sentence, what breaks for the user. Steps to reproduce gives the proof link and only the names of the commands the proof runs, to be run on a test system only, with no exploit steps or code. Additional information gives the upstream status with its refs, that it wasn't reported to the Xen Project and why, and "No workaround known". The last line is exactly: Written with AI assistance: AI tools found the bug, ran the crash tests and checked the upstream source, and Claude Opus 5.5 wrote this report, which GPT 6.3 Astra reviewed.
