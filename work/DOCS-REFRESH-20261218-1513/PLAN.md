# DOCS-REFRESH-20261218-1513: plan

## Problem

Since the last refresh (facts of 18 December about 10:10 UTC, published as tracker commit `db6166707`), the audit filed QubesOS/qubes-issues#11425, opened QubesOS/qubes-core-admin#1048 to #1051, answered marmarek on qubes-linux-kernel#1438 and ben on #1045, #1046 and #1047, and published the input-diversion audit with two proofs. The tracker pages don't say so yet: the README's 18 December entry ends before these events, the coverage page still lists input diversion as four tracks "each checked by a second model family", and five proof pages don't name the pull request or issue they support. The proof index also shows internal lane names in its first column, which public pages must not carry, lacks the new PR numbers and has no row for one new proof.

## Facts and their sources (checked 18 December, 15:14 to 15:40 UTC)

- New items and states: docs/submissions.md of 10:04 and 14:05 UTC; JUDGE-QUEUE/done of 10:56 to 14:11 UTC; GitHub snapshot of 15:17 UTC (239 open items, none merged or closed since 10:04; maintainers labelled #11423, #11424 and #11425).
- #11425 facts and the workaround: the issue body (snapshot) and its proof folder logs, quoted byte for byte.
- #1048 results: its proof README table (5 of 5 failed on 7.3.9-1 and on 6.18.66-2, 5 of 5 passed on 7.3.9-104).
- Input diversion: docs/audits/input-diversion-2026-12-18.md and the STATUS of the four verifier lanes (two verified, two stopped by provider filters).
- Unchanged: R4.3 dom0 `current` still has Xen 4.19.6-7 and GUI daemon 4.3.20 (15:26 UTC); secpack head `32b11ee0` (QSB-132); newest XSA is XSA-552; the R4.3 Arch repositories have no qubes-vm-gui newer than 4.3.21-1 (15:33 UTC); qubes-gui-agent-linux#282 is open.

## Options

A. Minimal: three paragraphs in the README's 18 December entry and one link sentence on each of the five proof pages.
B. A, plus a WORKAROUNDS section 26 for the tested Arch Linux workaround, the outcome in the coverage page's input-diversion bullet, and the proof index rows: PR numbers for today's records, the lane names replaced by the repository from each folder name, and the missing row.
C. B, plus a rewrite of the whole proof index to clear its 68 style-check failures and its table-width error.

## Trade-offs

- A leaves Arch template users without the workaround on the page meant for workarounds (its contents table has a Templates row), leaves a wrong statement on the coverage page, and leaves the lane-name leak.
- C rewrites about 50 generated rows for wording ("nested lab", KSM, "Three-arm"). That is a page rewrite with its own review. The publisher would also keep adding lane names to new rows until `docs_publish.py` is fixed, so a rewrite now would not stay clean.
- B corrects everything that is now old, incomplete or a leak, with edits a reader can check in the diff.

## Choice

B. The owner's preference: the user asked to "keep them up to date in general"; the refresh brief names WORKAROUNDS for "a new workaround"; the workspace rules forbid internal lane names in public; and the previous refreshes listed notable reports and user-facing non-security fixes (#1438) in the README's dated entries but not performance pull requests, so #1049 to #1051 and the review replies stay off the README.

Out of scope, with the reason, in SUMMARY.md: UPSTREAM-STATUS (labels don't count as answers there, #11425 and #1048 aren't security findings, and heads#2295 got only a bot review); the remaining 53 failures and the width error of the proof index (follow-up, together with the publisher fix).
