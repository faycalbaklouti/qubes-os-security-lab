BLOCKING:
- `qubessalt/__init__.py:154` | Delete `return_data = "NO RESULT"`. The patch moves this assignment, but every branch at lines 213–230 overwrites it before the return at line 253. Exceptions propagate through `finally`. | The cleanup block starts immediately after creation, with no change to any returned result.

NON-BLOCKING:
- Smallest fix | Always create the management disposable and let qubesd reject an occupied name before granting access or copying the pillar. The cleanup changes address consequences of that fix.
- Ownership | `ManageVM.salt_call()` owns the disposable. `qubessalt/__init__.py:145–153` names and creates it, `:156–162` configures and starts it, and `:236–252` releases it. No duplicate creation, state check or cleanup path remains.
- Reuse | I searched the supplied module for `disp-mgmt-`, `add_new_vm`, `auto_cleanup`, `start`, `kill`, domain deletion and policy handling. Keep the existing client operations, `qrexec_policy()` at line 363 and `EXIT_SIGNALS` at line 50. The supplied `client-main-backup-dispvm.py:170–175,367–376` uses the same creation and deletion pattern. The repository guide identifies no test fixture.
- Cleanup and tests | Keep both cleanup handlers. `LIVE-FINDING.md:13–28` records the unguarded deletion replacing `SystemExit` and leaving qubesctl hung for 90 seconds. The interruption check exercises observable process termination. No tests were added, removed or weakened.
- Public behaviour | An occupied name now fails the target, including when an interrupted run left its disposable behind. Operators must clear that leftover before retrying. The naming convention, 31-character limit, template selection, policy permissions and CLI defaults remain unchanged.

CHOICE: n/a
VERDICT: shrink
