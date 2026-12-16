BLOCKING: none

NON-BLOCKING:
- `qui/devices/device_widget.py:864` | Keep the one-line fix. `DevicesTray.emit_notification()` owns the notification body and escapes it once. No other changed line computes, filters or schedules it.
- `qui/devices/device_widget.py:333,371` and `qui/devices/backend.py:357,373,388,399,412` | All seven callers supply plain text. Escaping the complete body also covers exception text in both error messages. The microphone notification at `device_widget.py:732` retains its intentional markup. No operators, defaults, priorities or notification IDs change.
- `qui/devices/actionable_widgets.py:287,537,553,605` and `qui/tests/test_device_widget.py:14,74–77` | Searching `emit_notification`, `set_body`, `markup_escape_text` and `def tray` confirmed the existing GLib helper, tray fixture and notification method patching pattern. Keep their reuse.
- `qui/tests/test_device_widget.py:1,116–128` | Keep the updated module description and regression test. The literal expectation checks escaping of tags and ampersands; the final assertion checks delivery. Neither exercises only a guard. No existing test changes.

CHOICE: n/a

VERDICT: ship
