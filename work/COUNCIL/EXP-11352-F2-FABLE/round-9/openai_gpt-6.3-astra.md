BLOCKING: none

NON-BLOCKING:
- Smallest fix | Replace a departing qube's rules in its former netvm with drop-all unless another running qube uses the address. The production diff does only that, with error handling for shutdown.
- State ownership | `qubes/vm/mix/net.py:520-553` owns publication. It selects addresses at :529-532, checks shared addresses at :533-540, selects rules at :546-549 and uses the existing write and notification sequence. `block_in_netvm()` at :503-518 owns the error policy. Shutdown (:327), paused reassignment (:651) and successful detach (:661-664) invoke it. No second writer or scheduler.
- Existing helpers | Searched for `reload_firewall_for_vm`, `/qubes-firewall/`, `qdb_entries`, address ownership checks, `connected_vms`, `untrusted_qdb`, `setup_netvms` and `TestQubesDB`. The existing writer and fixtures are reused. `qubes/firewall.py:456-458,562-579` confirms the empty ruleset format. `qubes/vm/qubesvm.py:1203-1213` explains why an unavailable connection needs a separate check.
- Deletions and tests | Keep both tests and all production hunks. `qubes/tests/vm/mix/net.py:382-384` checks a guard through a mock, but uniquely catches M3: an unnecessary block during deferred application that subsequent publication would mask. The disconnected-QubesDB case at :495-502 checks that shutdown completes without raising. The shared-address case now reuses the existing fixture.
- Scope | No existing operators, defaults or tests change. `attached=True` preserves ordinary publication. A paused same-netvm assignment produces an extra drop-all notification, but the supplied check confirms that the setter restores the rules before returning. The reported busy-service limitation remains. Neither warrants another branch.
- Reviewed tree | Verified `d4cc502242f314bf405a52cb03257a9d42fbe3be` and the supplied diff against the checkout. The supplied three-arm results show both new tests failing before and after reversion, with 15 passing and one skipped on the fix. I did not rerun the tests.

CHOICE: n/a

VERDICT: ship
