# PLAN: EXP-U39 Xen MSI-X reports under Xen's own policy

Problem: two EXP-U39 bugs are security issues under Xen's own rules (CLASSIFY.md). The first, 08, lets an HVM guest with an assigned MSI-X device crash the host. The second, 09, lets the old owner of a force-detached device mask the next owner's interrupts. Xen can't take our patches (no person can sign off, Stefano Stabellini, xen-devel, 15 Dec), so each bug gets a patchless public report to xen-devel with security@xenproject.org in Cc. The other five (01-05) stay in our tracker.

## What goes where

| Bug | Kind:priority for Xen | Goes to | Text |
|---|---|---|---|
| 08 MSI-X descriptor freed while being walked | sec:mid | new thread to xen-devel, Cc security@ and get_maintainer.pl for `msi.c` and `vmsi.c` | `mail-1-msix-desc-free-race.txt` |
| 09 stale MSI-X table entry after forced detach | sec:low | new thread to xen-devel, Cc security@ and get_maintainer.pl for `pci.c` and `vmsi.c` | `mail-2-msix-stale-entry.txt` |
| 01, 03, 04, 05 | bug:low | tracker only (EXP-U39-ver `tracker-notes.md`) | none new |
| 02 | bug:low | tracker only, with the open point that the stock device model may let a guest reach it | none new |

EXP-U55-ver's two held items carry the same two bugs. Per the orchestrator, they are folded into these two mails and not sent separately. Their live runs are cited with the date and run number.

## Decisions and options

1. Channel. (a) xen-devel with Cc security@, saying the bug is already public and where. (b) security@ alone, as rule 1 of Xen's `AGENTS.md` asks for AI-prepared security reports. Chosen: (a), settled by the orchestrator under the user's standing rule that our research is public from the start. 08 has been public in our tracker since 5 Dec (patch 0013, commit d43756b868). 09 becomes public when its proof folder is published, which happens before the mail goes out. The mail says this in one sentence and doesn't argue about the policy. The security team still gets the mail first-hand through the Cc.
2. One mail per bug or one combined mail. Chosen: one per bug. The triggers, preconditions, priorities and code owners differ (`msi.c` and `vmsi.c` for 08, `pci.c` and `vmsi.c` for 09), and Xen's `AGENTS.md` 5.4 describes one defect per report. 09 refers to 08 only where the code is shared.
3. Content, following Stefano's "a short description and a reproducer" and the report contents in `AGENTS.md` 5.4. Visible, in this order: what breaks and for whom; the security grounds (attacker, what they control, boundary, precondition and how common it is, what was shown on what); that it is public and where; a short reproducer as numbered steps; file, function and line at staging `3ddf525d3708`; what a fix has to do, in words; what was run (shipped binary, then my build with a test change, then the same tree with the change reverted) and what wasn't shown; affected versions. Linked only: the proof page with full logs, the reproducer source and the scripts. Left out: any diff, how the bug was found, and other runs that don't change the decision.
4. Questions (Jan Beulich, 14 Dec: our RFCs had "no specific questions"). 08 asks nothing. 09 asks one question, because two fixes are plausible: should `deassign_device()` drop the old owner's MSI-X state, or should `msixtbl_find_entry()` skip entries whose device the domain no longer owns? Only the second was tested.
5. Subject. Xen list style is `<area>: <symptom>`, for example `x86/vMSI-X: an HVM guest with an assigned MSI-X device can crash Xen`. The `[kind:priority]` suffix is our label for GitHub issues and PRs, and Xen doesn't label mail by title. Chosen: no suffix in the subject. The kind and priority are recorded in the queue item. Open to the council.
6. Recipients. To xen-devel. Cc security@xenproject.org plus everyone `get_maintainer.pl` names at `3ddf525d3708` (Jan Beulich `jan@xenproject.org`, Andrew Cooper, Roger Pau Monné, Teddy Astie, Daniel P. Smith). Daniel is listed for XSM/FLASK hooks in those files. The brief says to Cc everyone the tool names, so he stays.
7. Disclosure. No Signed-off-by, because there is no patch. The last lines are `Models used: ...` and then `Written with AI assistance.`, with each step and model taken from the lane records.

## Reproduction (three arms, private lab on aws3)

The lab is nested Qubes OS 4.3.2 (KVM with emulated VT-d and interrupt remapping, KSM on at L0). It boots EXP-U55-ver's scripts with a spare e1000e and xHCI assigned to the default sys-net and sys-usb, the Qubes default Xen options plus a serial console, and `noreboot`. The arms are: (1) the shipped `xen-hypervisor-4.19.6-7.fc41`, with `rpm -V` clean; (2) my release build of 4.19.6 plus the Qubes 4.19.6-7 patch queue and config, with a test change; (3) the same tree with the change reverted, rebuilt. For 08 the test is EXP-U55-ver's race program in sys-net, run to a crash on arms 1 and 3 and for 20 minutes on arm 2. For 09 it is EXP-U55-ver's run 02 sequence (sys-usb is the old owner, dom0 the new one): the stale mask write must reach dom0's vector on arms 1 and 3 and must not on arm 2. The test changes are internal. They show the mechanism, are described in words, and are neither sent nor linked from a mail.

## Final checks before queueing

- Repeat the duplicate search right before writing. Read XSA-533, 534 and 536-541 after their 12:00 UTC release.
- Council rounds on both mails until clean, then `style-check --kind mail`.
- Publish-ready proof folder per bug, scrubbed of lab hosts, qube names other than the default system qubes, addresses and lane IDs.
- One `kind: mail` queue item per mail.
