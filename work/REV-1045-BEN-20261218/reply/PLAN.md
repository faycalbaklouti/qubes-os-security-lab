# PLAN: reply to ben-grande's review of QubesOS/qubes-core-admin#1045

Problem: ben says the cleanup-lock fix makes cleanup() wait for the whole start, prefers backporting the full
start/kill/cleanup set from #867 (after reverting #1005's backport for the stable upload), and says Marek may prefer
this PR as the easy fix. The choice belongs to Marek and ben.

Options for the reply:
A. Concede the trade-off with the measured wait, and ask whether we should prepare the full backport and close this PR.
B. Argue for this PR (smaller review for Marek). Rejected: the brief and AGENTS.md 7a say don't argue; ben authored the code.
C. Say nothing until they decide. Rejected: ben's review deserves an answer, and the offer removes work for them.

Maintainers' preference: A. ben asks for the backport; marmarek prefers small reviewable changes on release4.3 and
cherry-picks from main (repository guide, section 4). A gives both what they need to choose: the cost of this PR in
seconds, and that the backport is on offer. One extra fact (the #751 dependency) only if it helps weigh the review
cost. Replies maintainers approve are one or two sentences (D5.1), so keep it to three or four plus the disclosure.

Decision: A (brief: "Agree with the trade-off in one sentence ... Offer the alternative").

## Revision after the backport results (18 Dec, 12:10 UTC)

The reply first offered the backport without data on it. The offline backport of the set then hung in one case (a
disposable destroyed from outside during its start), on release4.3 with the exact upstream commits, and two test builds
located the cause. Both facts change what ben and Marek choose between, so the reply now gives the measured cost of each
option, the hang and its cause, and asks which they want; it still argues for neither. Council rounds 2 and 3 (cut and
reader, GPT 6.3 Astra) are clean; the text is round 3's cut text byte for byte.
