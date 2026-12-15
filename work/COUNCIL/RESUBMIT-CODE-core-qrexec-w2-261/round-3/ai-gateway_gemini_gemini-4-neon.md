1. Replace the single-call `libvchan_recv()` and `libvchan_send()` transfers of variable-length control-vchan payloads in `qrexec-daemon` and `qrexec-agent` with the existing chunked `read_vchan_all()` and `write_vchan_all()` loops. The diff does only that (five call-site swaps across two C files, 13 changed non-test lines, plus one socket regression test per converted call).

2. Three functions own the control-vchan transfers of variable-length payloads: `handle_message_from_agent()` owns reading trigger-service payloads in `qrexec-daemon`, `handle_cmdline_body_from_client()` owns forwarding exec command lines from `qrexec-daemon` to the agent, and `handle_server_exec_request_init()` owns reading those command lines in `qrexec-agent`. Every place in the diff that performs chunked control-vchan I/O delegates to `read_vchan_all()` or `write_vchan_all()` with no duplicated loop or scheduling logic:
- `daemon/qrexec-daemon.c:1501` (`handle_message_from_agent`, `MSG_TRIGGER_SERVICE3` read)
- `daemon/qrexec-daemon.c:1545` (`handle_message_from_agent`, `MSG_TRIGGER_SERVICE4` read)
- `daemon/qrexec-daemon.c:677` (`handle_cmdline_body_from_client`, `DEFAULT:` user command-line body write)
- `daemon/qrexec-daemon.c:681` (`handle_cmdline_body_from_client`, explicit-user command-line write)
- `agent/qrexec-agent.c:606` (`handle_server_exec_request_init`, exec payload read)

3. Searched the repository for all `libvchan_send`, `libvchan_recv`, `read_vchan_all`, and `write_vchan_all` callers, for `MAX_SERVICE_NAME_LEN` and `MAX_QREXEC_CMD_LEN`, for `MSG_TRIGGER_SERVICE3`, and for all helper methods in `qrexec/tests/socket/daemon.py`, `qrexec/tests/socket/agent.py`, and `qrexec/tests/socket/qrexec.py`.
- `libqrexec/txrx-vchan.c:52-77` (`write_vchan_all`, `read_vchan_all`, exported in `libqrexec/libqrexec-utils.h:255-257` and already used in `agent/qrexec-agent.c:923` and `libqrexec/remote.c:71,198`): reused by all five C hunks.
- `TestAgentExecQubesRpc` and `TestAgentBase` helpers in `qrexec/tests/socket/agent.py` (`make_executable_service` at :104, `execute_qubesrpc` at :510, `assertExpectedStdout` at :97, `check_dom0` at :51): reused by `test_large_exec_cmdline`.
- `TestDaemon` helpers in `qrexec/tests/socket/daemon.py` (`start_daemon_with_agent` at :146, `trigger_service` at :412, `get_policy_program_params` at :126, `client_exec` at :531): reused by the daemon tests (`send_trigger_service` at :392 hardcodes `MSG_TRIGGER_SERVICE4`, and there is no existing `MSG_TRIGGER_SERVICE3` helper).
- `qrexec.MAX_SERVICE_NAME_LEN` (`qrexec/tests/socket/qrexec.py:45`, 65000) exists from `dbc3ac84` (`agent.py:464`); the new tests use a 12000-byte payload rather than the protocol maximum, which still exceeds the 4096-byte control ring (`agent/qrexec-agent.c:411`) without hitting socket buffer or command-line limit coupling, and no named constant exists for the ring size.

4. None. Each of the five C hunks covers a distinct variable-length control-vchan call site (fixed-size headers, `struct exec_params`, and `default_user` were already left on `libvchan_send`), and each of the five tests (41 test code lines total, two client-exec cases sharing `_test_client_exec_larger_than_vchan_ring`) fails on `af105736` and maps one-to-one to a converted branch, matching the repository norm in [QubesOS/qubes-core-qrexec#182](https://github.com/QubesOS/qubes-core-qrexec/pull/182). None of the tests exercises a guard instead of a behaviour: all five run the real C daemon or agent over vchan-socket and verify end-to-end delivery of the 12000-byte payload (policy arguments, forwarded exec message, or service environment variable length).

5. No operators, defaults, sanitizers, wire structs, packaging files, or existing tests change. Control messages within the 4096-byte ring behave identically in all version combinations. Beyond stopping the caller's `qrexec-daemon` from exiting on >4 KiB trigger requests, two behaviours follow directly from chunking all five variable-length control-vchan paths: `qrexec-daemon` now also accepts >4 KiB `MSG_TRIGGER_SERVICE3` requests and forwards >4 KiB `MSG_EXEC_CMDLINE`/`MSG_JUST_EXEC` command lines from dom0 clients, and in a mixed-version state (updated dom0 `qrexec-daemon` talking to an un-updated target `qrexec-agent`) an allowed >4 KiB request now causes the target qube's agent to exit on `libvchan_recv()` instead of the calling qube's daemon exiting first (stated in the commit message).

BLOCKING: none

NON-BLOCKING: none

CHOICE: n/a

VERDICT: ship
