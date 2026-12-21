# DOCS-REFRESH-20261221-0954, round 1: answers

Critic: GPT 6.3 Astra (cut and reader). Result: clean, 0 open reader points. `git diff --shortstat`: round 1 artifact 9 files, 61 insertions, 26 deletions; after these answers and the #11437 addition, 10 files, 74 insertions, 33 deletions. The diff grew because #11437 was posted at 10:11 UTC, after the round-1 artifact, and advisory 37 joined the change; round 2 reviews it.

## Cuts

1. #11432 row, "In Qubes OS that is a qube in PV mode ..." -> "this requires a PV qube (not the default) or a stub domain with compromised QEMU": accepted as written.
2. 00a status row, "No [Xen advisory][xsalist] covers this bug. A source check found no fix in Xen.": accepted. The row's own heading says "checked 21 December 2026", so the date stays visible.
3. 00a history, delete "No reply is recorded." on the 10 December line: accepted. The new 21 December line says the team answered neither mail.
4. 00a history, delete ", one day after that follow-up": accepted. The dates of the list carry the timing, and the next sentence still explains the submission-notes problem.
5. 00a history, "A source check found no fix in Xen.": accepted. The bullet is dated 21 December.
6. Folder 01 index, "[qubes-issues#11325][i11325]: reported to ...": rejected. It rewrites older text that isn't stale, and the fragment would break the sentence style of the sibling bullets ("[qubes-vmm-xen#227][pr227] was declined: ...").
7. Advisory 48 status table, "Both disk-driver crashes: [qubes-issues#11434][i11434] (21 December).": accepted. The cell already uses fragments ("... mailed as RFCs on 12 December 2026.").
8. UPSTREAM-STATUS opening, "The last full check covered GitHub, mailing lists and archives, audit mail and project code ...": rejected. Older text that isn't stale, and the rewrite stacks nouns ("audit mail", "project code") and fronts a heavy subject.
9. UPSTREAM-STATUS opening, "Ten more GitHub checks followed, the last on 21 December at 10:08 UTC.": accepted. After the second check at 10:30 UTC, which found #11437, it reads "Eleven more GitHub checks followed, the last on 21 December at 10:30 UTC."
10. UPSTREAM-STATUS rating note, "A later Qubes issue adds its tag to the row without moving it.": accepted as written.
11. and 12. The two Not rated rows (#11433, #11435) rewritten around "We reported this privately ...": rejected. They rewrite older text that isn't stale, and the two sibling rows of that section (vPIC, libxl eject) keep the shared form "The Xen security team answered privately on 16 December ... Private report to the Xen security team, 16 December". The page puts links after that label in every row, so the new issue links stay there too.
13. xen-qemu patch README, "On 10 December marmarek closed [qubes-vmm-xen#227]": accepted.

## Reader

- Answers 1 to 4 match the intent of the change. No edit.
- Answer 5, first question (six issues, four on UPSTREAM-STATUS): that page lists only security findings reported upstream. #11434 and #11436 are `bug:low` and have no Xen security report (#11436 says "I haven't reported this to the Xen Project"). Edit: the README now attaches the upstream-status link to the Xen reports only: "Five of them went to the Xen security team between 10 and 18 December ([upstream status][upstream-status]), and the fixes for one went to linux-block and xen-devel on 12 December." (five since #11437 was added).
- Answer 5, second question (who keeps the mapping): the HVM qube does. Advisory 00a says the stubdomain "can make Xen free a page of host memory while the HVM qube it serves keeps that page mapped read-write". Edit: the UPSTREAM-STATUS row title now reads "Xen ioreq: a compromised stubdomain can make Xen free a host page that its HVM qube keeps mapped."
- Answer 5, third question (advisory 45's MSI-X race never triggered live, yet crashed the hypervisor): same race. Advisory 85 says "Advisory 45 listed this race on 5 December 2026 as item 0013, from source review" and that both default qubes crashed the shipped hypervisor. Edit: the folder 02 index row of 45 now says "an MSI-X table use-after-free race that [85-MEDIUM][a85] later showed live". Advisory 45's own sentences that 0013 "was not triggered live" are a content question beyond this refresh; they're a follow-up in SUMMARY.md.
- Answer 6, the two repeated sentences of the Not rated rows: they came from cuts 11 and 12, which I rejected. The original rows repeat that sentence in all four rows of the section, and each list item is read on its own. No edit.
- Answer 6, the two model lines: kept, because every page names the models of each step (AGENTS.md, model disclosure). Their wording is now the same on advisories 37, 48 and 77: "The 21 December upstream state by Claude Opus 5.5, reviewed by GPT 6.3 Astra."
- Answer 7, testing section: not applicable to tracker pages. The checks (style-check, render `--check`, the gate) are in the lane's SUMMARY.md.

## Added after round 1

#11437 (unchecked `bind_pt_irq` bounds, `sec:mid`) was posted at 10:11 UTC. It went into the README table and the advisory 37 row, the UPSTREAM-STATUS Not rated row of `bind_pt_irq`, advisory 37's status table, Upstream table and model line, and the folder 02 index row of 37. Source: done/XEN-QI-4-issue.md and the posted body (sha256 c4ce7eec).
