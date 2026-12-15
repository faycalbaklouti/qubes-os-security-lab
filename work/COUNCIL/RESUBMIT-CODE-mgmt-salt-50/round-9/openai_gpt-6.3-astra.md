BLOCKING: none

NON-BLOCKING:
- The smallest fix is to create a fresh management DispVM on every call and fail if its name is taken. The diff does only that and handles the cleanup failures this change would otherwise introduce. | Keep both hunks.
- `ManageVM.salt_call()` owns the disposable's lifetime in `qubessalt/__init__.py`: naming at 145–148, creation at 150–153, configuration at 156–159, start at 162 and cleanup at 241–250. The calls at 160 and 239 grant and revoke access respectively. No operation is duplicated. | No change.
- I searched both module versions and `sibling-backup-dispvm.py` for creation, domain lookup, startup, automatic cleanup, deletion and policy handling. The patch reuses `add_new_vm()`, `qrexec_policy()` at 363 and `EXIT_SIGNALS` at 50. The sibling uses the same creation and deletion pattern at 170–175 and 367–376. The repository guide lists no test fixture. | No new helper or fixture needed.
- The supplied live results justify the nested handler at `qubessalt/__init__.py:244–248`. Without it, an interrupted start left `qubesctl` hung for 90 seconds. With it, the command exited with status 130. The setup failure tests check that the next run succeeds. No test in the patch merely exercises a guard. | Keep the handler, its explanation and the commit message.
- Occupied names now cause a per-target failure instead of reuse. An interrupted run can therefore require manual removal of its disposable. The 31-character limit, CLI defaults, concurrency and existing tests are unchanged. The separate worker-pool hang during Salt execution also occurred on main. | Keep the documented recovery instructions. Leave the unrelated hang outside this patch.

CHOICE: n/a

VERDICT: ship
