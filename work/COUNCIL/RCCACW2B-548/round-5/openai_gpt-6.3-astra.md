BLOCKING: none

NON-BLOCKING:
- Smallest fix | Keep assigned devices whose frontend or backend is selected, while retaining the all-qube scan. The diff does only that.
- Selection owner | `qubesadmin/tools/qvm_device.py:119-121` passes the selection. `_load_devices()` preserves it at line 148, determines the scan scope at lines 151-155 and filters once at lines 165-170. `_load_frontends_info()` at lines 197-199 describes retained devices without repeating the selection.
- Existing helpers | I searched `_load_devices`, `_load_lines`, `get_assigned_devices`, `backend_domain` and `matches`. The patch reuses the assignment cache in `qubesadmin/devices.py:254-280` and the backend property in `qubesadmin/device_protocol.py:1325-1327`. Neither helper already filters by selected qube.
- Tests | Keep `qubesadmin/tests/tools/qvm_device.py:275-302`. It reuses `expected_device_call`, `StdoutBuffer` and `assertAllCalled`. The recorded base and revert runs fail on the extra `test-vm1:dev2` row; all 42 module tests pass with the fix. Existing `test_001` and `test_005` cover shared frontends and selected backends. No test exercises only a guard.
- Scope | Delete no hunks or branches. The added `and actual_devices` preserves the existing assignment scan and missing-qube handling. The `or` conditions preserve unrestricted listings and either selected endpoint. No defaults, existing tests or other command behavior change. The recorded live runs exclude wildcard assignments and `--all` with `--exclude`.

CHOICE: n/a

VERDICT: ship
