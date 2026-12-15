BLOCKING: none

NON-BLOCKING:
- Smallest fix | Bound each script's wait for its own client, kill and reap it on timeout, and wait before reading the date in `qvm-sync-clock`. The diff does only that, plus regression tests and their registration.
- State ownership | Each `main()` owns a separate child. `qubes-rpc/qubes.GetDate:27-28,52-59` and `qvm-tools/qvm-sync-clock:28-29,47-56` repeat the deadline, wait and kill. The former reaps explicitly; the latter uses the existing context manager. Keep both handlers. Neither schedules work for the other.
- Existing helpers and fixtures | I searched `qubes-rpc/`, `qvm-tools/` and `qubes/` for `run_service`, `wait(timeout=`, `TimeoutExpired`, clock timeout constants and existing clock tests. No shared synchronous helper covers both cases. `qubes/tests/extra.py:49-65` wraps asynchronous processes. `qubes/tests/rpc_import.py:65-69` supplies the source-relative path precedent. `qubes/tests/integ/vm_qrexec_gui.py:592-645` covers successful synchronization, not stalled clients.
- Deletions | None. Neither test merely exercises a guard. `qubes/tests/rpc_getdate.py:69-78` checks termination of a silent child. Lines 80-95 check that a child which writes a date and stalls is killed without setting the clock. Both fail on the base and without `kill()`; the second also fails when the read comes first. Keep the source-tree check at lines 32-39, registration at `qubes/tests/__init__.py:1918` and RPM entry at `rpm_spec/core-dom0.spec.in:470`.
- Behaviour beyond the hang | The new 20-second deadline also rejects slow replies. Waiting before `read(36)` means an oversized reply that fills the pipe can time out instead of having its first 36 bytes accepted. The three live runs in `live-21` through `live-23` confirm that difference. No validation operators, clockvm defaults, concurrency limits or existing tests change. The burst logs do not establish that every caller succeeds.
- Verification | All five reviewed file hashes match the patch. Both production scripts match the installed-package logs. The supplied earlier suite reports the same 14 failures and 36 errors on both arms, with two additional passing tests. The final-tree unit log showed two passes in its first arm when inspected; I did not verify a completed final-tree suite.
- Commit message | Ship as written. It distinguishes the 10-second connection timeout from the 20-second client wait and explains why the read comes second. The bare issue reference is appropriate because the concurrency problem remains.

CHOICE: n/a

VERDICT: ship
