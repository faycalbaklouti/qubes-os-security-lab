# Tracker note: review of a published patch (QubesOS/qubes-issues#1962 (mfc's issue), our comment 7649654888 of 12 Dec)

Internal note, written by Claude Opus 5.5 in lane DISCLOSURE-REVIEW-20261217 on 17 Dec 2026.

What was reviewed: proofs/QubesOS__qubes-app-linux-split-ssh__agent-filter/patch/0001-0003. No review by another model family was on record for it. GPT 6.3 Astra reviewed it on 17 Dec. None of the 50 recorded patches of 10-16 Dec was written by GPT, but the writer of this one is unknown, so the review is not called cross-family (council record COUNCIL/DISCLOSURE-REVIEW-20261217-splitssh1962/round-1: RESULT blocking, 4 blocking points).

Blocking points, as the critic headed them:

- Patch 1 breaks authentication with destination-constrained keys until patch 2 restores it.
- The series adds no integration tests.
- The parallel-login results leave a possible regression unresolved.
- Patch 3 fails the mandatory commit-message check.

Disclosure today: The comment ends with a bare "Written with AI assistance." The proof page names no model for any step.

What a fix lane must do: Merge patches 1 and 2 (patch 1 alone breaks destination-constrained keys), fold patch 3 in, add integration tests in their own commit (TC_00_Direct), and find out why 8 parallel logins lost more connections with the filter (36 of 60) than with stock (52 of 60), before anyone offers the filter again.

Why nothing is queued now: the patch is a non-security prototype outside a PR, and the user stopped non-security submissions on 14 Dec ("write a tracker note"). No record names the writer, so a disclosure that passes the 17 Dec check (writer family and reviewer family) can't be written truthfully. The post makes no claim about a review.
