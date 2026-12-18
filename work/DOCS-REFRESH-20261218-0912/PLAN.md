# DOCS-REFRESH-20261218-0912: plan

Problem: since the last refresh mark (17 December 2026, 10:32 UTC), QSB-131 and QSB-132 and their packages, 13 reports sent on 17 December, the issues and pull requests of 17 and 18 December, and new advisories changed what the tracker should say. Several user-facing pages still say the old thing: "not reported", "open" for merged or closed items, counts of 16 December, a bulletin table without QSB-131 and QSB-132. Two finished docs patches that would have fixed part of it (DOCS-README-STATUS-20261217, DOCS-UPSTREAM-STATUS-20261217-1430) were never published and no queue will publish them.

## Options

1. Edit in place every page whose statement is now wrong or incomplete, with the date of each check. Reuse the still-valid hunks of the two unpublished patches after re-checking each fact, and rewrite the hunks that went stale (the EXP-U36 run now covers R4.4 too; advisory 91's "fix in progress" has no evidence). Leave advisories/UPSTREAM-STATUS.md alone: three lanes checked it until 18 December 05:57 UTC, and the only later event (marmarek on QubesOS/qubes-linux-kernel#1438 at 07:15) concerns a non-security pull request that the page doesn't list.
2. As 1, but only events after 10:32 UTC. That leaves "not reported" on pages whose reports went out on the morning of 17 December, because no refresh ran then.
3. Also rewrite dated records (the maintainer-triage table of 11 to 12 December, the submission manifest and the unsent-patch accounting of 12 December). Their status lines carry their own dates, so they are records, not current statements.

Preference of this tracker's rules (DOCS-REFRESH and DOCS-FABLE templates, the earlier status lanes): keep every fact, file name and verbatim block; change only what is out of date; cite each source. Choice: option 1.

## Decisions

- README 1a gets QSB-131 (Xen 4.19.6-9, XSA-552) and QSB-132 (qubes-gui-daemon 4.3.21). QSB-131 belongs there by the table's own rule: QSB-126 is listed because it is "the same check as the `11327-01` patch", and XSA-552 fixes the race that `11327-02` fixes (advisory index, folder-01 README). The version checks, restart steps and repository state follow the bulletins' Patching sections and the R4.3 repository listings of 18 December 09:26 UTC.
- README: opening count (four bulletin fixes: ranks 3, 4, 9, 10), status dates, the 1b intro and three 1b rows (README-STATUS wording, re-checked), the 1c row of #1029 (now regression tests; the fix is vmm-xen#231 and stubdom-linux#78, the handler change the draft #1044), two section 2 rows (README-STATUS wording), the index rows of section 3, and Recent changes for 17 and 18 December. The 16 December entry gets one sentence for the 9 later folder 02 reports and the 6 folder 04 reports of that day, pointing to the folder indexes instead of 15 new rows.
- advisories/README.md: counts and the per-day lists; the instruction-pointer paragraph's count of reports without that check (26 to 44).
- Folder 04 index: all 11 reports in its table, each row from its advisory's first paragraph and fix state.
- WORKAROUNDS.md: QSB-132 in "Install the official updates first" and sections 2 and 18.2; 4.3.20 in `current` (section 12); the merged USB keyboard fix (14.1); split-gpg#125 (Split GPG); the #6829 pull requests.
- Advisories: folder 04 pages 02 to 08 and 10; folder 02 pages 07, 23, 67, 69, 76, 79, 85, 86, 87-LOW, 91. Audit pages exp-u33, u36, u37, u39, u41, u43, u48, u49, u50, u52, u55, u56, u62, u64. Two proof READMEs with a wrong status line.
- Not added: a workaround for the Whonix grant-table panic. It would turn off a Whonix hardening setting and was never reviewed as advice; it goes to the follow-ups.
- Check: render_md.py (`--check` and screenshots), style-check `--kind issue` against each page's base counts, the push gate `verification/maintainer-triage/check_index.py`, and a prose council on docs.patch until clean.

## Decision after round 1

Round 1 (GPT 6.3 Astra, cut and reader): clean, 0 open reader points. Option 1 stands. 8 of 30 cuts taken, 5 of them adapted; the rest touch unchanged sentences or would add fragments, noun stacks or lost antecedents (round-1/RESPONSES.md). From the reader: the 1c row says which fix the HVM proof tested, the folder 04 gRPC row says the setup is not the default, and the 17 December report list is one sentence. The screenshots also led to a two-column folder 04 table, because three columns overflowed a phone.

## Decision after round 2

Round 2 (GPT 6.3 Astra): clean, 0 open reader points. 4 of 12 cuts taken (round-2/RESPONSES.md). The reader's question on the HVM proof led to a link to the regression-test record, which shows the new fix pull requests working. Round 3 reviews the result and is the last round.

## Result of round 3

Round 3 (GPT 6.3 Astra): clean, 0 open reader points. None of its 7 cuts is applied, because no edit may follow the last round (round-3/RESPONSES.md); docs.patch is that round's artifact. Two reader points go to the follow-ups: the QSB-132 check for a separate GUI domain, and a sentence in the README 1c row on what the new HVM fix does.
