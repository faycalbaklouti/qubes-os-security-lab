# Responses, council RESUBMIT-V3-core-admin-PR-1032-shape round 1 (shape, tree a9842ffc)

Written by Claude Opus 5.5, 2026-12-16. Result: blocking, one valid critique (GPT 6.3 Astra, shrink, 1 blocking point). `git diff --shortstat` against 54618967 before this round: 2 files, 18 insertions, 1 deletion.

Triage (C3.8): (a) fixed in the owner: the blocking point, see below; (b) none; (c) none; (d) none.

- BLOCKING, `qubes/tests/ext_admin.py:88-97`: the new `test_002` repeats the `AdminVM` mock, both events and both permission checks of `test_001_derived_tags_permission`; only the tag differs. **Accepted.** Evidence of the maintainers' form: fepitre's commit 1f590d4d (QubesOS/qubes-core-admin#904) protected three prefixes and tested them with one tag per prefix in the tuple of that one test. The tag `backup-restore-mgmt` goes into that tuple and `test_002` goes away. The non-test code doesn't change, so the live proof stands. As the brief asks after a "shrink", the change is planned again (PLAN.md, item RESUBMIT-V3-core-admin-PR-1032-rework) and gets its own patch and shape rounds.
- NON-BLOCKING, keep the production line, the handler, both events, the stated client limit: accepted as they stand.
