BLOCKING: none

NON-BLOCKING:
- The smallest fix is to defer detachment and recording the original net qube until `property-set:netvm`, including deferred removal. The diff does that, as [Ben requested](https://github.com/QubesOS/qubes-core-admin/pull/1029#discussion_r4959664519). | Keep the production hunks.
- `NetVMMixin.on_property_set_netvm` owns the transition. `qubes/vm/mix/net.py:614-624` checks the old provider once, records a paused change or detaches, and reuses that check at `:626-627`. Deferred replay dispatches at `:381-387`; `detach_network` reads the actual interface at `:462-482`. | No duplicate detach decision to remove. `qubes/app.py:2047-2048` only corrects the comment.
- I searched for `detach_network`, `property-set:netvm`, `property-reset:netvm`, `deferred-netvm-original` and net qube fixtures. The existing reset handler at `qubes/vm/mix/net.py:577-589` already skips equal values. `qubes/tests/vm/mix/net.py:42-68` uses a separate test application and replaces its domain collection. | Keep the existing `TC_90_Qubes` fixture and the shared `_add_netvm` helper at `qubes/tests/app.py:1507-1515`.
- Neither new test exercises only a guard. `qubes/tests/app.py:1517-1534` checks an unchanged default; `:1536-1567` checks rejection before either running or paused clients are changed. Both failed on base and revert. The second also caught the premature deferred write alone. | Keep both tests. Existing tests are unchanged.
- `qubes/vm/mix/net.py:459-482,621-624` removes the no-provider exception and permits detachment for a deferred change or a running old provider. A running template with its own `None` default can now reach the XML lookup because `qubes/app.py:2065-2069` passes the old global default. An absent interface returns at `:480`. A detach failure now occurs after property storage (`qubes/__init__.py:267-275`). | Retain the draft status for the failure-ordering discussion. No property defaults or public signatures change.

CHOICE: n/a
VERDICT: ship
