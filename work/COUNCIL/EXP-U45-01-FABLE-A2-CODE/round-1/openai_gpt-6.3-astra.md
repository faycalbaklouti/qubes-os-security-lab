BLOCKING: none

NON-BLOCKING:
- Smallest fix | Create a fresh management disposable for each play and use the returned object throughout. The diff also changes naming and cleanup to prevent collisions and abandoned running disposables on repeated failures.
- State ownership | `QubesPlayExecutor._start_mgmt_disp_vm()` owns name generation, truncation and creation at `qubes_proxy.py:448-464`. `run()` owns teardown at `:474-485` and returns the actual name at `:543`. `test_proxy.py:292` reconstructs the old name solely to exercise the regression. No production logic is duplicated.
- Existing helpers | Searched for `disp-mgmt-`, `DISPVM_NAME_MAXLEN`, `add_new_vm`, `ExitStack`, executor fixtures and VM cleanup helpers. `qubes_helper.py:173-193,195-231` returns a status rather than the created object. Keep the existing direct creation call, name limit, `run_playbook`, `vm`, `run_module` and `mark_vm_created`.
- Deletions | Neither test is guard-only. `test_proxy.py:287-302` checks which qube ran the play. `:305-323` checks teardown after policy setup fails. The policy removal assertion also protects against an unnecessary policy file rewrite. No hunk or branch needs removal.
- Scope | Exact-name policies and scripts will no longer match. Cleanup now removes the archive and directory before the policies, and remaining callbacks run even if an earlier cleanup fails. No existing test, comparison operator, template, network or GUI default changes.
- Evidence | Verified head `23a74686`, fix tree `4fe7da5121f8ce3450f8dd6caf28028b57516619` and final tree `556e3130667b8ff311649dbd40667568057969b7` against the checkout. The 18 passing proxy tests are reported in the supplied evidence, not independently rerun.

CHOICE: n/a

VERDICT: ship
