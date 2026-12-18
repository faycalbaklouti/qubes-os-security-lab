# DOCS-PATCHES-1-A2-1, round 3: answers (author Claude Opus 5.5)

Round 3 ran on the pages with the round-2 outcomes and the answers to the round-2 reader applied. Critic: GPT 6.3 Astra (cut pass and reader test). Result: clean, 0 open reader points, 31 cuts. This is the last round (at most three), so no new wording of the author's was added after it: each cut was taken exactly as written or rejected, and the reader's questions are answered here and in SUMMARY.md without changing the pages.

## Cuts

Applied exactly as written (21): 2, 3, 4, 5, 6, 7, 8, 10, 11, 12, 13, 14, 20, 21, 22, 23, 25, 27, 29, 30, 31. Cut 30 also removes the internal name `lane7` from the review fold, and cut 31 the provider name.

Rejected (10):

| # | Cut | Reason |
|---|---|---|
| 1 | "Current audit patches and test notes are in `verified/`" | changes the meaning: the test notes of the older passes are in this folder, not in `verified/` |
| 9 | "CI checks each archive's SHA-256." | as in rounds 1 and 2: drops that the archives are not reformatted to silence a warning |
| 15 | core-admin lead naming the two patch files first | as in rounds 1 and 2: code in the first sentence |
| 16 | DELETE the first sentence of the fourth-pass lead | as in rounds 1 and 2 |
| 17 | "All ten applied to copied sources." | as in round 2: drops "only" |
| 18 | "Deletes `common.h`, ..." | drops the verdict "Fails the quality bar" of the base |
| 19 | third-pass lead | as in rounds 1 and 2 |
| 24 | "The third pass changed no `patches/*.patch` files, ..." | as in rounds 1 and 2: the base says second-pass patch files |
| 26 | "Two cases need extra options:" | as in round 2 |
| 28 | "Upstream: 422 passed, 1 skipped. All 80 lab regression tests pass; 50 fail without the patches." | a label fragment and a semicolon (S6) |

## Reader

- Answer 5, `--whitespace=error` against `--whitespace=nowarn`: answered in round 2; listed in SUMMARY.md as a claim of the base page not rerun by this lane.
- Answer 5, "the index says builds suppressed no warnings, but the kernel section lists `-Wno-unused-parameter`": the base page states both ("zero suppressed warnings" and the Kbuild `KCFLAGS`). Listed in SUMMARY.md; the page is unchanged after the last round.
- Answer 5, review totals against 94 post-saturation files: answered in round 2; listed in SUMMARY.md.
- Answer 6, skimmed sentences: kept; they are facts of the record or the required footer. "All are fixed (evidence)." closes the account of the split-gpg rebuilds.
- Answer 7: no Testing and verification fold on tracker pages.
