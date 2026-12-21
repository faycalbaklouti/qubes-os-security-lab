# PLAN: XEN-QI-4-issue (new issue on QubesOS/qubes-issues)

Problem: Xen accepts a PCI interrupt bind from a device-model stub domain with device and INTx numbers out of range, and each later end-of-interrupt from the guest clears a bit past a small array in Xen's heap. On upstream Xen this crashed the host; Qubes OS 4.3 and 4.4 ship the same code, and there is no fix or XSA upstream.

Reader: the Qubes OS maintainers who track Xen and security issues. They decide from the first screen whether this is a security issue and at what priority, and they know Qubes and Xen better than we do.

## What the reader must learn first

The four security grounds, in the first lines of Brief summary: a compromised QEMU in the stub domain of an HVM qube with a PCI device (default `sys-net`, `sys-usb`) can make Xen clear bits in its own heap; a QEMU compromise comes first; release builds (what Qubes ships) have no range check; shown as a host crash on upstream Xen, not run on Qubes. Then one plain sentence on what the user loses: the whole host can crash.

## Facts that carry the severity, with their limits beside them

- Reach: PCI passthrough is the default for `sys-net` and `sys-usb`; the write lands in Xen's heap, up to 159 bytes past the array, which reaches the `dpci` pointer; the only range check is an `ASSERT` that release builds drop.
- Limits: a QEMU compromise first, not demonstrated; each EOI clears one bit; only a crash was shown, no code execution; the run was on upstream Xen staging (release build) with a PVH test stub domain, not on Qubes, where the code and the struct layout were confirmed by reading.

## Options

A. Full six-heading report: grounds and limits first; steps as the trace link plus the names of the operations it uses; Expected and Actual one line each; Additional information with the upstream status and commits, the report to the Xen security team (10 Dec) and the xen-devel post (11 Dec), Xen's own classification of such bugs, the reference patch link and "No workaround known".
B. Short pointer issue, as the description skill (D3.1) suggests when a PR carries the explanation. There is no Qubes PR to carry it: the fix belongs in upstream Xen, which takes no patches from us. The user also asked for issues that state impact and risk so the team can track severity.
C. Option A plus the advisory 37 link and the earlier QSBs (QSB-088, QSB-115). The advisory bundles other bugs in a folder named "outside threat model", which raises a question this issue doesn't answer; the QSBs are the maintainers' own and add no fact about this bug.

Maintainers' preference, with evidence: security grounds first in a QSB Impact's form, limits as precise as the impact, no severity adjectives (qubes-description-quality D4.1, D4.3; templates.md: a `sec` item opens Brief summary with its grounds). Short and for the package maintainer: human reports have a median of 144 visible words and a 36-word summary (templates.md); marmarek, status room 15 Dec: "The target audience is maintainer of the package". One problem per issue (qubes-issues#11331). Qubes OS release starts with "Qubes OS 4.3" and the package version (qubes-maintainer-review 0b.13).

## Left out

Exploit detail beyond the operation names and the out-of-range values; how the bug was found; test-setup internals beyond one clause on the test stub domain; the title's character count; the priority reasoning; the QSB numbers; the advisory link; any source URL the fact sheet doesn't give (files and functions are named with their commit instead).

## Writer task line (passed to prose_writer.py --task)

TASK: Write only the body of a new bug report for the Qubes OS maintainers, who will decide its severity (the title is set elsewhere). Use the six template headings: Qubes OS release starts with "Qubes OS 4.3" and its xen-hypervisor version, then the 4.4 development release; Brief summary opens with the security grounds and their limits from the facts (the attacker and what it controls, the boundary, the precondition and how common it is, what was shown and on what, and that it wasn't run on Qubes), then one plain sentence on what breaks for the user; Steps to reproduce gives the trace link from the facts and the names of the operations that run uses, with no exploit steps, commands or code; Expected behavior and Actual behavior are one line each; Additional information gives the upstream status with its commits, the report to the Xen security team on 10 Dec and the xen-devel post on 11 Dec with no answer recorded, how Xen's contributor guide classes such bugs, the reference patch link, and "No workaround known." Leave out the advisory link and the QSB numbers. The last line is exactly: "Written with AI assistance: AI tools did the code analysis, the test run on upstream Xen and the reference patch; Claude Opus 5.5 wrote this text and GPT 6.3 Astra reviewed it."

## Choice

Option A. Title: `Compromised stub domain can corrupt Xen memory through an unchecked interrupt bind [sec:mid]` (the priority judge's title). Template: Bug report (Markdown template). No @ben-grande mention.

## Hold fix, 21 Dec

The plan for the pre-judge's hold (proof page link and one trace fold) is in PLAN-holdfix.md, council item XEN-QI-4-issue-body round 1 (--kind plan); the changed body goes through XEN-QI-4-issue round 4.
