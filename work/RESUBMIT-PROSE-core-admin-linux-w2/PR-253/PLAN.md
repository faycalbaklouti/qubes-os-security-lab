# PLAN: closing text for QubesOS/qubes-core-admin-linux#253 (prose step, 15 Dec 2026)

Author: Claude Opus 5.5 (lane RESUBMIT-PROSE-core-admin-linux-w2; the writer gate chose Opus 5.5 because Fable 5.2 was unavailable).

## Problem
The code lane withdraws #253: the judge closes it with one comment and pushes nothing (council RCALW2-253 round 1, clean). The comment has to give the decision and its reason in two or three sentences (code lane FACTS.md). The body on GitHub was written by Gemini 4 Neon and Gemini 4 Carbon. It says "dom0 loads `xen-gntalloc` from the initramfs" and that the new file sorts "before `/etc/modprobe.d/` admin overrides". The 15 Dec review found the first unverified: nothing in this repository loads the module from the initramfs. It found the second wrong for administrator files named `00-*`. The body has no Models used line.

## Options
A. Closing comment only, as the code lane decided. The body stays as it is.
B. Closing comment, plus a shorter body written again in the repository form. The body keeps what the patch changes and the 12 Dec results, with their two folds. It drops the initramfs claim and corrects the sort-order claim. It states the two limits found on 15 Dec: an administrator's explicit 1024 counts as unset, and no boot test was run. It ends with `Related to QubesOS/qubes-issues#11373`, the Models used line and the disclosure. The reason for closing stays in the comment only.
C. Closing comment only, but its trailer discloses every step of the PR (patch, tests, reviews, decision, text), so that the disclosure is on the thread without a body edit.

## Trade-offs
- A is the least work and matches the code lane's council (round 1, Astra point 8: "one comment, decision first, one reason, the companion PR link, the disclosure; no history, designs, folds or process details"). It leaves two inaccurate statements and no model line on a public page that people searching for the gntalloc limit will find.
- B leaves only verified statements and the full model line on the page. The user asked on 14 Dec to "always disclose fully which models used for all steps in all issue/PRs", and AGENTS.md says issue bodies and answers carry "the latest verified information", edited in place. A body edit sends no notification. But a closed PR's body is rarely read, the judge makes a third API call, and the body needs its own council round.
- C completes the disclosure without an edit. But the trailer would list five steps under a three-sentence comment, and the inaccurate statements stay.

## Maintainers' preference
Maintainers here read the closing comment, not a closed PR's body. Closed-without-merge PRs in this repository end with one short comment (guide section 6), so the comment is the same in A, B and C. Nothing in the repository says what maintainers want in a closed PR's body. The deciding rules are ours: disclosure on every PR and only verified statements on public pages. I recommend B. The council's earlier "no history, designs, folds" point governs the comment, and B keeps the comment exactly that short.

## The comment (all options)
Facts 1-4 and 8 of the code lane's FACTS.md: the decision first; the reason (a higher limit only postpones running out of grant pages while calls to an unresponsive clock qube pile up); QubesOS/qubes-core-admin#1016 bounds that wait (no number of seconds); no user report found of the limit being reached in normal use; then `Written with AI assistance (decision by Claude Opus 5.5, review by GPT 6.3 Astra and Gemini 4 Neon, text by Claude Opus 5.5).` No offer, apology, history, headings, lists or folds.

## Title
Unchanged: `dom0: raise default xen_gntalloc limit to 65536 pages [bug:mid]`. The PR is closed, SEC-KIND-XFAM/final has no change for it, and QubesOS/qubes-issues#11373 carries the same tag.
