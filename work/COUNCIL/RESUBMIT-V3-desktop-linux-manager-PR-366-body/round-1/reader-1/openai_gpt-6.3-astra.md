1. The devices tray lets a device provider control how device names appear in dom0. The fix treats those names as literal text while preserving the menu’s own formatting.

2. Anyone using the devices tray can see blank labels for ordinary device names containing `&`. A malicious provider such as sys-usb can also display misleading text in large red letters in dom0.

3. It escapes device data with `GLib.markup_escape_text()` when building the device row, submenu header, parent-device line and detach row.

4. Escaping at the point of display preserves the bold detach text and NEW marker without changing the names used for sorting.

5. I’d check that all four places display markup literally, that names containing `&` appear correctly, and that ordinary attachment, detachment, sorting and formatting still work. I’d also check for double escaping.

6. “Written with AI assistance: AI models found the bug, wrote the patch, the test and this text, ran all tests and reviewed the code, with nothing checked by hand.”

7. Yes. I’d want to see before and after screenshots from a running Qubes desktop, particularly for the blank labels and the provider-controlled formatting.
