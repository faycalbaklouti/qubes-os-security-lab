BLOCKING:
- `qrexec/tests/socket/daemon.py:527-557` | `_test_trigger_larger_than_vchan_ring()` duplicates the [existing v4 request packing and policy argument check](https://github.com/QubesOS/qubes-core-qrexec/blob/af105736920a03d5ad1baa4c0406c67578404d20/qrexec/tests/socket/daemon.py#L392-L429). Only v3 needs its own wire layout. | Remove the generic helper. Keep the v3 test with its explicit handshake and packing, and use `trigger_service()` for v4.

NON-BLOCKING:
- The smallest complete fix is to transfer variable-length request and command bodies in parts, including the command that carries the service argument to the target qube. | Keep all five production changes.
- `read_vchan_all()` and `write_vchan_all()` own transfer progress in `libqrexec/txrx-vchan.c:52-78`. `handle_message_from_agent()` reads v3 and v4 bodies at `daemon/qrexec-daemon.c:1501,1545`; `handle_cmdline_body_from_client()` writes the substituted and ordinary command bodies at `:677,681`; `handle_server_exec_request_init()` reads them at `agent/qrexec-agent.c:606`. | No duplicate transfer loop, filtering or scheduling to remove.
- Searched the vchan helpers, protocol limits, trigger and execution fixtures. The patch reuses `client_exec()` at `qrexec/tests/socket/daemon.py:487` and `TestAgentStreams.execute()` at `qrexec/tests/socket/agent.py:1292`. | Keep all five behavioural cases. They check policy arguments, forwarded command bytes or executed output. None merely exercises a guard.
- The success checks change from exact byte counts to the existing helpers’ Boolean results. No protocol limits, defaults, validation rules or existing tests change. Simultaneous long writes can still stall, and the mixed-version result remains unverified in the supplied evidence. | Keep those limitations explicit. Neither warrants deleting a production hunk.

CHOICE: n/a
VERDICT: shrink
