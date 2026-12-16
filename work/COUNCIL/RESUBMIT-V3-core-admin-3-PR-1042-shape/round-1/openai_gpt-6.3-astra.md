BLOCKING: none

NON-BLOCKING:
- The smallest fix is to publish drop-all rules for each unused address in the old net qube on shutdown or a net qube change. The production diff does only that. | Keep the shutdown hook at `qubes/vm/mix/net.py:327` and both change paths at `:650–651` and `:663–664`. The repeated comparison protects different paths: the paused path returns early, and the normal path must wait for successful detachment.
- `NetVMMixin.block_in_netvm()` owns cleanup and error handling at `qubes/vm/mix/net.py:503–517`. `reload_firewall_for_vm()` owns address selection at `:528–531`, shared-address filtering at `:532–539`, rule selection at `:545–548` and publication at `:540–552`. | Keep the single writer. Neither lifecycle handler duplicates the address filter or QubesDB write sequence.
- I searched the tree for `reload_firewall_for_vm`, `connected_vms`, `qdb_entries`, `untrusted_qdb` and the drop policy. `qubes/firewall.py:456–458,562–579` defines the existing policy and serializer. The serializer includes configured rules, so it cannot directly supply the detached rule set. | Keep the explicit drop policy and reuse of `connected_vms`, `setup_netvms()` and `TestQubesDB`.
- `qubes/tests/vm/mix/net.py:398–400` checks a guard through a mock rather than observing QubesDB. | Retain it. Deferred replay would otherwise publish a temporary drop in the new net qube before restoring its rules at `qubes/vm/mix/net.py:688–694`. A final-state assertion would miss that regression. The disconnected case at `qubes/tests/vm/mix/net.py:511–518` checks that shutdown completes when the connection returns `None`. Delete neither test.
- The new `attached=True` default preserves existing callers. No existing operator, firewall default or test changes. Cleanup logs write failures and skips unavailable connections. | Keep the stated limitation: publication does not guarantee that the old net qube has processed the drop rules before address reuse. I checked both changed file hashes against the patch; I did not rerun the tests.

CHOICE: n/a

VERDICT: ship
