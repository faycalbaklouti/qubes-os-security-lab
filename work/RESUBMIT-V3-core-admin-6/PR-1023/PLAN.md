# PLAN: QubesOS/qubes-core-admin#1023 (revision to the 15 Dec standards)

Author of this plan: Claude Opus 5.5 (lane RESUBMIT-V3-core-admin-6). Code author: Claude Fable 5.2 (lane RESUBMIT-CODE-core-admin-w2c, 14 Dec, every line written again after the original Gemini 4 Carbon commit; transcript on aws2).

## Problem
Any qube can keep qubesd busy for many seconds and grow qubes.xml with one qubes.FeaturesRequest call (default policy allows it from every qube): qubesd reads each requested feature with its own QubesDB call inside its event loop, and an extension stores every requested supported-rpc.* feature. The held rework (tree 0fb89e09, +33: 7 lines in qubes/api/misc.py, 26 in qubes/tests/api_misc.py) refuses more than 1024 features before any value is read, but has fix and tests in one commit.

## Code options
A. Keep tree 0fb89e09 and split it: the fix commit (MAX_REQUESTED_FEATURES and one self.enforce() after untrusted_qdb.list()), then a tests: commit with test_004 (over the limit, refused, nothing read) and test_005 (at the limit, accepted). Same base d6f47cb4; merges cleanly into main fb2b66d8, no main commit touches the files.
B. Three commits: test_005 first (it passes on the base), then the fix, then test_004. Allowed by the rule, but splits two tests of one limit and adds a commit nobody needs.
C. Read all values with one multiread(), or cap supported_rpc(). Each bounds only one of the two effects.
Preferred: A. Evidence: self.enforce() with a reason is what the handler already uses for its value check; the guide's owner rule; one tests: commit beside the fix is the common layout here (80 of 500 recent commits).

## Text options
1. Visible: the symptom (a qube stalls qubesd and grows qubes.xml with one request), who can do it, the cause, the change and why 1024 (templates request 70 to 83). Testing fold: the 14 Dec lab run (stock and unmodified main stall 16 to 22 s for 20,000 features; with the change refused in 0.5 s, nothing stored; 1024 accepted; the qube's own 70-feature request unchanged). Decisive lines only.
2. Visible table of timings. Too much visible text; it goes in the fold.
Preferred: 1.

## Kind
[bug:low]: denial of service only, which the Qubes security policy doesn't classify as a security issue. It came from code analysis, no user report; it is revised because the user asked to bring all submitted PRs to the current standard. Whether it stays open is the maintainers' decision.

## Choice after round 1
Code A with the timing sentence reworded (tree unchanged), text 1, [bug:low] (round 1 RESPONSES.md).
