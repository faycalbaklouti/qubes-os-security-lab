# DOCS-PATCHES-1-A2-1, round 1: answers (author Claude Opus 5.5)

Pages: patches/README.md, patches/WITHDRAWN.md, patches/backports/README.md, patches/third-pass/README.md, patches/fourth-pass/README.md, patches/core-admin-evidence.md, patches/verified/README.md.

Critic: GPT 6.3 Astra (cut pass and reader test). Result: clean, 0 open reader points, 27 cuts. The cuts were applied by hand to the page sources, except where a cut drops a fact the brief requires to keep (every fact, number and date stays) or breaks a rule of the description skill.

`git diff --shortstat` against the base commit, before this round: 7 files changed, 564 insertions(+), 162 deletions(-); after the answers below: 7 files changed, 564 insertions(+), 162 deletions(-). The answers changed wording inside lines, so the line counts barely move; the text is shorter where cuts removed repeated sentences, and a few sentences were added where the reader asked for missing context.

## Cuts

| # | Cut | Outcome |
|---|---|---|
| 1 | README lead "holds the audit patches and their test notes" | applied |
| 2 | README "Older passes remain here to preserve links and history." | applied |
| 3 | "## Issue status" | applied (no inbound links to the old anchor) |
| 4 | DELETE "They are for review only." | applied: the heading says review-only |
| 5 | "The table above lists the later upstream pull requests for these fixes." | applied |
| 6 | DELETE the sentence on archived bytes of the second group (WITHDRAWN) | applied: the lead of the page says it |
| 7 | "CI checks each archive's SHA-256." | rejected: drops the fact that the archives are not reformatted to silence a warning, and adds a possessive |
| 8 | "Seven introduced bugs, one was superseded ..." | applied with a change: "Seven had new bugs that reviewers found, one was superseded by an upstream fix the same day, ..." keeps "reviewers found" |
| 9 | "to a qube's and dom0's writes combined" | rejected: two possessives in one sentence (W12); the current sentence already avoids them |
| 10 | "Each commit's test fails before it and passes after it" | applied (also on the backports page) |
| 11 | core-admin lead starting "The test counts cover ..." | applied with a change: the lead keeps "This page records how the first versions ... were tested" so that its first sentence says what the page is and names no code; the long sentence is split as the cut proposes |
| 12 | DELETE the first sentence of the fourth-pass lead | rejected: it is the only sentence that says what the page is and when it was true; without it "Don't use them" has no referent |
| 13 | "Upstream fixes:" | applied |
| 14 | DELETE the signpost to later pull requests | applied |
| 15 | DELETE "Two things stay open." | applied |
| 16 | third-pass lead "These `git format-patch` series target ..." | rejected: drops the date and that the folder is a record; a lead that starts with code also fails the lead rule |
| 17 | DELETE "The sections below keep the record of 2 December 2026." | applied: the next heading has the date |
| 18 | "missed both regressions in group 0" | applied with a change: "missed both regressions", because the container and hotspot regression is not about group 0 alone |
| 19 | third-pass isolation sentence | applied with a change: keeps "the second-pass patch files" in `patches/*.patch`, which the original names |
| 20 | verified lead "The 405 verified patch files cover ..." | applied |
| 21 | "The traces below document live runs ..." | applied |
| 22 | DELETE the per-subfolder counts in the post-saturation paragraph | applied: the same counts are in the post-saturation bullet of "How the patches were built and tested" |
| 23 | "Separate folders and `.diff` files keep the `.patch` totals fixed and prevent double counting:" | applied |
| 24 | DELETE "These rules say what to apply where." | applied |
| 25 | "The component, Rust, Python, kernel and hypervisor builds used `-Werror` ..." | applied |
| 26 | "Both review families passed all six files" | applied: the heading has the date of the rebase |
| 27 | "Reviews blocked by provider outages or output filters count as incomplete." | applied |

## Reader

- Answer 5, "every patch passes `git am --whitespace=error`, then names three that need `--whitespace=nowarn`": the base page states both. The options are now introduced as advice for applying the files ("When you apply them yourself, two kinds of repository need an option"), so the page no longer reads as two contradicting claims. The underlying claim was not retested by this lane and is listed as unverified in SUMMARY.md.
- Answer 5, fourth pass "12 remaining changes were only checked to apply" against the sanitizer test of patch 26: the sentence now says that in that check the 12 remaining changes were only checked to apply, and that patch 26 also has the sanitizer test described below. The lead keeps the breakdown 14 withdrawn, 10 checked only to apply, 1 partial (23), 1 one-line fix with a sanitizer test (26).
- Answer 5, "recommends deploying `11317c` with `11317d` and the `11327` XenStore patch, but both reports were retracted": the README now says under the status table that the retractions concern the claimed impact, not the code, that the replacement patches stay in `verified/`, and that the narrower source bugs of #11317 are in 02-MEDIUM. Sources: advisories/retracted/README.md (RETRACTED-03: "The narrower source bugs are in 02-MEDIUM"), the folder listing of `verified/`.
- Answer 5, counts and digests: the counts were checked against the folder listing of the base commit (core-python 25, userspace-c 25, linux-kernel 14, xen-qemu 18, frontiers 20, saturation 133, post-saturation 94, expansion 76), and all 18 archive digests match the files (checked with sha256 in this lane). Both checks are listed in SUMMARY.md.
- Answer 6, skimmed sentences: kept. They hold facts of the record (subfolder names, the dates of rebases and refreshes, where `guest_physmap_add_page()` lives, what the third pass left unchanged, when the review notes were resolved), and the brief requires every fact to stay. The model line and the disclosure are required on tracker pages.
- Answer 7: tracker pages have no Testing and verification fold; SUMMARY.md records how the links, counts, digests and upstream states were checked.
