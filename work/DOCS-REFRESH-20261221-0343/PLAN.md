# DOCS-REFRESH-20261221-0343: plan

## Problem

After the last refresh (published as `2256a3754`, its checks up to about 22:24 UTC on 20 December), four real-world changes left tracker pages old or incomplete. NOTES.md has every fact with its source and check time.

1. Between 23:03 and 23:27 UTC on 20 December, the R4.3 stable dom0 repository (`current`) got kernel 6.18.68-1, kernel-latest 7.3.9-1, kernel-612 6.12.122-1 and Xen 4.19.6-9 (QubesOS/updates-status#7107, #7108, #7109, #7112). These carry the fixes of QSB-129, QSB-130 and QSB-131 (and QSB-126). Sentences on nine pages still say those fixes are only in the testing repositories, and several tell users to enable `security-testing` for them. QSB-132's GUI daemon 4.3.21 and qubes-db 4.3.4 are still testing only.
2. At 22:11:57 UTC marmarek commented on our fwupd/fwupd#11617 (`sec:low`). He showed `jcat-tool verify` accepting a jcat with only hashes, wants "some standalone verification in front of" fwupd, and asked whether fwupd plans to support Heads updates itself. The last refresh read the snapshot of 22:11:18 UTC, so no page has it.
3. marmarek applied #282 to qubes-gui-agent-linux `release4.3` (22:42 UTC) as version 4.3.22, and qubes-vm-gui 4.3.22-1 reached Arch `current-testing` at 23:28 UTC. Its dependencies match xorg-server 26.1.0-4. Arch `current` still has 4.3.21-1. The README and WORKAROUNDS §26 say R4.3 has no newer package and that `release4.3` still needs the change.
4. The Xen recheck lane (21 Dec) flagged two omissions, both verified here: upstream Xen fixed advisory 37's FEMMS crash on 9 December (`867580e`, also stable-4.20 and 4.22, not 4.19), and the Qubes XSA tracker marks XSA-549 (advisory 45) as not affecting Qubes OS.

Not changed by the window: no new proof folder, QSB or XSA (newest XSA-552), no merge or close of our items. The rust-vmm#1 rebase changes nothing a page states. The XEN-11325 follow-up mail is queued, not sent.

## Options

A. Fix only the sentences that are now wrong (items 1-3), as dated additions, and leave older dated lines as they are.

B. A, but rewrite each "only in the testing repositories" sentence to the current state (stable since 20 December), drop the instructions to enable `security-testing` where the stable repository now suffices, and keep that instruction only as a fallback where a page gives a command. Add the README "20 December 2026" paragraphs (stable uploads first, then the fwupd comment, then the Arch package). Bump a page's "checked" date only where every row it covers was re-checked.

C. B plus item 4 (one sentence in advisory 37, one clause in advisory 45 with its check date moved to 21 December).

D. C plus rewording dated history lines (folder 02 index of 15-18 December, proof pages of 15-18 December, advisories/README.md) to the new state.

## Trade-offs

- A keeps diffs small but leaves pages that tell users the fix is testing-only next to a new sentence saying it is stable, which confuses the reader about what to do now.
- B changes more lines but each changed sentence is a status or instruction a user acts on. Dated history ("on 16 December it was in testing") stays wherever it is labelled as history.
- C adds two verified facts that a lane verdict of this window surfaced. Cost: two short edits.
- D edits dated test records that are still true as written. No reader acts on them, and the brief says not to touch them.

## Choice: C

Pages: README.md (1a step 2; the 20 December entry), advisories/WORKAROUNDS.md ("Install the official updates first", its QSB-129 row, 0A row XSA-547, 0E subsection heading with its old anchor kept and two sentences, §1 workaround, §26 Undo and Permanent fix), advisories/UPSTREAM-STATUS.md (check time, five Fixed-upstream rows, the fwupd row), folder 01 README (date line, rows 01 and 06, two paragraphs), 00a (one timeline line, XSA list check date), 01-HIGH and 06-MEDIUM (status paragraphs), 80 and 81 (workaround lead and fix state, model line), folder 02 README (row 1 and its model line), 45 (check date and the tracker rating), 37 (FEMMS sentence), 08-LOW fwupd (fix state), and the #11425 proof page (one sentence on the later state of 20 December, model line).

Decision record after the council (three prose rounds, GPT 6.3 Astra, each clean): C as planned, with three changes. Advisory 45 keeps its 16 December check date in all three places (the round-1 reader found a 21 December date inside a table headed "State on 17 December 2026", and nothing about XSA-549 packages changed in the window); it gains only the XSA tracker sentence. The WORKAROUNDS QSB-129 row now says which kernels also fix the hash cache bug, because "or newer" made "Still open: the other two bugs" wrong. README 1a step 4 now says 4.3.21 is only in the testing repositories. The answers are in COUNCIL/DOCS-REFRESH-20261221-0343/round-{1,2,3}/RESPONSES.md.

Not changed: SECURITY.md and advisories/README.md (they state only fixed versions or dated history), dated proof pages and docs/audits/*, docs/submissions.md (generated), folder 04 README (row 08 "Changes requested." is still true), README line 13 and the rank rows (no repository state), advisory 39 (the recheck reviewer's XSA-545 point is a content question, not a change of this window; listed as a follow-up).
