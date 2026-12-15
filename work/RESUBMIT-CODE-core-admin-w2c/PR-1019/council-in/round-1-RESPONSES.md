# Responses, round 1 (plan), QubesOS/qubes-core-admin#1019

Author: anthropic/claude-fable-5-2. Critics with a valid answer: ai-gateway/gemini/gemini-4-neon (N),
anthropic/claude-opus-5-5 (O), ai-gateway/gemini/gemini-4-carbon (C). openai/gpt-6.3-astra returned
a progress note without a verdict; it is recorded as not done.

Choice after the round: option A, amended. The two `wants_payload=None` lines stay. The firewall
test is renamed and asserts the return value. The commit message is rewritten. New tree 60086999
(old 03e4a2f3), parent d6f47cb4 kept.

## Blocking

N1. Test name and unused `value`: accepted. The test is now `test_587_firewall_set_empty`, placed
after `test_586_firewall_set_invalid_comment`, and asserts `self.assertIsNone(value)` as
`test_321_feature_set_empty` and `test_590_firewall_reload` do. O and C would also have kept
`test_580a` for the sake of the proof; the guide's numbering rule ("the next free number beside
related tests", 587 to 589 are free) decides, and the proof argument is answered under N3.

N2. Commit message without a plan: accepted. New message in `PR-1019/commit.msg`: what fails first,
why an empty payload is valid, the precedent, `Fixes: 0843cf91 "Use correct internal exception"` as
in Marek's 9fa3b63e, then `Fixes QubesOS/qubes-issues#11400` (no colon, last line).

N3. Verification and gates: accepted, with one limit.
- Unit arms on the new tree: 299 passed with the change (`logs/1019-new-unit.log`); with
  `qubes/api/admin.py` from the base, `test_587_firewall_set_empty` and `test_notes_set` fail with
  `ProtocolError: expected payload` (`logs/1019-reverted-unit.log`); the base without the new tests
  has 298 passed.
- CI commands (black, pylint, mypy) run on the branch before the patch round ends; results go into
  the queue item.
- Must-keep-working, from the 12 Dec live run: deleting a rule that is not the last one works; a
  bad rule is still rejected.
- The live run is not repeated. `git diff pr/1019 HEAD -- qubes/api` is empty, and the sha256 of
  `qubes/api/admin.py` in the new tree is 6de92912...bc95, the hash the 12 Dec run printed for the
  file it installed. The only file that differs from the tested tree is `qubes/tests/api_admin.py`,
  which qubesd doesn't load. A rerun would mean a main (4.4.1) package on a shared 4.3.2 lab again.
- Author identity, no trailer, judge signature and tree equality: in the queue item.

O1. The body rewrite isn't scheduled: accepted. FACTS.md goes to the Opus step; push.md says the
judge pushes the commit and replaces the body in the same step, and that there is no push without
the new body.

## Non-blocking

N4. Rebase onto main: rejected. The branch applies cleanly on 54618967 and the tests pass on a trial
merge; Marek merges with merge commits, so a rebase gives the reviewer nothing. Parent d6f47cb4 stays
(also O8, C5).

N5, C4. Count of `wants_payload=True`: accepted. 12 others in `qubes/api/admin.py`, plus
`qubes.NotifyUpdates` (`misc.py`) and `internal.vm.volume.ImportEnd` (`internal.py`). None takes an
empty payload. DECISION.md corrected; `doc/qubes-api.rst:60` ("Payload can be provided") added as
evidence.

N6. Commit and tree hashes mixed up; numstat: accepted. Head commit 4ab58507, its tree 03e4a2f3;
non-test numstat is 2 insertions and 2 deletions.

N7, O1, C5. PR text ownership: accepted, see O1.

O2. Message decisions after 9fa3b63e: accepted, except the prefix. The subject is
`Allow empty payload in firewall.Set and notes.Set` (49 characters). C counted 17 of 19 recent human
commits on `admin.py` without a prefix, and the guide warns against a prefix on every subject. Both
forms exist in the file's history.

O3, C1, C2. Constructions not to repeat: accepted. No bullet list, no "both of them", no
"handlers already handle", the cause moved to the `Fixes:` line.

O4. The #881 quote: accepted. FACTS.md gives the link O found
(`pull/881#discussion_r3913791073`) and marks the wording as to be copied from that page by the
prose step; this lane could not fetch it (anonymous API quota).

O5, C3. Reason for `test_580a`: superseded by N1.

O6. Cost of the force-push: accepted. push.md: one push, message and body together.

O7. "CI is green": accepted. FACTS.md says: GitLab pipeline success, codecov/patch success,
codecov/project failed at -0.05% on the old base, maintainer-tag pending.

O8. The 14 Dec stop: accepted. The queue item says the push follows the user's "apply those new
rules to all existing submissions"; kind `pr-revision`; `not_before` empty (last comment by another
person: 12 Dec 17:04 UTC, a CI command).

O9. Checks before the push: accepted. Shape round on tree 60086999 by a family other than the
writer's. The judge signs. `git diff 4ab58507 <new>` is not empty any more: it shows only the test
rename and the added assert.
