BLOCKING: none

NON-BLOCKING:
- Smallest fix | Retry a failed data vchan initialization once at the default size when the requested buffers are larger, and warn the caller. The diff does only that, documents it and tests it.
- State ownership | `handle_data_client()` owns the buffer size and connection in `agent/qrexec-agent-data.c:364-381`. It resolves the default at 364-365, initializes at 367-368, checks eligibility at 372 and retries at 375-377. No other function makes the retry decision.
- Reuse | Searched for `libvchan_server_init`, `VCHAN_BUFFER_SIZE`, `handle_data_client`, `RLIMIT_FSIZE`, `SIGXFSZ` and the client fixtures. The patch reuses the constant at `agent/qrexec-agent-data.c:50` and `TestClientVm` in `qrexec/tests/socket/agent.py:1501-1598`. No existing retry helper was found.
- Deletions | None. The two file limits at `qrexec/tests/socket/agent.py:1611-1613,1626-1628` induce different outcomes. The failure helper at 1624-1643 cannot use `run_service()`, which requires a successful target connection at 1585. All three tests check observable behavior: successful data transfer and exit status, failed fallback with a warning, and default allocation failure without a retry warning. None merely exercises a guard.
- Scope | Any initialization failure with larger buffers triggers the retry, regardless of cause. The strict `>` leaves default and smaller requests unchanged. The help at `agent/qrexec-client-vm.c:122` and manpage at `agent/qrexec-client-vm.rst:34-35` now describe that size restriction. No existing test assertions, defaults or protocol behavior change.

CHOICE: n/a

VERDICT: ship
