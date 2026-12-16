# PLAN: QubesOS/qubes-core-admin#1017 (revision to the 15 Dec standards)

Author of this plan: Claude Opus 5.5 (lane RESUBMIT-V3-core-admin-6). Code author: Claude Fable 5.2 (lane RESUBMIT-CODE-core-admin-w2b, 14 Dec, transcript on aws2).

## Problem
admin.vm.feature.CheckWithTemplate and CheckWithTemplateAndAdminVM accept "+deferred" after the feature name and ignore any other text there, so "+secret+x" returns feature "secret" while a policy rule that denies "+secret" doesn't match. The PR on GitHub (head fc22566c, +35 -2, one commit, written by Gemini 4 Carbon and Opus 5.5) has a wrong exception name in its message, an extra feature-name check and a 31-line test; a held rework (tree f2dd29ee, +25 -2) fixed that but kept fix and test in one commit.

## Code options
A. Keep the held rework's tree f2dd29ee unchanged and split it into two commits: the fix in _get_template_feature_options() (self.enforce(untrusted_options == "deferred", reason=...)), then "tests: check the CheckWithTemplate option suffix" with test_313. Same base (main 54618967), merges cleanly into main fb2b66d8, no main commit touches the two files.
B. Push the held rework as one commit. Breaks the user's 15 Dec rule (tests in their own commits).
C. Write a new fix (for example validate in qrexec policy or in each handler). More code, two places doing one job; the parser is the only place both methods split the argument.
Preferred: A. Evidence: the guide's owner rule ("one place per piece of state"), self.enforce() with a reason is how vm_shutdown checks its options in the same file; 80 of 500 recent commits in this repository are tests: commits; marmarek asks to "write such test first, to see the failure and only then fix it" (#859). The tree, and with it the 14 Dec live proof (installed admin.py sha256 4042e0e4 equals the fix commit's file), stays valid.
Commit order: fix first, tests second (the test fails on the base, so it can't come first).

## Text options
1. Visible: what breaks (a policy that denies one feature by argument can be bypassed with an extra suffix), the cause in one sentence, the change. Testing fold: live three-run result on a main build with the decisive lines (+test-secret+x returns the secret without the commit, ProtocolError with it). Trace folds: one per run, few lines.
2. Same plus a security-grounds paragraph and [sec:low]. Rejected below.
Preferred: 1, near the repository's contributor median (about 60 words visible).

## Kind
Keep [bug:low]. Grounds checked: a qube allowed to call these methods can read a feature value that a dom0 policy rule denies it. But the option parser exists only on main (c62902d2, Aug 2026), in no released Qubes OS (release4.3 lacks it), and no shipped policy denies these methods by argument. The workspace claim bar requires an affected real-world configuration; there is none. The kind sweep of 14 Dec kept bug. Critic: please challenge this.

## Out of scope (tracker only)
Our issue QubesOS/qubes-issues#11374 says 4.3 is affected; it isn't (orchestrator follow-up, issue-edit). After the fix "+NAME+deferred" still reads the feature: that is the option's design.

## Choice after round 1
Code A, text 2 with security grounds, [sec:low] (round 1 RESPONSES.md).
