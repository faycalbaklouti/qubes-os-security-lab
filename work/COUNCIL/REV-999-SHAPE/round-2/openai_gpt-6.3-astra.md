BLOCKING: none

NON-BLOCKING:
- The smallest fix is to [load the firewall on domain load](https://github.com/QubesOS/qubes-core-admin/pull/999#discussion_r4892909983), schedule expiry on load and clone, and let `save()` remove expired rules from memory and disk. | Keep the implementation. The additional guards cover removed qubes and malformed firewall files.
- `Firewall.save()` owns removal and notification (`qubes/firewall.py:528-536,552`). `_expire_rules()` delegates to it (`:512-519`). `clone()`, `load()` and `save()` request scheduling (`:483,503,553`); only `_schedule_expire_rules()` computes the minimum and arms the timer (`:559-569`). | The second pass finds the next deadline without duplicating the expiry calculation [Marek questioned](https://github.com/QubesOS/qubes-core-admin/pull/999#discussion_r4892618763). No scheduling hunk can be deleted independently.
- Searched `expired`, `_expire_rules`, `firewall.save`, `firewall.clone`, `firewall-changed`, `domain-load` and `firewall_conf`. Existing helpers are `Expire.expired` (`qubes/firewall.py:243-244`), `NetVMMixin.on_firewall_changed` (`qubes/vm/mix/net.py:757-762`) and the `TestVM`, `TestApp`, `TestVMM` fixtures (`qubes/tests/firewall.py:40-58`). | Keep their reuse. The existing domain-load handler at `qubes/vm/mix/net.py:288-307` checks network loops and returns early without a net qube.
- `test_010_auto_expire_removed_vm` (`qubes/tests/firewall.py:667-675`) directly exercises the membership guard, but checks two observable effects: no notification and no file creation. `test_190_domain_load_firewall_broken` (`qubes/tests/vm/mix/net.py:410-427`) checks startup and subsequent access. | Delete neither. The recorded mutation runs show each is the sole test catching its respective regression. Tests 008 and 009 independently catch missing scheduling on load and clone.
- Beyond the original symptom, expiry now writes a disposable's remaining rules to disk and overwrites manual XML edits made since loading. The `<` comparison, default rules and offline-mode condition remain unchanged. `test_006` now uses an online fixture, a UNIX timestamp and an independent expected list (`qubes/tests/firewall.py:579,589,593`). | Retain the test corrections and disclose the persistence changes. The recorded two-save probe shows duplicate timers on both main and this revision.

CHOICE: n/a

VERDICT: ship
