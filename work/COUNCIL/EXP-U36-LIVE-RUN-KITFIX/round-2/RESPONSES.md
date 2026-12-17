# Responses to round 2 (GPT 6.3 Astra), helper fix v2

RESULT was clean (0 blocking points).

## NON-BLOCKING

1. Keep the exclusion in `busy()`. Agreed; v2 changes only that `grep`.
2. Keep the PID anchor, path and argument boundary, and nothing else. Agreed; v2 leaves the command selection, the device check, the timeout and the locking as they were.
3. No live watcher-only `quiet_wait()` result. Not done: the shared host was never idle while this lane ran (other lanes' `qvm-start`, `qvm-template install` and `qvm-template-postprocess` commands are listed in `kit-fix/install.txt` and `kit-fix/v2-host-check.txt`), and waiting for an idle host is outside this lane's run. The filter replay in `kit-fix/v2-filter-test.txt` and the critic's own replay (0 on v2 with only the watcher, 1 with management commands or a suspended device) cover the filter. Recorded as not tested live.
4. Reviewer context wording ("always listed it"). This was context for the reviewer only and isn't kept anywhere; the run notes say "while the watcher runs".
5. The round-1 commit-message objection is withdrawn by the critic. Nothing to change.
