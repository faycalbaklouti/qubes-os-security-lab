BLOCKING: none

NON-BLOCKING:
- Smallest fix | Create a fresh management disposable for each host and play, use that disposable throughout, and stop it even if policy setup fails. The diff stays within that scope.
- State ownership | `qubes_proxy.py:444-464` owns naming, creation and startup. `run()` owns cleanup: stopping at lines 476-477, policy removal at 480, directory removal at 483 and archive removal at 485. Line 543 returns the actual name. `tests/qubes/test_proxy.py:292` reconstructs the old name solely for the regression test. No duplicate production logic remains.
- Existing helpers | I searched for `disp-mgmt-`, `DISPVM_NAME_MAXLEN`, `add_new_vm`, `ExitStack`, both policy helpers and executor fixtures. Keep the existing constant at `qubes_proxy.py:87` and policy helpers at 352 and 439. `qubes_helper.py:173-231` returns status codes rather than the created disposable. The tests reuse `run_module`, `vm`, `mark_vm_created` and `run_playbook`.
- Deletions | None. `tests/qubes/test_proxy.py:287-302` checks that the play succeeds through a different qube. Lines 305-323 check that policy setup failure stops the disposable without removing policies that were never installed. Neither test merely exercises a guard.
- Scope | The displayed disposable name gains a random suffix. Cleanup now runs in reverse order and continues after individual cleanup failures. The supplied package comparison establishes why cleanup belongs here: without it, each failed run left another disposable running. No unrelated operators, defaults or existing tests change.
- Reviewed tree | Verified commit `03c1ea11` and tree `556e3130667b8ff311649dbd40667568057969b7` against the local checkout. This was a shape review; I did not rerun the tests.

CHOICE: n/a

VERDICT: ship
