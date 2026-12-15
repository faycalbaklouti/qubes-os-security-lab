BLOCKING: none
NON-BLOCKING:
- The smallest fix is to require successful creation of a new management DispVM before granting access to the target. | Keep both hunks. The cleanup prevents failed setup from blocking subsequent runs.
- `ManageVM.salt_call()` owns the DispVM lifecycle in `qubessalt/__init__.py:145-162,236-252`. It computes the name once, creates and starts the DispVM once, and tears it down in one place. The policy calls at lines 160 and 239 are complementary. | No duplicated logic to remove.
- I searched both versions for `add_new_vm`, `auto_cleanup`, `qrexec_policy`, `EXIT_SIGNALS` and the cleanup exceptions. The existing policy helper at line 363 and signal constant at line 50 remain in use. The sibling implementation at `sibling-backup-dispvm.py:170-175,367-376` uses the same creation and removal pattern. The repository guide lists no test fixtures. | No additional helper needed.
- Keep `qubessalt/__init__.py:242-248`. The installed package without the inner handler hung after an interrupted start. The final tree preserved exit status 130. The supplied tests check observable cleanup and subsequent runs; none merely exercises a guard. | Delete no hunk, branch, comment, test or commit-message sentence.
- An occupied name now fails the target instead of reusing the qube. Operators may need to remove a leftover DispVM before retrying. The commit message explains that consequence. Naming, defaults, concurrency and existing tests remain unchanged. | No further change.
CHOICE: n/a
VERDICT: ship
