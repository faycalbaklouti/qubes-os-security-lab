# Tracker note: review of a published patch (QubesOS/qubes-issues#11352 (emanruse's issue), our comment 7654293522 of 12 Dec)

Internal note, written by Claude Opus 5.5 in lane DISCLOSURE-REVIEW-20261217 on 17 Dec 2026.

What was reviewed: proofs/QubesOS__qubes-issues__11352/0001-qubes-firewall-keep-forwarding-filtered-while-the-se.patch. No review by another model family was on record for it. GPT 6.3 Astra reviewed it on 17 Dec. None of the 50 recorded patches of 10-16 Dec was written by GPT, but the writer of this one is unknown, so the review is not called cross-family (council record COUNCIL/DISCLOSURE-REVIEW-20261217-fw11352/round-1: RESULT blocking, 6 blocking points).

Blocking points, as the critic headed them:

- `qubesagent/firewall.py:693`: Flushing `qubes-forward` changes the policy for already attached qubes.
- The tests do not cover the policy decision.
- The recorded verification is insufficient for a new submission.
- Commit identity and attribution fail C5.3.
- The commit subject fails the repository checker.
- The fix and test changes share one commit.

Disclosure today: The comment ends with a bare "Written with AI assistance." The proof page reads "Models used: tests by Claude Opus 5.5 (first record) and an unrecorded model, text by Claude Fable 5.2 and Claude Opus 5.5, review by GPT 6.3 Astra, Gemini 4 Neon and Gemini 4 Carbon". Those reviews were of the texts; no record shows a review of the patch.

What a fix lane must do: Our later comments on #11352 (7687829732) say the patch only makes sense if the maintainers want the documented behaviour. The review adds: the flush also blocks new connections of qubes already attached, which the documentation doesn't promise; the commit carries a co-author trailer and an author address without the numeric prefix. Anyone who picks this up starts from these points.

Why nothing is queued now: the patch is a non-security prototype outside a PR, and the user stopped non-security submissions on 14 Dec ("write a tracker note"). No record names the writer, so a disclosure that passes the 17 Dec check (writer family and reviewer family) can't be written truthfully. The post makes no claim about a review.
