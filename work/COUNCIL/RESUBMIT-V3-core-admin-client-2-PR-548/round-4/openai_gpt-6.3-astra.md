BLOCKING: none

NON-BLOCKING:
- The smallest fix is to keep an assignment when either its frontend or backend is selected, while still reading every qube’s assignments. The diff does only that. | Keep both production hunks.
- `qubesadmin/tools/qvm_device.py:119–121` passes the selection through. `_load_devices()` owns the device set, preserves the selection at `:148`, chooses the scan scope at `:149–155` and filters assignments once at `:165–171`. `_load_frontends_info()` at `:185–200` lists all frontends of retained devices. | No duplicate selection logic to remove.
- Searched `_load_devices`, `_load_lines`, `get_assigned_devices` and backend accessors across `qubesadmin`. `DeviceAssignment.backend_domain` at `qubesadmin/device_protocol.py:1325–1327` already returns `self.virtual_device.backend_domain`. The same tool uses it at `:383` and `:472`. | At `qubesadmin/tools/qvm_device.py:170`, optionally drop `.virtual_device` from `ass.virtual_device.backend_domain`.
- `qubesadmin/tests/tools/qvm_device.py:275–302` reuses `setUp`, `expected_device_call`, `StdoutBuffer` and `assertAllCalled`. Its exact stdout assertion catches the unrelated row that `test_001` and `test_005` miss. The supplied results show it fails before the fix and after reverting it. | Keep the test. No guard-only test or redundant branch to delete.
- The new `and actual_devices` at `qubesadmin/tools/qvm_device.py:149` preserves the previous assignment scan and missing-qube handling. The `or` conditions at `:168–170` preserve unrestricted listings and both selected roles. | No unrelated change to defaults, public behavior or existing tests.

CHOICE: n/a

VERDICT: ship
