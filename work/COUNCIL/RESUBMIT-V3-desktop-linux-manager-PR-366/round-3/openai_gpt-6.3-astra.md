BLOCKING: none

NON-BLOCKING:
- Escape device names where the widgets insert them into Pango markup, preserving the menu’s own formatting. | The production diff does only that.
- `backend.Device.update_description()` owns the raw name (`qui/devices/backend.py:238-244`). The widget constructors own markup: `DetachWithWidget` at `qui/devices/actionable_widgets.py:287`, `DeviceHeaderWidget` at lines 537 and 553, and `MainDeviceWidget` at line 605. | Keep all four calls. Each escapes a distinct insertion into a label. No filtering or scheduling is duplicated.
- I searched `qui/devices`, `qui/tests` and `qubes_config` for markup setters, escaping helpers and device fixtures. | Keep `GLib.markup_escape_text()`, already used at `qubes_config/new_qube/new_qube_app.py:374`, and the existing `make_vm()` and `make_device()` fixtures at `qui/tests/test_device_input_warning.py:29-43`.
- `qui/devices/actionable_widgets.py:553` retains an unnecessary `str()` conversion. `backend.Device.__init__()` already stores the parent as a string at `qui/devices/backend.py:202`. | Optional deletion of the existing conversion. It predates this patch.
- `qui/tests/test_device_input_warning.py:144-162` checks the displayed text of all four labels, including the `NEW` suffix. | Keep the test. None of its assertions merely exercises a guard. The fixture retains its previous default description, and no existing test changes its expectations.
- Tree `f3968f9ab14bf6b96a60312f0a74f7bc69cdfdb4` changes no operators, production defaults or public behavior beyond literal device-name display. | `git diff --check` passed. This was a source review; I did not rerun the GUI or test suite.

CHOICE: n/a

VERDICT: ship
