BLOCKING: none

NON-BLOCKING:
- Smallest fix | Always create the management DispVM and let qubesd reject an occupied name before granting access or copying the pillar. The diff does only that and handles the cleanup consequences.
- Ownership | `ManageVM.salt_call()` owns the disposable. `qubessalt/__init__.py:145–153` names and creates it, `:156–162` configures and starts it, and `:236–252` revokes access and releases it. No second creation, state check or cleanup path remains.
- Reuse | I searched the supplied module for `disp-mgmt-`, `add_new_vm`, `auto_cleanup`, `start`, `kill`, domain deletion and policy handling. Keep `qrexec_policy()` at line 363 and `EXIT_SIGNALS` at line 50. `client-main-backup-dispvm.py:170–175,367–376` uses the same creation and deletion pattern. The repository guide lists no test fixtures.
- Round 1 rejection | The rejection holds. Reversing the patch reproduced the base blob `927f685`. The initializer at `qubessalt/__init__.py:154` was already dead on main at line 160. Both versions overwrite it on every path reaching the return. C3.8(c) leaves that cleanup in its separate tracker item.
- Hunks and tests | Delete nothing. Without the deletion handler, a disposable that never started blocks the next run. Without the narrow `QubesVMNotHaltedError` handler at `qubessalt/__init__.py:246–248`, deletion can replace `SystemExit`. `LIVE-FINDING.md:13–28` records the resulting 90-second hang. The interruption check exercises process termination, not merely the guard. No tests changed.
- Public behaviour | An occupied name now fails the target, including when an earlier run left its disposable behind. Operators must clear that leftover before retrying. The naming convention, 31-character limit, template selection, policy permissions, CLI defaults and existing tests remain unchanged.

CHOICE: n/a
VERDICT: ship
