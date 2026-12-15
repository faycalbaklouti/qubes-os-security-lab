# Clarity judgement: QubesOS/qubes-core-admin#1016 (head d70e16bf)

Read: live body (15.4 KB, 7 folds), codecov bot comment only, no reviews or inline comments, diff (+184/-5, 2 commits).

What a maintainer needs first: what hangs (dom0 GetDate/qvm-sync-clock waiting forever on a clockvm that never answers), what the change does (one at a time, 10 s per call, 60 s queue wait), and the separate dom0-as-clockvm fix. The first three paragraphs already do this well; left as is.

Decisive evidence: the main-vs-PR table is visible and right. Missing: a link to the published proof, and the answer to the obvious question "why do 29 of 60 callers fail on main with a slow clock qube?" (they get an empty answer with rc 0). Added both.

Folds: 7 blocks is more than anyone opens. Setup (contains the whole GPL header of a wrapper script) and Restore (lists unrelated lab qubes, raises questions) move behind the link. Every block also carries runs of an earlier PR head ("oldhead"), which is an editing diary for a reader of the current branch and makes the traces twice as long; those lines are left out of the excerpts with a note, full logs linked. (c) and (d) merge into one block. The unit-test block ended with an empty "checks:pylint" header that looks like missing output; it now says that pylint printed no messages.

Kept: all caveats (no real grant-page exhaustion, no real suspend/resume), KSM off, versions, the #253 pointer, Related-to line, disclosure last.
