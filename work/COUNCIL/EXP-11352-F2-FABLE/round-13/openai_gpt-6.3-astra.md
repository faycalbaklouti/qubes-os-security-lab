BLOCKING: none

NON-BLOCKING:
- 1. The smallest fix is to replace the departing qube’s published rules with drop-all rules for each address no other running qube uses on that net qube. | The diff does only that.
- 2. `reload_firewall_for_vm()` owns publication in `qubes/vm/mix/net.py:519-552`. It selects addresses at 528-531, checks shared addresses at 532-539, selects rules at 545-548 and uses one write sequence at 540-552. `block_in_netvm()` owns cleanup errors at 503-517. | Keep the shutdown call at 327 and both comparisons at 650-651 and 663-664. The first protects an unchanged net qube while paused. The second prevents blocking the destination during deferred replay.
- 3. I searched for `reload_firewall_for_vm`, `/qubes-firewall/`, `qdb_entries`, `connected_vms`, address lookup helpers and `TestQubesDB`. | Keep the existing writer and `connected_vms` at `qubes/vm/mix/net.py:259-265`. `Firewall.policy` and `qdb_entries()` at `qubes/firewall.py:456-458,562-568` establish the empty ruleset format. The literal avoids loading the departing qube’s firewall. Both tests reuse `setup_netvms()` and `TestQubesDB`.
- 4. No hunk, branch or test should go. `qubes/tests/vm/mix/net.py:398-400` checks a helper call rather than final database contents, but subsequent publication would hide an intermediate drop. Lines 511-518 check that shutdown completes without a database connection. | Keep both. The recorded M3 and M6 mutations fail respectively. Both new tests fail on base and revert, and pass on the reviewed tree.
- 5. `attached=True` preserves existing callers. The new error handling applies only to cleanup. No existing operator, configuration default, attachment order or test changes. | Keep the stated limitation: publication does not guarantee that the agent has already applied the drop-all rules. The supplied unit results cover tree `4477a14e58ac02753aea19fa88c1c6c8ccb3b155`; I did not independently verify a live run.

CHOICE: n/a

VERDICT: ship
