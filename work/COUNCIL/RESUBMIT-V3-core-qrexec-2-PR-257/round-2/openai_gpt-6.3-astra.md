BLOCKING:
- `agent/qrexec-client-vm.c:122`, `agent/qrexec-client-vm.rst:34-36` | Both promise fallback for any allocation failure. The parser accepts sizes below 64 KiB (`agent/qrexec-client-vm.c:165-183`), but `agent/qrexec-agent-data.c:372` retries only larger requests. | Narrow both descriptions to “If larger buffers cannot be allocated, the client retries with the default size.” Drop the Xen parenthesis.

NON-BLOCKING:
- Smallest fix and owner | `handle_data_client()` should retry a failed larger allocation once with `VCHAN_BUFFER_SIZE`. The production diff does only that. `agent/qrexec-agent-data.c:364-368` selects and tries the initial size; `:372-377` decides and performs the retry; `:379-382` retains the original failure path.
- Existing helpers and duplication | Searched the reviewed tree for `handle_data_client`, `libvchan_server_init`, `VCHAN_BUFFER_SIZE`, `RLIMIT_FSIZE`, `SIGXFSZ` and `preexec_fn`. No existing retry or file-limit helper. Keep the constant at `agent/qrexec-agent-data.c:50` and the existing `TestClientVm` fixtures. The limit setup repeats at `qrexec/tests/socket/agent.py:1611-1613,1626-1628` with different limits. The exchange at `:1630-1638` repeats part of `run_service()` at `:1557-1583`, which otherwise requires a successful connection at `:1585`.
- Tests | Delete none. `qrexec/tests/socket/agent.py:1606-1622` checks data transfer, remote exit status and the warning. `:1645-1651` distinguishes failure after fallback from failure without a retry warning. Neither merely exercises a guard. The warning assertions cover observable output, consistent with [qrexec #210](https://github.com/QubesOS/qubes-core-qrexec/pull/210).
- Scope | The new `>` condition leaves default and smaller requests alone. Any initialization failure for larger requests triggers the retry, regardless of cause. The requested minimum becomes best effort. The default, protocol, connection timeout and existing test expectations remain unchanged. The fixture arguments at `qrexec/tests/socket/agent.py:1501,1524,1555,1567` default to `None`. Static review of tree `d8f406bc1f561cfed1e21a715fc11bc131f6802a`; tests not rerun.

CHOICE: n/a
VERDICT: shrink
