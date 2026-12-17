BLOCKING: none

NON-BLOCKING:
- Smallest fix | Defer network changes until validation succeeds and isolate each qube’s update failure so later qubes still switch. Both changes are necessary.
- State ownership | `qubes/app.py:2045-2055,2064-2073` selects qubes for validation and application respectively. `qubes/vm/mix/net.py:577-589` skips unchanged values; `609-640` owns detachment, deferral and attachment. `374-387` replays the deferred change through that handler. No second detach implementation was added.
- Existing helpers | I searched for `detach_network`, `deferred-netvm-original`, the netvm property handlers, exception handlers and netvm fixtures. `detach_network()` at `qubes/vm/mix/net.py:454-482` already reads the live interface. The exception policy matches `on_domain_started_net()` at `342-353`. `TC_90_Qubes.setUp()` at `qubes/tests/app.py:652-691` supplies both clients.
- Deletions | Keep all three tests. `qubes/tests/app.py:1518,1537,1570` exercise unchanged defaults, refusal without side effects and continued processing after failure. None merely exercises a guard. The recorded base and revert failures distinguish the two fixes.
- Behavior beyond the bug | `qubes/app.py:2072-2073` turns update exceptions into warnings, allowing the Admin API to save the new default even when the old interface remains attached. `qubes/vm/mix/net.py:614-624` also applies to explicit netvm changes. A running template with its own `None` default can now reach `detach_network()` because the event supplies the old global value. The existing XML lookup returns when no interface exists. No property defaults or existing tests changed. Keep the PR in draft pending the failed-detach decision raised in [#1044](https://github.com/QubesOS/qubes-core-admin/pull/1044#issuecomment-7821201640).

CHOICE: n/a

VERDICT: ship
