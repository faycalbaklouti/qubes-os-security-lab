# DOCS-REFRESH-20261221-0343, round 1: responses

Author: Claude Opus 5.5. Critic (cut and reader): GPT 6.3 Astra. Result: clean, 0 open reader points. `git diff --shortstat` before the round: 14 files changed, 56 insertions(+), 42 deletions(-); after the answers below: see round 2.

## Cuts

| # | Cut | Outcome |
|---|---|---|
| 1 | README 1a step 2: "has had all the fixes above except QSB-132" | Accepted as written. |
| 2 | README 20 Dec, #282 paragraph: "Templates using the stable `current` repository still can't update because it has 4.3.21-1" | Accepted as written. |
| 3 | 00a "What to do": the source check and the XSA list in two sentences | Accepted as written. Both facts stay (12 Dec source check, 21 Dec XSA list up to XSA-552). |
| 4 | 00a timeline: delete "It doesn't change the ioreq code either." | Accepted. The line above it already says neither 4.19.6-8 nor 4.19.6-9 changes the ioreq code. |
| 5 | 06-MEDIUM: rewrite of "Of the two netback fixes, only XSA-546 was applied..." | Rejected. Older text on the same line as my edit, not stale; rewriting it widens the refresh beyond what changed, and it drops the example version a reader compares with. |
| 6 | Folder 01 README: rewrite of "Upstream, XSA-546 was applied in the three QSB-129 kernel packages..." | Rejected for the same reason: older, still true text. |
| 7 | Folder 01 README: delete "The Qubes bulletin is [QSB-129][qsb129]." | Rejected: older, still true text, and the paragraph's only link to the bulletin. |
| 8 | Advisory 45: "As of 21 December 2026, no Qubes package carried XSA-549" | Moot. Reader point 5c showed the 21 December date sat in a table headed "State on 17 December 2026", so I reverted the three date bumps of advisory 45 to the original 16 December check. Nothing about XSA-549 packages changed in the window: 4.19.6-9 is the same package the page already names. The page keeps only the new tracker-rating sentence, a fact from 15 December that fits the 17 December table. |
| 9 | 80 and 81: "Xen 4.19.6-9 brought the fix to the stable current repository on 20 December 2026." | Accepted on both pages. |
| 10 | 80 and 81: "If `rpm -q xen-hypervisor` still shows a version below 4.19.6-8, use the testing repository:" | Accepted on both pages. "still" keeps the order (after the update). |
| 11 | 08-LOW: delete ", the bug this page describes" | Accepted. marmarek showed the `jcat-tool verify` behaviour, and the page's bug is the upstream code relying on it, so the clause slightly overstated. |
| 12 | UPSTREAM-STATUS opening sentence rewrite | Rejected: older text, not stale. "each project's response" would also narrow "what each project has done". |
| 13 | UPSTREAM-STATUS blkback row: "Fixed R4.3 kernels have been in testing since 10 December and in stable since 20 December" | Accepted as written. |
| 14 | UPSTREAM-STATUS netback row: "Fixed kernels reached R4.3 stable on 20 December." | Accepted as written. |
| 15 | WORKAROUNDS "Install the official updates first": "has had all the fixes below except QSB-132" | Accepted as written. |
| 16 | WORKAROUNDS §26: "Its X ABI requirements match xorg-server 26.1.0-4 exactly." | Accepted as written. |

## Reader questions (answer 5)

- a. "The README's verification step requires GUI daemon 4.3.21, but a normal stable update still installs 4.3.20." Fixed: step 4 now adds "Until 4.3.21 reaches `current`, only the testing repositories have it."
- b. "The workarounds table says the other two netback bugs remain open, although the newer stable kernels fix XSA-547." Fixed, a real inconsistency that my "or newer" edit created: the QSB-129 row now says kernels from 6.18.68, 7.3.9 and 6.12.122 on also fix the hash cache bug, and "Still open" names only the `xdp-headroom` loop. This matches section 0A ("The hash cache bug is fixed in 6.18.68, 6.12.122 and 7.3.9 and newer").
- c. "Advisory 45's table says 'State on 17 December 2026' but contains a December 21 check." Fixed by reverting the date bumps (see cut 8).
- d. "The Arch proof page opens with a present-tense failure ... Has anyone tested the actual 4.3.22-1 package yet?" Fixed: the page's lead is now past tense and dated ("On 20 December the fix was on `main`, but ... still stopped"), and the note ends "and no update was tested with 4.3.22-1". No, nobody in this audit tested 4.3.22-1 yet; WORKAROUNDS §26 and the README say so too.

## Sentences the reader would skim (answer 6)

- The list of GitHub check times on UPSTREAM-STATUS: kept; the page records each check. A rewrite of the whole opening, latest decision first, is a follow-up beyond a refresh (the previous refresh noted the same).
- "On 15 December 2026 the `stable-6.18` branch ... was in current-testing", "Linux 7.3.9 and 6.12.122 contain both fixes too ...", "The Qubes bulletin is [QSB-129]", and the 16 December repository state with its log link on 80 and 81: older, dated, still true, kept (they back the log links).
- "The 21 December fix state by Claude Opus 5.5, reviewed by GPT 6.3 Astra.": the model disclosure, required, kept.

## Answer 7

Not applicable: tracker documentation has no Testing and verification fold.

## Also changed by the author in this round

- Advisory 37: "Upstream Xen fixed the FEMMS crash that patch `0006` addresses on 9 December 2026, with Jan Beulich's commit `867580e` on staging." The earlier wording "the FEMMS crash of patch `0006`" could be read as a crash caused by the patch.
- WORKAROUNDS QSB-129 row wording: "Kernels from 6.18.68, 7.3.9 and 6.12.122 on" (no double "and").
