BLOCKING: none

NON-BLOCKING:
- The smallest fix is to publish drop-all rules for unshared addresses on shutdown or after a successful net qube change, saving the old addresses before the change. | Keep both lifecycle paths. A refused change must leave the published rules intact.
- `qubes/vm/mix/net.py:286,654-660,685-687` owns the pending address snapshot. Shutdown supplies current addresses at line 328. `block_in_netvm()` handles QubesDB availability and errors at lines 504-518. | Keep `reload_firewall_for_vm()` as the sole writer at lines 520-557. It selects the rules at lines 530-535 and filters missing and shared addresses at lines 536-546. No second writer or scheduler was added.
- I searched for firewall writers, address ownership checks, netvm event handlers and QubesDB fixtures. | Reuse is sufficient: `connected_vms` at `qubes/vm/mix/net.py:259`, `Firewall(load=False)` and `qdb_entries()` at `qubes/firewall.py:445-458,562-579`, `setup_netvms()` at `qubes/tests/vm/mix/net.py:42` and `TestQubesDB` at `qubes/tests/vm/qubesvm.py:106`.
- `qubes/tests/vm/mix/net.py:410-421,541-548` exercise guards but protect observable behavior: saved network loops must load without hanging, and a disconnected QubesDB must not interrupt shutdown. | Keep both. The other new tests check published rules, refused changes and write failures. No test or production hunk needs removal.
- `qubes/vm/mix/net.py:531` reads both addresses and loads the firewall before the ordinary reload loop, whereas the original loaded rules only for a nonempty address. | No affected ordinary caller found. Existing callers retain their default behavior, and no existing test, policy default or operator changes. The reported unit results are 16 passed and one skipped; I did not rerun them.

CHOICE: n/a
VERDICT: ship
