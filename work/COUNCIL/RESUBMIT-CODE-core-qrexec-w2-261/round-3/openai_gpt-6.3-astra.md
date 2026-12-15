BLOCKING:
- `daemon/qrexec-daemon.c:1501,1545` | Accepting long requests moves the outage from the caller to an unupdated target. In the live 4.3.15 run, case 4, the target's daemon disappeared, its next `qvm-run` exited 125, and the caller retained qrexec. This breaks upgrade compatibility ([#182](https://github.com/QubesOS/qubes-core-qrexec/pull/182)). | Hold both trigger reads and their tests at `qrexec/tests/socket/daemon.py:487-510`. Removing only the forwarding writes would still leave the target's daemon unable to send the request.
- `daemon/qrexec-daemon.c:677-678,681` | Both endpoints can now block writing long messages to each other. The agent already writes synchronously at `agent/qrexec-agent.c:923`. Neither event loop can drain its incoming ring while inside `write_vchan_all()` (`libqrexec/txrx-vchan.c:52-64`). This is a source finding, not a live reproduction. | Hold both writes and their tests at `qrexec/tests/socket/daemon.py:512-529`. The agent read and its test can stand alone as receiver preparation, but they do not fix the reported daemon exit. No removal-only subset fixes the whole problem safely.

NON-BLOCKING:
- Smallest change | Reading the two variable-length trigger bodies incrementally fixes the caller's receive failure; the other three substitutions address delivery to the target and introduce the compatibility and concurrency problems above.
- State ownership | `handle_message_from_agent()` owns the v3 and v4 reads at `daemon/qrexec-daemon.c:1501,1545`; `handle_cmdline_body_from_client()` owns the default and explicit user writes at `:677,681`; `handle_server_exec_request_init()` owns the receiving buffer at `agent/qrexec-agent.c:606`. No new filtering, scheduling or duplicate transfer loop.
- Existing helpers and fixtures | Searched for `read_vchan_all`, `write_vchan_all`, `MSG_TRIGGER_SERVICE3`, both protocol length limits and the socket fixtures. The existing helpers at `libqrexec/txrx-vchan.c:52,66` own transfer progress. `trigger_service()` checks v4 policy arguments; its encoder only supports v4, so the separate v3 encoding is justified. `client_exec()` and `execute_qubesrpc()` already provide the other fixtures.
- Tests | None merely exercises a guard. The trigger tests check policy arguments, the two forwarding tests check complete wire payloads, and `qrexec/tests/socket/agent.py:546-560` checks the argument length observed by the service. Keep the agent test with its read.
- Other changes | No wire format, protocol version, limit, default user, comparison semantics or existing test changes. The two availability regressions above prevent shipping tree `9ad9ab15e086ff9bf3f13692e7e51e6a2f806de2`.

CHOICE: n/a

VERDICT: shrink
