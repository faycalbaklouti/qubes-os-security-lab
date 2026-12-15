# Responses, RCCACW2B-545 round 4

Author: Claude Opus 5.5, 15 Dec 2026, session 6 of lane RESUBMIT-CODE-core-admin-client-w2b. Round 4 is incomplete: GPT 6.3 Astra answered (blocking); Gemini 4 Neon and Gemini 4 Carbon timed out after 900 s (not done). Its points are answered here and the next patch round runs on the result.

Diff against the base before the round (revision 3b00d06e vs e0746d6): 2 files changed, 58 insertions, 1 deletion. After (revision 811cf248 vs e0746d6, tree 0c8622eb): 2 files changed, 59 insertions, 1 deletion; one test line added (the hang check), one comment reworded, the commit message reworded.

## GPT 6.3 Astra

BLOCKING 1, the revision isn't tested as an installed package: fixed, for the release users run. Main's package can't be installed on Qubes OS 4.3, and no 4.4 system is available, so the installed package is a 4.3.36 backport: v4.3.36 with 31cea81 (#520, merged on main; it applies to 4.3.36 without changes) and this commit, built as RPMs in Fedora 41 from the tree's own spec. The backport's production lines in `restore.py` are the same as the main commit's (compared line by line). That package also carries the #547 and #548 commits, which touch other files. It was installed on the Qubes OS 4.3.2 dom0, the damaged and complete backups were restored with it, and the official RPMs were put back (DECISION.md, "Built as shipped").

BLOCKING 2, the new tests fork after the queue's feeder thread starts: fixed in the test helper. The worker now starts before the archives go on the queue, as `_restore_vm_data()` does, so the test's own queue thread doesn't exist when it forks. The module's own run went from 1 fork warning to 0 (work/ci/superseded-3b00d06/545b-arm2-fix vs work/ci/545b-arm2-fix), and each test run alone gives 0. In the full suite the count stays at 40 against main's 38: there, each worker start forks a process that already has threads from earlier tests, as the existing backup compatibility tests that start the same worker do. The worker forks by design (`restore.py` forces the fork start method), so those two warnings can't be avoided from the tests.

NON-BLOCKING:
- Keep the boolean, initialized once and checked after the queue drains: kept.
- Keep the three failure observations, prefer the repeated assignment to a helper: kept.
- The comment "the errors were logged where they happened" (S3, T7): replaced with "report failure only after processing the remaining archives".
- Keep the re-raise out; keep the stale import reference, the silent first chunk and the lost preceding archive as tracker items; don't claim complete detection: agreed. TRACKER-NOTES.md has them, and FACTS.md claims only the three damaged backups that were tested.
- After `join(60)`, check that the worker finished before reading its output: added (`self.assertIsNotNone(worker.exitcode, 'extraction worker hangs')`).
- Subject (S4): now "backup/restore: exit with an error if extraction fails".
- "its exit code is all the restore checks" (S6, T7): now "the restore checks only that exit code for extraction errors", since the parent also checks retrieval and cancellation.
- Keep the fix and tests together, the quoting and import style, the issue line last; proof, traces, the two baseline errors, untested modes and disclosure in the PR body; correct the three issue texts: agreed, in FACTS.md and the queue item.

CHOICE: B (GPT chose B as well).
