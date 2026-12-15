BLOCKING: none

NON-BLOCKING:
- The smallest fix is to escape device text where each widget builds its markup, preserving the menu’s own formatting. The production diff does only that. | Keep all four call sites.
- `Device.update_description()` owns the raw name (`qui/devices/backend.py:238–244`). The widget constructors own the markup: `DetachWithWidget` escapes companion names at `qui/devices/actionable_widgets.py:287`, `DeviceHeaderWidget` escapes the name and parent at lines 537 and 553, and `MainDeviceWidget` escapes the name at line 605. | These are independent labels. No value is escaped twice, and no filtering or scheduling logic is duplicated.
- I searched for `markup_escape_text`, `escape`, markup helpers, device name consumers, `make_device` and `make_vm`. The patch reuses `GLib.markup_escape_text`, already used at `qubes_config/new_qube/new_qube_app.py:374`, and the existing fixtures at `qui/tests/test_device_input_warning.py:29–43`. | No new helper is needed.
- `qui/devices/actionable_widgets.py:553` retains a redundant `str()` because `backend.py:202` already stores the parent as a string. | Optional removal of the existing conversion. Keep the escape.
- `qui/tests/test_device_input_warning.py:144–162` checks the displayed text of four labels, including the `NEW` suffix. None of the assertions merely exercises a guard. | Delete no test or branch.
- The three removed test-file lines update the module description and parameterize the fixture while preserving its `"Test device"` default. Existing assertions, production operators, defaults and attachment behavior are unchanged. | The `old-tests` warning is accounted for.
- Verified tree `f3968f9ab14bf6b96a60312f0a74f7bc69cdfdb4` against both patch blobs. `git diff --check` passed. | Static shape review only; I did not rerun the GUI or test suite.

CHOICE: n/a

VERDICT: ship
