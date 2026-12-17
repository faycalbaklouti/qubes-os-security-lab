# DOCS-README-STATUS-20261217: plan

Problem: three rows of the tracker README still show the upstream state from before the merges of 13 and 16 December (OWED.md of UPSTREAM-STATUS-20261217, correction 2). A reader who trusts them thinks the USB keyboard fix and the ISO builder fix are still open and that Wyng has only a mitigation.

## Options

1. Put the new state into the existing upstream cells, in the README's own annotation style (`(closed as completed)`, `(merged on 16 Dec 2026)`, `(open)`), and rewrite only the `Upstream:` sentence of the Wyng row. Every other line stays as it is.
2. Also rewrite the descriptions of the three rows in the past tense and the 1b intro sentence "All five are still open upstream (checked 15 December 2026)".
3. Replace the per-row state with links to `advisories/UPSTREAM-STATUS.md`.

Trade-offs: option 1 is the smallest diff and keeps the README conventions (reference-style links, state in parentheses after each link). Option 2 fixes more text but touches lines the brief says to keep, and other docs lanes edit this README too. Option 3 hides the state behind a click, while every other row in the README shows its state inline.

Choice: option 1. The brief says to keep every other line untouched. The stale intro sentence of section 1b (line 62) and the copy-out row (line 70, fixed by fepitre's qubes-builderv2#276) go into SUMMARY.md as follow-ups with ready text.

## Facts the rows will state (all checked 17 Dec 2026, 03:35 to 03:55 UTC)

- qubes-anaconda-addon#30 merged into `main` by marmarek on 16 Dec 20:39 UTC. qubes-issues#11408 closed as completed at the same second. The newest R4.3 package in updates-status is anaconda-addon v4.3.4 (September), so no R4.3 package has the fix. #11408 carries `devel-host-cur-test` (R4.4 development testing).
- qubes-builderv2#275 by fepitre merged by marmarek on 16 Dec 14:54 UTC. It closed qubes-issues#11391 as completed. Our qubes-builderv2#273 was closed unmerged 56 s later. qubes-issues#11392 and qvm-create-windows-qube#102 are open, with no comments or reviews.
- Wyng: tasket opened codeberg.org/tasket/wyng-backup/issues/311 on 11 Dec and closed it on 13 Dec 20:56 UTC with "Patches have been pushed to 08beta and 09alpha." `08beta` has 736a4b1654 (11 Dec) and b0e1597237 (13 Dec). `09alpha` has a25784208b (11 Dec). Both branches now raise "Option --encrypt=off is required to access un-encrypted archives." The newest tag is v0.8.1 (31 May). SecureDrop PR #2071 is still open.

## UPSTREAM-STATUS.md

The council round-1 on the page (UPSTREAM-STATUS-20261217) came back clean: style cuts and reader questions, no blocking point. The reader asked whether the linked sources support each status. Checking the Wyng sources found two errors, both fixed here: the `tasket/wyng-backup#311` link points to GitHub, where that issue doesn't exist (404), instead of Codeberg, and the commit list names two `08beta` commits for both branches. The page's counts match its entries. The reader's two questions about the state definitions are wording, not wrong facts, and go to SUMMARY.md.
