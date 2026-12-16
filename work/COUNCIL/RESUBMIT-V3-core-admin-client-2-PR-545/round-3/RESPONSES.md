# Responses, round 3 (patch), PR 545 (RESULT: clean)

NON-BLOCKING
- test_032 asserts the flag, not the exit status. Rejected with reason: test_030 and test_031 assert the worker's exit code end to end; the state "forced cleanup after tar already exited 0" can only be reached deterministically by calling cleanup_tar2() directly, and run() turns the same flag into exit 1. The mutation run (only "terminate or" removed) fails test_032 alone.
- Unbounded join. Accepted: join(60); if the worker is still alive it is terminated, reaped and the test fails. 4 test lines more.
- "Remember such a failure ... processed." Accepted: "Have the worker remember failures in cleanup_tar2(), where they are logged, and exit 1 after it processes the remaining archives."
- "Besides the exit code of tar ..." Accepted: "Count a forced cleanup and a non-zero import exit status even when tar exits 0".
- Test commit body. Accepted: "check that it reports a failed import even when "cat" succeeds".
- Prefix and old-tests WARN. Agreed (31cea81 precedent; the removed test line extends an import).
- Unit vs live results kept apart in the PR text; paranoid mode named as untested. Accepted (FACTS.md).
Shortstat before this round: 2 files, 78+/2-; after: 2 files, 82+/2- (test file only, +4 for the bounded join, a reviewer request). Fix commit tree unchanged (8f45f6b5); new test commit tree f0772903, re-run through CI and the unit arms, then the shape round.
