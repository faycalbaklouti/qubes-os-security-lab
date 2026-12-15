BLOCKING: none

NON-BLOCKING:
- Smallest fix | Replace the departing qube’s published rules with drop-all in its former net qube, unless another running qube there uses the address. The diff stays within that scope.
- State ownership | `qubes/vm/mix/net.py:519-552` owns publication, including address selection (528-531), shared-address filtering (532-539), rule selection (545-548) and QubesDB writes (543, 549-552). `block_in_netvm()` at 503-517 owns cleanup errors. Shutdown calls it at 327. The identical comparisons at 650-651 and 663-664 protect distinct paths: a paused change and a successful detach. Removing either breaks M11 or M3. No scheduling was added.
- Existing helpers | I searched for `reload_firewall_for_vm`, `connected_vms`, `untrusted_qdb`, `qdb_entries`, drop policies and QubesDB fixtures. `qubes/firewall.py:456-458,562-579` already serializes an empty firewall as drop-all. The literal at `qubes/vm/mix/net.py:548` avoids loading or modifying the departing qube’s firewall. Both tests reuse `setup_netvms()` and `TestQubesDB`.
- Deletions | None. `qubes/tests/vm/mix/net.py:398-400` checks a guard through a mock rather than observing QubesDB writes. Keep it because subsequent publication would conceal an erroneous intermediate drop, and M3 shows this assertion catches it. The disconnected QubesDB case at 511-518 checks that shutdown completes without an exception; M6 distinguishes it from the write-error case.
- Scope | `attached=True` preserves existing callers. No existing comparison operator, property default, attachment order or existing test changes. Cleanup alone tolerates QubesDB failures. The documented delay before the agent processes drop-all remains.
- Evidence | I confirmed tree `4477a14e58ac02753aea19fa88c1c6c8ccb3b155` and both supplied files against the checkout. The supplied results show both new tests failing on base and revert, 15 passing and one skipped on the fix, and all 11 mutants detected. The final package’s live run was pending in the supplied status. The earlier live results cover a different tree.

CHOICE: n/a

VERDICT: ship
