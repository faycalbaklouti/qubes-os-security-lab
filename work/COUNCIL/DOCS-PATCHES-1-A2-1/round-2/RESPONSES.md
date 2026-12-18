# DOCS-PATCHES-1-A2-1, round 2: answers (author Claude Opus 5.5)

Round 2 ran on the pages with the round-1 outcomes applied. Critic: GPT 6.3 Astra (cut pass and reader test). Result: clean, 0 open reader points, 37 cuts. As in round 1, a cut is applied unless it drops a fact the brief requires to keep or breaks a rule of the description skill. The answers to the reader added new wording, so round 3 reviews it.

`git diff --shortstat` against the base commit, before this round: 7 files changed, 564 insertions(+), 162 deletions(-); after the answers below: 7 files changed, 564 insertions(+), 162 deletions(-).

## Cuts

| # | Cut | Outcome |
|---|---|---|
| 1 | "[docs/submissions.md](...) lists every issue and pull request this audit opened and its current state." | applied |
| 2 | "Their old files now contain a `WITHDRAWN` notice instead of a usable diff." | applied |
| 3 | "Buggy first versions have a `v2`." | applied |
| 4, 5 | "Tests used containers, harnesses and builds only. Nothing was installed in a live qube." and the harness twin | applied |
| 6 | "The retractions concern the claimed impact, not the code." | applied |
| 7, 8 | "[Third-pass table](...)." and "[Fourth-pass table](...)." | rejected: fragments that drop the folder names; the sections under the headings Third pass and Fourth pass start with the folder link |
| 9 | "See the table above for the later upstream pull requests." | applied |
| 10 | "The tables reflect 2 December 2026." | replaced by the answer to the reader, below |
| 11 | "Eight more were withdrawn after review of Trace 20 and the QEMU patches." | applied |
| 12 | "CI checks each archive's SHA-256." | rejected, as in round 1: drops that the archives are not reformatted to silence a warning |
| 13 | "To verify them, run in `patches/`:" | applied |
| 14 | DELETE "A withdrawal is not a new verified fix." | rejected: the warning is part of the record and stops readers from treating a withdrawal as a fix |
| 15 | "Reviewers found new bugs in seven. ..." | applied |
| 16, 17 | clipboard time check sentences | applied |
| 18 | "The first version counted qube and dom0 writes against the same entry, data size and watch limits." | applied (no possessive) |
| 19 | "The daemon stops handling new messages from a qube until it resumes reading replies." | applied |
| 20, 21 | backports lead and item 2 | applied |
| 22 | core-admin lead "The two dom0 admin patches were ..." | rejected: the first sentence would name code and no longer say that the page records the tests of first versions |
| 23 | DELETE the first sentence of the fourth-pass lead | rejected, as in round 1 |
| 24 | "`verified/` has replacements for every valid defect here." | applied |
| 25 | "All ten applied to copied sources." | rejected: drops "only", which is the point of the section |
| 26 | third-pass lead | rejected, as in round 1 |
| 27 | DELETE "Some of the issues behind this folder were also fixed upstream:" | rejected: it introduces the list of upstream fixes, which differs from the replacements of the paragraph before it |
| 28 | "Passing these checks didn't establish that a patch was safe." | applied |
| 29 | "The strict build still fails." | applied |
| 30 | "Xen moved `guest_physmap_add_page()` from `p2m.c` to `xen/arch/x86/mm/physmap.c` by 4.19.6." | applied |
| 31 | "The `if ( !rc )` guard in `xen/common/grant_table.c` prevents failed transfers from publishing `GTF_transfer_completed`." | applied: the section opens with the two files the patch changes |
| 32 | "The third pass changed no `patches/*.patch` files, ..." | rejected, as in round 1: the base page says second-pass patch files |
| 33 | "[docs/submissions.md](...) lists upstream submissions and their current state." | applied |
| 34 | "Separate folders and `.diff` files prevent double counting in the `.patch` totals:" | applied |
| 35 | "Two cases need an extra option:" | rejected: drops "When you apply them yourself", which answers the round-1 reader about the two claims |
| 36 | "Models from multiple families reviewed the patches over several rounds." | applied |
| 37 | "On other waves, Bedrock outages and provider output filters left Fable reviews incomplete." | rejected: drops that they are recorded as incomplete rather than counted as completed |

## Reader

- Answer 5, `git am --whitespace=error` and the three packaging patches: the page keeps both statements of its base (every patch passes the check against its baseline; apply these three with `--whitespace=nowarn`). Since round 1 the second one reads as advice for applying them. This lane didn't rerun the check, so SUMMARY.md lists it as unverified.
- Answer 5, review counts for P1 (19 files) and P3 (20 files) against the review records (18 for one P1 reviewer, 18 in the P3 round): the counts in the fold are those of the base page and of the review records it links; the folder counts come from the file listing. The mismatch is listed in SUMMARY.md as not reconciled by this lane.
- Answer 5, "which fixes were available on 2 December" in the withdrawal tables: fixed. The table intro now says that the reasons are the record of 2 December 2026 and that sentences starting with a later date give the state since then, and each later sentence now starts with its date (3 December for Trace 27, 11 December for QSB-129, 18 December for the open pull requests). "There is no working kernel fix." stays as the 2 December record.
- Answer 6, skimmed sentences: kept for the reasons of round 1 (facts of the record; the model line and the disclosure are required).
- Answer 7: no Testing and verification fold on tracker pages.
