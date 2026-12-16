BLOCKING:
- `qubesmanager/settings.py:1657-1670,1716-1719` | The wildcard assignment matches every missing device at its port (`qubesadmin/device_protocol.py:1523-1526`). I exercised the actual dialog save, Apply and read-back methods with the client's device objects and an in-memory assignment store using `test_609`'s data. Changing the selection from `[1]` to `[1, 2]` rewrote the port-wide assignment and returned `[0, 1, 2, 3]`. The present device acquired the option without being selected. | Shrink the assignments considered for a missing row to its own assignment. Keep the existing matching behavior for present devices, including the two-assignment case in `test_606`.

NON-BLOCKING:
- Smallest fix | Use the same device identity to display, edit and apply the option, remove it when cleared, and refresh the saved choice. The wildcard rewrite above exceeds that scope.
- State ownership | `VMSettingsWindow.define_strict_reset_devices()` owns the saved and pending selections (`settings.py:1707-1720`), initialized at `:269` and refreshed at `:1677`. `no_strict_reset()` parses the option at `:67-70`, called at `:1659` and `:1711`. Apply matches assignments at `:1641` and checks membership at `:1644,1654-1655,1660,1664`. The dialog displays and edits the pending selection at `device_list.py:49-53,59-62`. There is no separate scheduler.
- Existing helpers and fixtures | I searched the manager and client for strict-reset handling, assignment matching, boolean conversion and device fixtures. The patch reuses `DevListWidgetItem.dev`, `DeviceAssignment.matches()`, `VirtualDevice.__eq__`, `settings_fixture`, `MockDevice` and `check_errors`. `qubesadmin.utils.qbool()` raises on unrecognized strings, so it is not an equivalent replacement for the option reader.
- Tests | Keep `test_605` through `test_609`. Each checks observable behavior and fails on the base. None tests only a guard. `test_609` stops at initial selection (`test_vm_settings.py:2518-2521`), so it misses the save failure above. Delete the surplus blank line at `:2361`.
- Scope | Assignment creation and removal retain the base behavior. No unrelated defaults, operators or existing tests change. The supplied CI log reports 427 passed, one skipped and pylint 10/10. The live device-only scenario checks display and cancels; it does not establish that Apply succeeds.

CHOICE: n/a
VERDICT: shrink
