BLOCKING: none

NON-BLOCKING:
- Smallest fix | Replace stale rules with a drop-only policy in the departing qube’s old NetVM, preserving rules for addresses another running qube uses. The diff does only that.
- State ownership | `qubes/vm/mix/net.py:519–552` owns publication, including address selection at 528–531, shared-address filtering at 532–539 and policy selection at 545–548. `block_in_netvm()` at 503–517 owns cleanup and error handling. Shutdown calls it at 327. The comparisons at 650–651 and 663–664 cover mutually exclusive paths: before the paused return and after successful detach. Neither can be deleted independently.
- Existing helpers | Searched `reload_firewall_for_vm`, `connected_vms`, `untrusted_qdb`, `qdb_entries`, `Action.drop`, `/qubes-firewall/`, `setup_netvms` and `TestQubesDB`. The existing writer and fixtures cover publication and testing. `qubes/firewall.py:456–458,562–579` confirms the drop-only representation. No separate cleanup writer exists.
- Deletions | None. `qubes/tests/vm/mix/net.py:398–400` checks a guard through a mock, but catches an unwanted intermediate block that subsequent republication would conceal. Lines 511–518 check that shutdown completes when `untrusted_qdb` returns `None` (`qubes/vm/qubesvm.py:1205–1213`). That differs from the write failure at 498–505. Keep both.
- Scope | The new `attached=True` parameter preserves existing callers. The new helper leaves a drop-only entry and logs failed writes. No existing operator, configuration default or test changes. Publication remains asynchronous, as the commit message states. Source review only; tests were not rerun.

CHOICE: n/a

VERDICT: ship
