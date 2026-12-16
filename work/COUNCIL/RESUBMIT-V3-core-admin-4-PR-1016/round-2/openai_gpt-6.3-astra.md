BLOCKING: none

NON-BLOCKING:
- Smallest fix | Bound each wait for the clockvm client, kill and reap it on timeout, and abort before setting the clock. The diff does only that.
- State ownership | Each `main()` owns its child. `qubes-rpc/qubes.GetDate:28,52-59` and `qvm-tools/qvm-sync-clock:29,47-56` repeat the deadline and timeout handling for separate processes. Keep both. The former reaps explicitly; the latter uses the existing context manager.
- Existing helpers | I searched for `CLOCKVM_TIMEOUT`, `TimeoutExpired`, `wait(timeout=`, `run_service`, `SourceFileLoader` and `load_script`. Neither script has a shared timeout helper. `qubes/tests/extra.py:49-65` wraps asyncio processes for tests. `qubes/tests/rpc_import.py` supplies the RPC testing precedent, not a reusable Python script loader.
- Tests | Keep `qubes/tests/rpc_getdate.py:69-95` and its registration and packaging. Neither test exercises only a guard. Both check the exit status and actual child termination. The second also checks that a partial response followed by a stall cannot set the clock. Existing `qubes/tests/integ/vm_qrexec_gui.py:592-645` covers successful synchronization.
- Behaviour beyond the bug | The new 20-second deadline also rejects slow clients that would eventually finish. Waiting before reading preserves the 36-byte limit and both accepted date formats. No other defaults, comparison operators, clockvm selection rules or existing tests change.

CHOICE: n/a
VERDICT: ship
