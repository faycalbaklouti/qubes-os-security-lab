BLOCKING:
- `qubesmanager/settings.py:1705` | Recording the raw port ID also makes the existing new-assignment check at `:1640-1641` apply `no-strict-reset=True` to a different device at the same port. `RESPONSES.md` records this live result. The old assignment's exception now follows its replacement without the user selecting it. | Keep the display, clearing and second-Apply fixes for the original assignment. Remove the implicit transfer to its replacement. No deletion alone preserves both behaviours.

NON-BLOCKING:
- Smallest fix | Use the same port ID as the dialog, decode the stored option, remove it when cleared and update the saved selection after Apply. The diff also changes replacement behaviour.
- State ownership | `VMSettingsWindow.define_strict_reset_devices()` reads and copies the selection at `qubesmanager/settings.py:1697-1706`. `__apply_devices_tab__()` checks new assignments at `:1640-1641`, compares selections at `:1650-1652`, writes the changed option at `:1656-1659` and updates the baseline at `:1667`. `qubesmanager/device_list.py:49-56,61-64` displays and edits the pending selection. No duplicate scheduling.
- Existing helpers | I searched for `strict_reset`, `no-strict-reset`, `qbool`, `get_boolean_feature` and `test-pci-dev`. `qubesmanager/utils.py:149-156` uses string truthiness for features and cannot decode `"False"`. Keep the option parser and reuse of `settings_fixture` at `qubesmanager/tests/test_vm_settings.py:81,123-162`.
- Tests | Keep both. Test 605 checks selection and both assignment payloads. Test 606 at `qubesmanager/tests/test_vm_settings.py:2429-2436` checks the saved list rather than the dialog, but catches a distinct decoding error. Neither merely exercises a guard. The recorded revert run fails both.
- Other behaviour | The membership comparison and required-device filter are unchanged. Missing options still mean off. A stored `"False"` now displays as off even on qubesd before 4.3.54, which treats it as on. No existing tests changed.

CHOICE: n/a
VERDICT: shrink
