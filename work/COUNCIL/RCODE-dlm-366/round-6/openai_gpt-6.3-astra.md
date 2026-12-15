BLOCKING: none

NON-BLOCKING:
- Smallest fix | Escape device-supplied text where each widget builds its markup, leaving the menu's formatting intact. The production diff does only that.
- Ownership | `Device.update_description()` owns the raw name (`qui/devices/backend.py:238-244`). The widget constructors own rendering: `DetachWithWidget` escapes companion names at `qui/devices/actionable_widgets.py:287`, `DeviceHeaderWidget` escapes the name and parent at `:537,553`, and `MainDeviceWidget` escapes the name at `:605`. These are separate labels. No filtering or scheduling is duplicated.
- Reuse | I searched `qui/devices`, `qui/tests`, `qui/utils.py` and the configuration widgets for escaping helpers and device fixtures. The patch uses the [existing GLib escaping idiom](https://github.com/QubesOS/qubes-desktop-linux-manager/blob/364dc8a94d3d22c4073ce9b1b4dc08d3e1d7e9f2/qubes_config/new_qube/new_qube_app.py#L374) and reuses `make_vm`, `make_device`, `MOUSE` and `AUDIO`.
- Removals | None. `qui/tests/test_device_input_warning.py:144-162` checks the displayed text of all four labels. The timestamp exercises the visible `NEW` suffix. No assertion merely exercises a guard.
- Scope | No production operators, defaults, attachment actions or existing assertions change. The fixture retains its original description by default. I matched the patch to tree `f3968f9ab14bf6b96a60312f0a74f7bc69cdfdb4`. I did not run the GUI tests.

CHOICE: n/a

VERDICT: ship
