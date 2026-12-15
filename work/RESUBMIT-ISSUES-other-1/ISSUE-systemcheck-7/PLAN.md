# Plan: body of Kicksecure/systemcheck#7

Problem. The body says four rules, but PR #8 (open, "Fixes #7") removes five, because journalctl --priority=0..4 was missed. It also says "Opening a PR", which is stale. Its fold holds test output for three unrelated repositories and a version string the style checker fails as a public IP. It doesn't say that a default Qubes-Whonix 18 install isn't affected, because user-sysmaint-split leaves user unable to run sudo. There is no model line.

Facts: FACTS.md in this folder.

Options.
A. Pointer issue: what the five rules allow and where that applies (systems where user can run sudo), one sentence that a default Qubes-Whonix 18 install isn't affected, and "#8 removes them" with its live runs. No folds.
B. As A, plus a fold with only the systemcheck part of the container log.
C. Minimal edit: change four to five, drop the unrelated repositories from the fold, add the model line.

Trade-offs. A is shortest. The container sudo -n -l listing is weaker evidence than #8's live run, which covers the same rules. B keeps that weaker evidence for no decision. C keeps the stale PR story and the fold.

Maintainers' preference. No Kicksecure maintainer has commented on #7 or #8. Ben's steer (12 Dec) and D3.1 apply: with an open PR, the issue stays short and points to it. Choice: A.

Decision (to be confirmed by the council): A.
