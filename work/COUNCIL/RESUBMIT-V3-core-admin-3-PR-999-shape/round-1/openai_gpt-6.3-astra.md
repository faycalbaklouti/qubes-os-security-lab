BLOCKING: none

NON-BLOCKING:
- Smallest fix | Load the firewall on domain load, schedule expiry after loading or cloning rules, and expire the current rules through `save()` without reloading the file. The production diff does that, with guards for removed qubes and unreadable configuration.
- State ownership | `Firewall.save()` filters expired rules at `qubes/firewall.py:528-536` and fires the event at `:552`. `_schedule_expire_rules()` alone computes the next expiry and sets the timer at `:555-569`. Its callers are `clone()` at `:483`, `load()` at `:503` and `save()` at `:553`. The callback at `:512-519` delegates to `save()`. `qubes/vm/mix/net.py:782-791` triggers loading without duplicating the calculation.
- Existing helpers | I searched for `nearest_expire`, `_expire_rules`, `firewall-changed`, firewall constructors and callers of `clone()`, `load()` and `save()`. The patch reuses `Expire.expired` (`qubes/firewall.py:243-244`), the cached firewall property (`qubes/vm/mix/net.py:776-780`), `on_firewall_changed()` (`:757-762`), `TestVM`, `TC_10_Firewall` and `get_vm()`. The existing output filters at `qubes/firewall.py:373,388,582` serve serialization, not scheduling.
- Deletions | None. `test_010_auto_expire_removed_vm` (`qubes/tests/firewall.py:667-675`) directly exercises the membership guard but checks two observable effects: no file and no event. Keep it. `test_190` (`qubes/tests/vm/mix/net.py:410-427`) checks that startup continues without silently substituting default rules. Tests 008 and 009 cover distinct ways rules enter memory.
- Scope | `save()` now replaces the in-memory list even when nothing expired. Loading is eager, as the [maintainer suggested](https://github.com/QubesOS/qubes-core-admin/pull/999#discussion_r4892909983). A load followed by a save can leave two callbacks pending, as repeated saves already could. No expiry comparison, default policy, XML format or public API changes. `test_006` now exercises a real timer with an independent expected list. The [duplication concern](https://github.com/QubesOS/qubes-core-admin/pull/999#discussion_r4892618763) is addressed by one filtering loop and one shared scheduling calculation.
- Evidence | Checked tree `66e8a93b8dc23cb6823d4fa5112b6f765243a8ed` against the supplied patch and repository source. Static review only; I did not rerun tests.

CHOICE: n/a

VERDICT: ship
