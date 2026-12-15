USB device names containing `<`, `>`, `&`, or `"` pass through `device_protocol.py` and `usb-proxy` into `qui-devices` GTK labels rendered as Pango markup.

Escape device and parent names with `GLib.markup_escape_text()` in `MainDeviceWidget`, `DeviceHeaderWidget` (including `device.parent`), and `DetachWithWidget`, and add a regression test in `qui/tests/test_device_widget.py`.

### Verification

- Tested live on Qubes OS 4.3.2 `dom0` (`qubes-desktop-linux-manager-4.3.26`) with a real USB device entry propagated from `sys-net` QubesDB through `qubesd` and `qubesadmin` into `qui.devices.actionable_widgets`.
- Unit tests (`pytest qui/tests/test_device_widget.py`: 10/10), `pylint` 4.2 (10.00/10), `black`, and `mypy` all pass.

<details><summary>Live Qubes OS 4.3.2 screenshots (before / after)</summary>

Before (stock `4.3.26`, Pango markup renders red bold text):
![before](https://raw.githubusercontent.com/faycalbaklouti/qubes-os-security-lab/c8159c401b72e67da7f9004c2c81331ae29424bc/evidence/screenshots/dlm-366-before.png)

After (with PR `#366`, literal escaped text in all four labels):
![after](https://raw.githubusercontent.com/faycalbaklouti/qubes-os-security-lab/c8159c401b72e67da7f9004c2c81331ae29424bc/evidence/screenshots/dlm-366-after.png)

</details>

Fixes QubesOS/qubes-issues#11384

Written with AI assistance.