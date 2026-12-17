# PLAN: QubesOS/qubes-core-admin-linux#253, "dom0: raise default xen_gntalloc limit to 65536 pages [bug:mid]"

Written by Claude Opus 5.5 (the writer gate's model while Fable 5.2 is constrained), 16 Dec 2026, to bring the PR to the 15 Dec standards.

## Problem
dom0 keeps Linux's default `xen_gntalloc` limit of 1024 pages. Our QubesOS/qubes-issues#11373 shows a clock qube that never answers `qubes.GetDate` piling up dom0-to-qube calls until the pool is full, after which new qubes and new dom0-to-qube calls fail. The effect is availability only. The PR (6b501059 on f2120f6, 4 files, 150 insertions) sets 65536 in three places (a modprobe.d file, a udev rule, `%post`) and adds 130 lines of tests in `vmupdate/tests` that grep configuration strings. No review; only the Codecov comment.

## Facts that decide it
- Code: 66 of the 103 distinct added lines were written by Gemini 4 Carbon (attribution record). Keeping the PR means writing it again in this lane.
- Cause: the unbounded wait has its own PR, QubesOS/qubes-core-admin#1016 (open). A higher ceiling only postpones the exhaustion while requests never finish.
- Users: no user report of dom0's gntalloc limit (GitHub search for "gntalloc" in qubes-issues, 16 Dec). The one user report about concurrent qrexec calls, QubesOS/qubes-issues#11059, rules out grant exhaustion, and 38 of its 40 concurrent dom0-to-qube calls succeeded.
- Defects found on 15 Dec (council RCALW2-253): an administrator's explicit `limit=1024` is treated as unset; the `00-` file overrides an administrator file whose name sorts before it; one value is set from three places (C3.7); the tests restate configuration (C4.5); no reboot was tested.

## Options
A. Rewrite to the standard: one place (the modprobe.d file and its spec lines), tests in their own commit, a new end-to-end run with an initramfs rebuild and a reboot. It stays a symptom fix for an issue whose cause has its own PR, with no user report (C0.2, C0.4).
B. Withdraw: close the PR with one short comment and push nothing. The branch, the patch and the 12 Dec proof stay; a tracker note keeps the finding (RESUBMIT-CODE-core-admin-linux-w2/PR-253/TRACKER-NOTE.md).
C. Keep the code with a new body: excluded, since Gemini wrote most of it and the defects stay.

## Maintainers' preference (evidence)
- "Passing this option will only hide the symptom, but not solve the actual issue." (marmarek, [#201](https://github.com/QubesOS/qubes-core-admin-linux/pull/201)).
- "Please priority existing issues (things users reported as practical problems) over issues you (or your agent) find by code analysis." (marmarek, [qubes-devel](http://www.mail-archive.com/qubes-devel@googlegroups.com/msg06016.html)).

## Closing comment plan
Decision first ("I'm closing this"), one reason (a higher limit only postpones running out of grant pages while the clock requests never finish), the link to QubesOS/qubes-core-admin#1016 for the cause. No numbers, no history of the PR, no offer. `Written with AI assistance (...)` last.

## Choice
B, the earlier rework's decision, checked again on 16 Dec with the facts above.

## Council round 1 (GPT 6.3 Astra): clean, chose B
Points answered in COUNCIL/RESUBMIT-V3-core-admin-linux-2-PR-253/round-1/RESPONSES.md. The unlinked quote was dropped from the evidence above. The comment's reason now reads: raising the limit won't stop unanswered clock requests from piling up; #1016 is linked as the proposed lock and timeout, not as landed.
