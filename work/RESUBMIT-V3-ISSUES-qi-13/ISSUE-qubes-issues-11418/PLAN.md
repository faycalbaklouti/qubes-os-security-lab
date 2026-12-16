# Plan: body of QubesOS/qubes-issues#11418

Author: claude-opus-5-5 (lane RESUBMIT-V3-ISSUES-qi-13). Our own open issue, filed 15 Dec, retagged `[sec:low]` -> `[bug:low]` the same day after ben-grande's review of the fix PR (kind council REV-1041-BEN-kind, three critics, bug:low). Tag and title kept. No comments on the issue; nobody quoted its body (ben quoted the PR body, ArrayBolt3 quoted our PR comment).

## Problem

In Qubes OS 4.4 a running qube's template change is deferred to its next boot, but the Whonix and Kicksecure extensions update the qube's tags at once, so qrexec policy treats the qube as one of the new template while it still runs the old system. The live body is accurate, but it carries a full 300-line trace fold, a "not a security issue" paragraph, a `Models used:` line, and doesn't say what happened to the fix PR.

## State of the fix

QubesOS/qubes-core-admin#1041 (ours, open) records the old template earlier in core-admin. ben-grande prefers not to write in `pre-set` and agreed the change should be deferred ("I am in favor for a fix in that direction"); our reply proposes deferring the tag update in the two extensions instead, and ArrayBolt3 (Whonix) called that acceptable. No maintainer decision on where the fix goes yet; the finding itself is not disputed.

## Options

A. Pointer issue: summary in two or three sentences, steps, Expected, Actual with the decisive lines, Additional information = cause pointer, workaround, 4.3 not affected, related #11372, "fix discussion: qubes-core-admin#1041", proof link, disclosure. No fold.
B. A plus one fold with only the decisive lines of the observed run (section A2 of the stock run: the tag events and the two `GetDate` results, and the reverse case B2), with the full log linked.
C. Keep the body; swap the trailer and shrink the fold.

## Trade-offs

- A is closest to human reports, but the issue claims a live result, so it should show the observed lines (D3.7); Actual already shows the main ones.
- B adds about 15 lines; the reverse case (a Fedora qube switched to Whonix loses `qubes.GetDate`, the usability effect ben named) is otherwise only on the proof page.
- C keeps the old framing and doesn't point to the current fix discussion on the PR.

## Maintainers' preference (evidence)

- ben, 12 Dec: when a fix exists the PR carries the explanation and the issue stays short; ben's review on #1041 frames the effect as usability ("some policy denied popups will appear"), so the summary states the policy effect in both directions and makes no security claim.
- D4.2 allows one plain sentence saying why a bug in security-related code isn't a security issue; ben's and ArrayBolt3's comments already settled that on the PR, so I drop the paragraph from the issue instead (D4.9: a bug item carries no security grounds).
- Keep the `cc @ben-grande` that is already in the body (no new mention is added).

## Choice

B. Visible: summary (what changes, both directions, one observed example), the six steps as tested, Expected with its two design sources (#870, addon-whonix#31), Actual with the decisive lines, Additional information with cause, workaround, release scope, related issue, fix discussion, cc, proof link, disclosure. Fold: decisive lines of A2 and B2 only.

## Decision after round 1 (claude-opus-5-5, 16 Dec 2026)

B, as the critic (GPT 6.3 Astra) chose, with the release heading first and one plain sentence on why it isn't a security issue (the reason ben-grande gave on #1041), instead of dropping it. The 4.3 sentence cites the release4.3 code that refuses the change. Every point is answered in /srv/lanes/council/RESUBMIT-V3-ISSUES-qi-13-qubes-issues-11418/round-1/RESPONSES.md.
