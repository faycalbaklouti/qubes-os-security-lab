BLOCKING:
- `daemon/qrexec-daemon.c:823` | Remove `qrexec-policy-exec` from the new diagnostic. The daemon records the handler PID at lines 1300–1315. The handler forks `qrexec-policy-exec` separately at lines 1115–1139, and the socket path can bypass that program entirely. The test kills the handler while the policy program survives (`qrexec/tests/socket/daemon.py:655–663`). | Keep the connection identifier and signal number. The existing assertion at lines 672–675 still checks both.

NON-BLOCKING:
- Smallest fix | Treat a handler killed by a signal as a failed policy check so the existing path refuses the pending call and releases its slot. The diff does only that apart from the misleading process name.
- State ownership | `reap_children()` owns completion. `daemon/qrexec-daemon.c:822–828` decodes the status once, lines 829–840 decide whether to reply, and lines 843–847 release the slot. No other changed function repeats those decisions.
- Existing code | I searched for `WIFSIGNALED`, `WTERMSIG`, `policy_pending`, `reap_children`, `MSG_SERVICE_REFUSED` and the socket fixtures. The conversion follows `libqrexec/process_io.c:212–215,394–397` and `agent/qrexec-agent.c:331–334`. Keep the existing `send_service_refused()` and `TestDaemon` fixtures.
- Tests | Keep `test_policy_handler_killed` at `qrexec/tests/socket/daemon.py:645–675`. It checks an actual refusal and diagnostic, rather than merely reaching a guard. It does not independently prove slot reuse. The three removed fixture lines at 88, 147 and 149 pass through optional stderr capture; no existing assertion is removed.
- Scope | No unrelated operator, limit, default or protocol change. Already answered calls receive no second reply. The shape checker reported zero failures and one warning about the fixture changes on tree `8e880d32235b7fc84ff8b64bc67a7d00de6b6b9b`. I did not rerun the tests.

CHOICE: n/a
VERDICT: shrink
