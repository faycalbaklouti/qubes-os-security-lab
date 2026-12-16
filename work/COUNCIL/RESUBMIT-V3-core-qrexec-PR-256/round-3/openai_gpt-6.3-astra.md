BLOCKING: none

NON-BLOCKING:
- Smallest fix | Treat a signal-killed handler as a failed policy check and log the received ident when no pending call matches. The production diff does only that.
- State ownership | `daemon/qrexec-daemon.c:822-825` converts the child status once in `reap_children()`. The existing refusal and slot cleanup remain at lines 826-844. `handle_cmdline_body_from_client()` matches the ident at lines 603-609 and logs `buf` at line 612. Neither hunk duplicates a decision or schedules additional work.
- Existing helpers and fixtures | I searched the C sources for `WIFSIGNALED`, `WTERMSIG`, `WEXITSTATUS`, `policy_pending` and `send_service_refused`. `libqrexec/process_io.c:212-215,394-397` uses the same conversion without a shared helper. The socket tests reuse `send_trigger_service()`, `util.wait_until()` and the existing daemon fixture. `qrexec/tests/socket/daemon.py:184` supplies the policy program before the fixture writes it once at line 91.
- Deletions | None. `qrexec/tests/socket/daemon.py:182-206` checks the refusal and its ident after killing the handler. Lines 597-625 check the actual diagnostic while retaining both existing socket assertions. Neither test merely exercises a guard. The refusal test does not independently prove slot reuse.
- Scope | The optional stderr arguments at `qrexec/tests/socket/daemon.py:88,112,147,149` preserve the default and follow `TestClient.start_client()` at lines 691-714. No protocol, matching operator, production default or unrelated test changes. I verified tree `561e65a3fab7a62049d6cac4690373265d8ca408` against the supplied head. `git diff --check` passed. I did not run the tests in this review.

CHOICE: n/a

VERDICT: ship
