# JQ-810-NOTE: held, nothing posted

Decision: no comment on QubesOS/qubes-core-admin#810. marmarek had already reported the same regression there at 2026-12-14T11:38:50Z (https://github.com/QubesOS/qubes-core-admin/pull/810#issuecomment-7697510219) and pushed the fix to main as 54618967, "Fix _check_reboot_counter name" (https://github.com/QubesOS/qubes-core-admin/commit/54618967645f712a6cab3f412b29584d8a2a75d1). Current main calls `_check_and_increment_reboot_counter()` at qubes/vm/qubesvm.py:1952, so the reboot path no longer reaches the undefined method.

Queue item UPSTREAM-DELTA-REVIEW-20261214-ver-core-admin-810-comment: claimed 2026-12-14T12:30Z (JUDGE-QUEUE/claimed/UPSTREAM-DELTA-REVIEW-20261214-ver-core-admin-810-comment/). The held record is JUDGE-QUEUE/held/UPSTREAM-DELTA-REVIEW-20261214-ver-core-admin-810-comment.md, which replaces the orchestrator's 12:26Z note.

Final text: none. Council rounds: none (nothing sent out; no record under /srv/lanes/council/JQ-810-NOTE). Public actions: none, so nothing was added to ACTIONS.md. Proof folder: not published.

Checks behind the decision (GitHub API with our token, 2026-12-14T12:31Z):
- #810: all 102 issue comments (not truncated), 14 reviews and 21 review-thread comments. Ours: 0. marmarek's 7697510219 is found, which shows the list is the real thread.
- main head 54618967645f712a6cab3f412b29584d8a2a75d1 (committer date 2026-12-14T11:38:53Z): qubes/vm/qubesvm.py:1952 is `self._check_and_increment_reboot_counter()`. At 4db39d6c (#810's merge) line 1951 was `self._check_reboot_counter()`.
- Open PRs: ben-grande #859, #783, #921, #901, #855; marmarek #736, #878, #696, #659, #805, #382. None of these carries the fix.

Scope per the user's 14 Dec update: only this regression would have been reported. The verifier's other remarks on #810's code (qmemman, the default_allowed_reboots event name, integ/misc.py) are left out, with no follow-up.

Model: anthropic/claude-opus-5-5 (this judge). No subagents.
