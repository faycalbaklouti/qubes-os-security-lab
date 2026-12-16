# QubesOS/qubes-core-admin#1023: decision

Decision: keep the code of the held rework, split into two commits (pr-revision). Written by Claude Opus 5.5
(lane RESUBMIT-V3-core-admin-6) on 16 Dec 2026.

## The PR today
Head 84dc557e on main d6f47cb4, one commit, +33, written by Gemini 4 Carbon (attribution.json). No review, no
comment by a person (Codecov bot only). No issue.

## Reused code
Held rework RESUBMIT-CODE-core-admin-w2c-1023 (commit e510096e, tree 0fb89e09): every line written again by
Claude Fable 5.2 in lane RESUBMIT-CODE-core-admin-w2c (aws2 transcripts attempt-2 and attempt-3:
"MAX_REQUESTED_FEATURES = 1024" and the commit message appear only in claude-fable-5-2 messages). The held reason
is the 15 Dec standards, not the code. Same design as the PR: one self.enforce() where the list of requested
features enters qubesd, before any value is read; it bounds both the reads and what is stored.

## What this lane changed
- Fix commit 3dae95f8 (tree a22e7b1c), then "tests: check the qubes.FeaturesRequest entry limit" 3f8c906b
  (tree 0fb89e09, the held tree). Both tests need the constant, so the tests commit comes second.
- The fix message's timing sentence now gives the range of the published runs ("16 to 22 seconds"), after
  plan round 1 (Gemini 4 Neon); tree unchanged.
- Title: "Limit the number of features in qubes.FeaturesRequest [bug:low]" (the fix commit subject).

## Size
git diff --shortstat against the base: +33 before and after (7 in misc.py, 26 in tests).

## Proof
The published page of 14 Dec (tracker af7cdf61) ran a package built from tree 0fb89e09 (installed misc.py sha256
bb512bf8). The tree is unchanged, so no new lab run.

## Kind
[bug:low]: denial of service only. It came from code analysis with no user report; it is revised because the
user asked to bring all submitted PRs to the current standard.
