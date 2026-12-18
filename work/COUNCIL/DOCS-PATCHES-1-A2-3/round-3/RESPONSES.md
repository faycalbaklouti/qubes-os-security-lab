# DOCS-PATCHES-1-A2-3, round 3: answers (author Claude Opus 5.5)

Round 3 ran on the pages with the round-2 outcomes and the answer to the round-2 reader applied. Critic: GPT 6.3 Astra (cut pass and reader test). Result: clean, 0 open reader points, 26 cuts. This is the last round, so no new wording of the author's was added after it: each cut was taken exactly as written or rejected.

## Cuts

Applied exactly as written (17): 2, 3, 4, 5, 6, 9, 10, 11, 12, 13, 15, 18, 19, 22, 24, 25, 26.

Rejected (9):

| # | Cut | Reason |
|---|---|---|
| 1 | DELETE "The script passes `sh -n`." | drops the only check recorded for the script |
| 7 | "which `11319` uses." | as in round 2: drops the dependency of `11319` on `11318` |
| 8 | "Both were rebased ... Their replacements no longer apply on `da440b65e2`." | drops that the rebased files replace the older ones, and "their replacements" is ambiguous |
| 14 | "QEMU's own renderer path is still unchecked." | drops that the statement is a note of the review |
| 16 | PR queue lead with `git format-patch` first | as in rounds 1 and 2 |
| 17 | "Most went upstream in revised form that day." | as in round 2 |
| 20 | expansion lead starting with a date | as in rounds 1 and 2 |
| 21 | c1 lead "The 8 patches cover ..." | drops that these are the most used community projects, and the first sentence would name code |
| 23 | "and `sd-log`. All upstream suites passed." | drops the suite counts (`21/21` `log`, `110` `export`, `6/6` Rust `proxy`, `30/30` Python `proxy`) |

## Reader

- Answer 5, "does the exception count fixes or files" (core-python, `11319` on `main` and `release4.3`): the base page says "one exception"; the dependency holds for both files of `11319`. Listed in SUMMARY.md; the page is unchanged after the last round.
- Answer 5, "only `v2` remains, but entries 39 and 53 describe `v3`": both are later revisions recorded in their own rows (39 v3, withdrawn; 53 v3, the head of qusal#148). Listed in SUMMARY.md as an imprecision of the base sentence.
- Answer 5, "do the linked submissions cover the whole patch": answered in round 2 (named only where title and commits match).
- Answer 6, skimmed sentences: kept; they are facts of the record or the required footer.
- Answer 7: no Testing and verification fold on tracker pages.
