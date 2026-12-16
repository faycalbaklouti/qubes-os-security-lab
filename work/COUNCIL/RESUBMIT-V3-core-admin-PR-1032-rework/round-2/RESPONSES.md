# Responses, council RESUBMIT-V3-core-admin-PR-1032-rework round 2 (patch)

Written by Claude Opus 5.5, 2026-12-16. Result: clean, one valid critique (GPT 6.3 Astra, "ready after the non-blocking changes", CHOICE B). `git diff --shortstat` against 54618967: 2 files, 13 insertions, 2 deletions before and after this round (only commit messages changed). The new branch is v3c/1032: c04dd0e2 (fix) and e68566e9 (tests), tree cae9b0d63e92ae0fae5527dd2afe06afd3a0707d, the tree this round judged.

Triage (C3.8): (a) two message fixes, below; (b), (c), (d): none.

- NON-BLOCKING, imperative tests subject (C5.1): accepted. Now `tests: check that only dom0 can change backup-restore-* tags` (60 characters), no body.
- NON-BLOCKING, "qvm-backup-restore in dom0 still sets and removes these tags" merges two paths and overstates what the client does (the 4.3.36 client never removes `backup-restore-storage`, proof README): accepted. The fix message now says "dom0 can still set and remove these tags through the Admin API, and qubesd adds backup-restore-in-progress itself". `style-check --kind commit-msg`: 0 failures, 0 warnings on both messages.
- NON-BLOCKING, keep the handler, the prefix, black's layout, the stated failure and the bare issue line: accepted as they stand.
- NON-BLOCKING, record the final tests commit's full suite and lint: done. The tree cae9b0d6 ran as v3b/1032 (ci/1032-tests-v3b): the same failing ids as `main` 54618967, pylint, mypy and black clean.
