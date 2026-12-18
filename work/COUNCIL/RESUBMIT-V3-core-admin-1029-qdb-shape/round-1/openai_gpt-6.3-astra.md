BLOCKING:
- `qubes/vm/mix/net.py:608-624`, moving detachment after the property change | A failed direct reset now loses its retry. Start with an explicit running net qube and `default_netvm=None`. `del vm.netvm` removes the explicit value before detachment (`qubes/__init__.py:306-314`). If detachment raises, repeating the reset sees `None == None` and returns at `net.py:582-583`. The Admin API then saves the reset without retrying detachment (`qubes/api/admin.py:449-450`). On main, the failed detach precedes deletion. This follows from the source; run R tested assignment, not reset. | Hold back the move as written. The per-qube exception handling remains independently justified.

NON-BLOCKING:
- Smallest change | Catch `qubesdb.Error` alongside the existing exceptions in `Qubes.on_property_set_default_netvm()`; the held revision also changes direct assignment retry behavior.
- State ownership | `qubes/app.py:2045-2055,2066-2079` selects default users for validation and application respectively. `qubes/vm/mix/net.py:381-387` replays deferred changes, `:576-589` filters unchanged resets, `:614-627` schedules detachment or deferral and refreshes the old net qube, and `:454-482` owns interface lookup and removal. The exception belongs around each reset, as [ben-grande requested](https://github.com/QubesOS/qubes-core-admin/pull/1044#issuecomment-7821201640).
- Existing helpers | Searched for network property handlers, `detach_network`, `deferred-netvm-original`, `reload_connected_ips`, and network test fixtures. `on_domain_started_net()` already logs per-qube failures. `TC_90_Qubes` supplies both clients; `TC_00_NetVMMixin.setup_netvms()` supplies the direct-change fixture.
- Tests | Delete none for redundancy. `test_210` through `test_212` exercise distinct observable failures. The addition at `qubes/tests/vm/mix/net.py:162-167` checks a real retry regression, but only for explicit assignment. No new test merely exercises a guard.
- Public behavior | The new `or newvalue is None` condition retries explicit disconnection. A shared QubesDB write failure now permits saving the default with every client disconnected, as run H2 showed. A missing QubesDB connection still raises `AttributeError` on both main and the revision. No property default or existing assertion changed.

CHOICE: n/a
VERDICT: shrink
