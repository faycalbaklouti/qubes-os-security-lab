BLOCKING:
- `qubesmanager/settings.py:1705-1706` | A device-specific exception becomes a port-wide exception. When a replacement fails `old.matches(dev)` at line 1637, lines 1640-1649 still assign it with `no-strict-reset=True` without the user selecting that option. `RESPONSES.md` confirms the live reproduction. The existing [dialog](https://github.com/QubesOS/qubes-manager/blob/55a87fe7ae5d91a0c8fa263dd2f06791cd19e06b/ui/devicelist.ui#L20-L39) describes a device-specific choice. Disclosing the regression does not preserve that choice. | Hold this tree. No deletion alone fixes the regression while retaining the reported fix.

NON-BLOCKING:
- Smallest fix | Match the stored option to the assigned device, remove it when cleared, and remember successful changes for the next Apply. The diff goes beyond that by transferring the option to a replacement.
- State ownership | `VMSettingsWindow.define_strict_reset_devices()` reads the option at `settings.py:1697-1706`. `PCIDeviceListWindow` displays and edits the pending selection at `device_list.py:46-56,61-65`. `__apply_devices_tab__()` checks membership for new assignments at `settings.py:1640-1641`, compares selections at 1650-1652, writes the changed option at 1656-1661 and updates the baseline at 1667. No duplicate parser or scheduling logic.
- Existing helpers | Searched `qubesmanager/` for strict-reset handling, boolean parsers and PCI fixtures. `utils.py:149-156` uses feature truthiness and cannot distinguish `"False"`. Keep the explicit parser and the existing `settings_fixture` in `tests/test_vm_settings.py:80-162`.
- Tests | Keep both tests. `test_605` checks selection and both Apply operations. `test_606` checks parsed state rather than visible selection, but uniquely catches the stored `"False"` regression. Neither merely reaches a guard. The helper at `test_vm_settings.py:2371-2373` replaces the two same-port assignments with one, so neither test covers the blocker.
- Other changes | Explicit boolean membership replaces string truthiness. Clearing removes the option instead of writing `False`. The absent-option default and existing tests are unchanged. The recorded suite for tree `a481f96a` passed 424 tests with one skipped; both new tests failed on revert.

CHOICE: n/a
VERDICT: shrink
