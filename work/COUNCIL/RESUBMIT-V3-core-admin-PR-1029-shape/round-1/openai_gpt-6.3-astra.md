BLOCKING: none

NON-BLOCKING:
- The smallest fix is to refuse a net qube change while the running qube's stubdomain still has a vif, before detaching any affected qube. The diff does only that. | Keep both production hunks.
- `NetVMMixin.on_property_pre_set_netvm` owns the refusal. `qubes/vm/mix/net.py:596-616` defines the check and `:622` calls it. `qubes/app.py:2045-2049` selects default users once, `:2051-2052` checks them all, and `:2053-2063` dispatches the existing events, which repeat the check. | Keep both calls. Removing the first permits partial detachment. Removing the second leaves direct changes unchecked.
- I searched for `stubdom_xid`, `device/vif`, `property-pre-set:netvm`, `property_is_default("netvm")`, `get_vm` and `setup_netvms`. The patch reuses `QubesVM.stubdom_xid`, `is_running()`, `QubesVMNotHaltedError` and both existing test fixtures. I found no existing stubdomain vif helper. | Keep the shared check. The cached ID at `qubes/vm/qubesvm.py:1130-1133` makes the separate running-state check necessary.
- `qubes/tests/vm/mix/net.py:332-364` tests refusal and permitted changes. `qubes/tests/app.py:1507-1538` tests default assignment and reset without detaching an earlier qube. The fixture's `test-alt-dvm` sorts before `test-dvm` by name, as `qubes/vm/__init__.py:316-319` specifies. | Delete neither test. Neither merely exercises a guard.
- The refusal precedes the paused-qube deferral at `qubes/vm/mix/net.py:636-642` and the stopped-target error at `:623-634`. An affected paused qube now rejects the change immediately, and the new error takes precedence when both checks apply. No existing operator, default or test changed. | Retain these consequences. The paused case was assessed from source only. The supplied diff matches tree `655b64f80aa12ca887177435cf811490ce41c748`.

CHOICE: n/a
VERDICT: ship
