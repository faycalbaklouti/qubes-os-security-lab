BLOCKING: none

NON-BLOCKING:
- The smallest fix is to reject every supplied suffix except `deferred` in the shared parser. The diff does only that. | Keep `qubes/api/admin.py:1429-1433`.
- `QubesAdminAPI._get_template_feature_options()` owns option parsing and template selection at `qubes/api/admin.py:1425-1436`. Both callers at lines 1450 and 1509 consume its result. | No duplicate validation or scheduling to remove.
- Searched `qubes/api`, `qubes/features.py` and `qubes/tests/api_admin.py` for option validators, deferred constants, template selection and fixtures. `self.enforce()` at `qubes/api/__init__.py:345` matches the existing `vm_shutdown` pattern at `qubes/api/admin.py:1280`. | Keep the existing helper and `AdminAPITestCase.call_mgmt_func()` fixture at `qubes/tests/api_admin.py:146`.
- `test_313` at `qubes/tests/api_admin.py:2022-2040` distinguishes active and deferred template values and checks rejection through both public methods. The supplied results show failure on base and revert, and success with the fix. | Delete no tests or setup. Neither assertion tests a private guard.
- Empty, unknown and compound suffixes now raise `ProtocolError` instead of selecting the active template. The equality operator, unsuffixed default, valid deferred lookup, permission checks and existing tests are unchanged. | No behavior beyond the reported parsing defect to remove.

CHOICE: n/a
VERDICT: ship
