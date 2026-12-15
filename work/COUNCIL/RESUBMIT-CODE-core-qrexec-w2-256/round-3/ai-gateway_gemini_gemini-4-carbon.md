1. Replacing the non-normal-exit skip in `reap_children()` with signal detection that logs the signal and maps the wait status to 128 plus the signal number lets the existing nonzero-status branch refuse the pending call and free its `policy_pending` slot; the diff does only that plus one regression test and optional `stderr` capture on the two daemon startup helpers.

2. `reap_children()` in `daemon/qrexec-daemon.c:813-850` owns post-exit cleanup of `policy_pending` entries (sending `MSG_SERVICE_REFUSED` when still pending, logging late nonzero exits, clearing `pid`, and lowering `policy_pending_max`). In the diff:
- Wait-status decoding and signal logging appear in one place: `daemon/qrexec-daemon.c:822-828`.
- Optional `stderr` forwarding in the test harness appears in `TestDaemon.start_daemon()` at `qrexec/tests/socket/daemon.py:88,112` and its wrapper `TestDaemon.start_daemon_with_agent()` at `qrexec/tests/socket/daemon.py:147,149`.
- Signal-killed policy handler verification appears in one test: `TestDaemon.test_policy_handler_killed()` at `qrexec/tests/socket/daemon.py:645-675`.

3. Searched `waitpid|WIFEXITED|WIFSIGNALED|WTERMSIG|WEXITSTATUS|WNOHANG`, `policy_pending`, `stderr|PIPE`, `psutil`, `kill|send_signal|SIG`, `addCleanup`, and `set_blocking|settimeout` across the repository:
- `libqrexec/process_io.c:212-215`, `libqrexec/process_io.c:394-397`, and `agent/qrexec-agent.c:331-334` already map signal termination to 128 plus `WTERMSIG` without a shared helper function, `libqrexec/libqrexec-utils.h:378` provides `LOG(ERROR, ...)`, and `daemon/qrexec-daemon.c:829-847` already handles nonzero exit refusal, late-exit logging, and `policy_pending` slot release.
- `TestDaemon` in `qrexec/tests/socket/daemon.py:45-163,387` already provides `POLICY_PROGRAM`, `start_daemon_with_agent()`, `set_policy_params()`, `send_trigger_service()`, `wait_for_policy_program_call()`, and `psutil` child tracking (`:33,123`), while `TestClient.start_client()` at `qrexec/tests/socket/daemon.py:691,714` already uses the `stderr=None` fixture parameter convention.

4. None to delete. Every hunk and branch is required for either the signal path, normal exit status extraction, or capturing daemon stderr and cleaning up the orphaned stub `qrexec-policy-exec` child tree after killing its parent handler. `test_policy_handler_killed()` exercises observable daemon behaviour over the control socket (`MSG_SERVICE_REFUSED` delivery and error logging on `SIGKILL`), not an internal guard.

5. Operators and defaults are unchanged (`stderr` defaults to `None` on both `TestDaemon` helpers, and no existing test method is altered). Beyond pending calls, if a `policy_pending` child is killed by a signal after `MSG_SERVICE_CONNECT` already marked `RESPONSE_ALLOW`, `reap_children()` now logs the signal, logs the existing already-sent message with code `128 + signal` without sending a refusal, and frees the previously leaked `policy_pending` slot; any non-signaled `waitpid(..., WNOHANG)` return takes `WEXITSTATUS` as in `process_io.c` and `qrexec-agent.c` (`SA_NOCLDSTOP` is set at `daemon/qrexec-daemon.c:434` and neither `WUNTRACED` nor `WCONTINUED` is passed).

BLOCKING: none

NON-BLOCKING: none

CHOICE: n/a
VERDICT: ship
