BLOCKING: none

NON-BLOCKING:
- Smallest fix | Exclude `features-request` from the existing internal event filter at `qubes/api/admin.py:80`. The production diff does only that.
- State ownership | `QubesMgmtEventsDispatcher.vm_handler` owns the exclusion. Both global and single-qube subscriptions use it at `qubes/api/admin.py:1371-1373`. No duplicate filtering or scheduling.
- Existing helpers and fixtures | Searched for `features-request`, `domain-is-fully-usable`, `QubesMgmtEventsDispatcher`, `vm_handler`, and the event tests. The existing exclusion tuple, `AdminAPITestCase.self.vm` at `qubes/tests/api_admin.py:113`, and the callback mock pattern at line 1620 cover the need.
- Deletions | None. Keep `test_278_events_skip_features_request` at `qubes/tests/api_admin.py:1876-1886`. It checks observable delivery: forwarding both events or dropping both fails the assertion. It does more than exercise a guard.
- Public behaviour | Subscribers lose all `features-request` events, including small requests and those from legacy `qubes.NotifyTools` (`qubes/api/misc.py:122`). Extensions still receive them. No operators, defaults, limits or existing tests change.

CHOICE: n/a
VERDICT: ship
