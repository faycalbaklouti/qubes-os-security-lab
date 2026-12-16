BLOCKING:
- `qrexec/tests/socket/daemon.py:186-189` | The test repeats the path construction, file opening and script installation already owned by `start_daemon()` at lines 88-92. The fixture reads `self.POLICY_PROGRAM` on each invocation. | Set the test instance’s `POLICY_PROGRAM` to the existing `exec sleep 60` script before starting the daemon. Delete the second file write. Keep the handler kill, orphan cleanup and refusal assertion.

NON-BLOCKING:
- Smallest fix | Treat a signalled handler as a failed exit and log the received identifier when lookup fails. The production diff does only that.
- State ownership | `daemon/qrexec-daemon.c:1290-1312` allocates and records the pending call. `reap_children()` at lines 819-844 decodes its status, refuses unanswered calls and releases the slot. `handle_cmdline_body_from_client()` at lines 591-615 owns the received identifier and lookup. Neither change duplicates a decision.
- Existing helpers | Searched for `WIFSIGNALED`, `WTERMSIG`, `WEXITSTATUS`, policy fixtures, child enumeration and stderr capture. `libqrexec/process_io.c:212-215,394-397` and `agent/qrexec-agent.c:331-334` use the same conversion inline. No shared conversion helper exists. Keep `send_service_refused()` at `daemon/qrexec-daemon.c:795`, `send_trigger_service()` at `qrexec/tests/socket/daemon.py:422` and `util.wait_until()` at `qrexec/tests/socket/util.py:23`.
- Test coverage | Neither test merely exercises a guard. Lines 204-209 check the refusal and identifier. Lines 617-628 retain both existing rejection assertions and check the logged identifier. The former does not independently prove slot reuse. Keep both tests.
- Scope | No changed matching operators, protocol, limits or production defaults. The optional stderr arguments at `qrexec/tests/socket/daemon.py:88,112,147-149` preserve existing callers and follow `TestClient.start_client()` at line 694. Keep them.

CHOICE: n/a
VERDICT: shrink
