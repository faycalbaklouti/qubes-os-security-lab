BLOCKING: none

NON-BLOCKING:
- Smallest fix | Exclude `features-request` from `admin.Events` using the existing internal-event filter. The production diff does only that.
- State ownership | `QubesMgmtEventsDispatcher.vm_handler` owns the exclusion at `qubes/api/admin.py:80`. Both global and single-qube subscriptions use it (`:1371-1373`). No duplicate filtering, computation or scheduling.
- Existing helpers and fixtures | Searched for `features-request`, `domain-is-fully-usable`, `vm_handler`, `apply_filters` and neighboring event tests. The existing tuple follows [354aa14c](https://github.com/QubesOS/qubes-core-admin/commit/354aa14c5346ae04d6d3af4c217714d1b7f5b170). The test reuses `self.vm` and the callback mock from `test_270_events`.
- Deletions | None. `qubes/tests/api_admin.py:1876-1886` checks observable delivery: the request is absent and the next ordinary event arrives unchanged. The recorded base and reverted runs fail on the extra request; the revised tree passes 299 tests with 5 skipped. No guard-only test.
- Public behaviour | `qvm-events` loses the raw request from both `qubes.FeaturesRequest` and `qubes.NotifyTools`, regardless of size. Extension handling and subsequent `domain-feature-set:*` notifications remain intact. No operators, defaults or existing tests change.
- Round 3 | All four wording corrections are present. The current and revised heads share tree `6b71803cc50846e4bc8a4bcf3a1f23b06a2c0265`. The live evidence covers the same production line on 4.3.53, not a package built from that tree.

CHOICE: n/a

VERDICT: ship
