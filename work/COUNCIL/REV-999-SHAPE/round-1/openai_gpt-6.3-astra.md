BLOCKING:
- `qubes/tests/vm/mix/net.py:410-413`, `test_190_domain_load_firewall` | The fixture is offline (`:42`). The test checks only that the private `_firewall` cache is populated. It passes even if expiry scheduling is broken. | Delete it. `test_191` exercises the handler through `domain-load`, and `qubes/tests/firewall.py:624-651` checks actual expiry, notification and persistence.

NON-BLOCKING:
- Smallest fix | Load the firewall on `domain-load` and share the existing expiry scheduler across `load()`, `clone()` and `save()`. The production diff does that, consistent with [Marek's duplication review](https://github.com/QubesOS/qubes-core-admin/pull/999#discussion_r4892618763) and [startup review](https://github.com/QubesOS/qubes-core-admin/pull/999#discussion_r4892909983).
- State ownership | `Firewall.save()` owns pruning and notification (`qubes/firewall.py:528-536,552`). `_expire_rules()` delegates to it (`:512-519`). Calls at `:483,503,553` share one minimum calculation and timer (`:559-569`). No production hunk needs deleting.
- Existing helpers | Searched `Expire.expired` (`:243-244`), `Rule.rule`, `Rule.api_rule` and `qdb_entries()` (`:373,388,582`). The latter three filter output, not stored state. The tests reuse `TC_10_Firewall`, `TestVM`, `QubesTestCase`'s loop and `get_vm()`.
- Guard coverage | `qubes/tests/firewall.py:667-675` invokes the removal guard directly. Keep it because it verifies two observable effects: no file and no notification. Keep the malformed-file test because startup must succeed while subsequent firewall access still fails.
- Scope | The strict `<` comparison, default rules, policy and offline condition remain unchanged. `save()` now replaces the in-memory list, and expiry writes a disposable's remaining rules to disk without rereading XML. Existing `test_006` now uses wall time, enables scheduling and compares independent lists (`:579,589,593`).

CHOICE: n/a

VERDICT: shrink
