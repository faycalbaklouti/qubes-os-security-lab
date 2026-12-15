BLOCKING: none

NON-BLOCKING:
- Smallest fix | Bound each script's wait for its clockvm client, kill and reap the client on timeout, and wait before reading the date in `qvm-sync-clock`. The diff does only that and adds the corresponding tests and registration.
- State ownership | Each `main()` owns its own child. `qubes-rpc/qubes.GetDate:28,52-59` and `qvm-tools/qvm-sync-clock:29,47-56` each define the 20-second limit and handle expiry. The former reaps explicitly; the latter uses its existing context manager. Neither script schedules or filters other requests.
- Existing helpers | I searched `qubes-rpc/`, `qvm-tools/` and `qubes/tests/` for `run_service`, clock timeouts, timed waits, `TimeoutExpired` and script loaders. No shared helper covers both waits. `qubes/tests/rpc_import.py:30,65-69` supplies the fixture and relative-path precedent. `qubes/tests/integ/vm_qrexec_gui.py:592` tests successful synchronization, not a stalled client.
- Deletions | None. Both tests at `qubes/tests/rpc_getdate.py:69-95` exercise observable behavior, not just guards. Both fail without the kills; the second also fails if the read precedes the wait. Keep the source-tree check at lines 36-39, test registration at `qubes/tests/__init__.py:1918` and RPM entry at `rpm_spec/core-dom0.spec.in:470`.
- Behavior beyond the hang | Both scripts now reject clients still running after 20 seconds, including slow replies. `qvm-sync-clock` also rejects a date followed by enough output to fill the pipe. Case 7b confirms that stock set the clock from the prefix and the patch left it unchanged. `qubes.GetDate` can still forward a date before exiting 1. No existing comparison operator, date validation, concurrency limit or existing test changes.
- Verification | Both installed script hashes match the reviewed files. The repeated live runs show 29 waiting clients on both stock runs and zero with the patch after 28 seconds. The bursts do not establish that every caller receives a date. The final suite has the same 50 failing test IDs as the base and two additional passes.
- Commit message | Ship as written. It explains the hang, the timeout value and the read order. The bare issue reference correctly leaves the separate concurrency problem open.

CHOICE: n/a
VERDICT: ship
