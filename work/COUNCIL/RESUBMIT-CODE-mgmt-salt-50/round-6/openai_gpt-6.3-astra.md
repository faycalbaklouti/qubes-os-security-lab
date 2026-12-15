BLOCKING: none

NON-BLOCKING:
- The smallest fix is to create the management DispVM unconditionally and let qubesd reject an occupied name before granting access or copying the pillar. | Keep both hunks. The cleanup prevents failed setup from blocking subsequent runs.
- `ManageVM.salt_call()` owns the disposable in `qubessalt/__init__.py:145-162,236-252`. Naming and creation occur once at 145-153, setup at 155-159, policy grant and revocation at 160 and 239, start at 162, and teardown at 241-250. | No duplicated lifecycle logic. The running-state check at 161 concerns the target.
- Searched both module versions and the backup implementation for `add_new_vm`, `auto_cleanup`, `start`, `kill`, domain deletion and policy handling. | Keep `qrexec_policy()` at 363 and `EXIT_SIGNALS` at 50. `sibling-backup-dispvm.py:170-175,367-376` uses the same creation and cleanup pattern. The repository has no automated test fixture.
- `qubessalt/__init__.py:242-248` handles two distinct outcomes. Removing the deletion leaves halted disposables after setup or memory failures. Removing the nested handler lets `QubesVMNotHaltedError` replace `SystemExit`, as reproduced in `LIVE-FINDING.md`. | Delete neither branch. The live checks measure cleanup, subsequent runs and exit status. None merely exercises a guard. No test files changed.
- An occupied name now fails the target instead of reusing the existing qube. An interrupted run can therefore require manual cleanup. The 31-character limit, target selection, concurrency defaults, CLI options and existing tests remain unchanged. | Keep the existing naming scheme. `TESTS.md` records the same concurrent name collision on main and the proposed tree. The separate worker-pool hang also occurred on main.

CHOICE: n/a

VERDICT: ship
