BLOCKING: none

NON-BLOCKING:
- 1. Smallest fix | Bound each script's wait for its clockvm client, kill and reap it on timeout, and wait before reading in `qvm-sync-clock`; the diff does only that, with the tests and their registration.
- 2. Ownership | Each `main()` owns its own child. `qubes-rpc/qubes.GetDate:27-28,52-59` and `qvm-tools/qvm-sync-clock:28-29,47-56` both define the 20-second limit and handle expiry. The former reaps explicitly; the latter uses the existing context manager. These are separate processes with no shared timer or client. `qubes/tests/rpc_getdate.py:45-60` shares the shorter test timeout and child cleanup.
- 3. Existing helpers | I searched `qubes-rpc/`, `qvm-tools/` and `qubes/` for service calls, timeout constants, `TimeoutExpired`, script loaders and clock tests. `Popen.wait(timeout=)` and `kill()` cover the production work. `ProcessWrapper.communicate()` in `qubes/tests/extra.py:49-65` does not preserve the bounded read. The tests reuse `QubesTestCase`, `skipUnlessGit` and the relative-path convention from `qubes/tests/rpc_import.py:65-69`. `test_210_time_sync` in `qubes/tests/integ/vm_qrexec_gui.py:592-645` covers successful synchronization, not stalled calls.
- 4. Deletions | None. Neither test merely exercises a guard. Both fail against the original scripts and when the kills are removed. Moving the read before the wait also breaks the second test. Keep the discovery and RPM entries at `qubes/tests/__init__.py:1918` and `rpm_spec/core-dom0.spec.in:470`.
- 5. Scope | Both scripts now exit 1 on timeout. `qubes.GetDate` can still forward a date before timing out. `qvm-sync-clock` rejects a date followed by enough output to fill the pipe; case 7b confirms stock accepted it. No existing comparison operator, date validation, concurrency limit or test changes. The installed tests can still raise `FileNotFoundError` when launched from an unrelated Git checkout. The full suite had the same 14 failures and 36 errors on both trees.
- Commit message | Ship as written. It explains the retained client, the 20-second limit and the read order. The bare issue reference correctly avoids claiming that the simultaneous-request limit is fixed. The supplied diff matches commit `cf25512c` and tree `a77cfdf7aaec2e38c7356144eb1b53d7a0b0d8fd`.

CHOICE: n/a

VERDICT: ship
