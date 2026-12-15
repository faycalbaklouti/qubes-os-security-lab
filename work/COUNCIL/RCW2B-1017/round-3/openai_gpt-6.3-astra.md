BLOCKING: none

NON-BLOCKING:
- Smallest fix | Reject any supplied option other than `deferred` in the shared parser. The diff does only that and tests it.
- State ownership | `QubesAdminAPI._get_template_feature_options()` owns option parsing and template selection at `qubes/api/admin.py:1425-1436`. The only changed check is at lines 1429-1433. Both callers at lines 1450 and 1509 reuse it. One comparison on base, one on head.
- Existing helpers | Searched `qubes/api/` for `deferred`, argument splitting, `enforce` and `_validate_feature_name`, and checked the feature lookup methods and API fixtures. `self.enforce()` at `qubes/api/__init__.py:345-355` raises the required exception. [Existing shutdown validation](https://github.com/QubesOS/qubes-core-admin/blob/54618967645f712a6cab3f412b29584d8a2a75d1/qubes/api/admin.py#L1274-L1285) uses the same pattern. The test reuses `AdminAPITestCase` and `call_mgmt_func()` at `qubes/tests/api_admin.py:76-158`.
- Deletions | None. Keep `qubes/tests/api_admin.py:2022-2040`. The two template values distinguish actual lookup behavior. The supplied runs show the test fails on base and catches both mutations. Neither assertion merely exercises a guard.
- Scope | The equality operator, active-template default, valid argument forms, empty-name handling and existing tests remain unchanged. Malformed options now raise `ProtocolError` before lookup, including when the feature is missing. The installed-package policy test remains pending. This verdict covers tree `f2dd29ee47c9d58b83cb3c1a2d1b3641d6c2f415`.

CHOICE: n/a

VERDICT: ship
