The devices tray menu in dom0 treats device names as Pango markup. A provider qube such as sys-usb can make dom0 display "FAKE DOM0" in large red letters. A bare `&` leaves the label empty. The usb.ids name for 046a:002a is "Mouse: CHERRY Wireless Mouse & Keyboard", and its row and submenu header are blank.

Escape device data with `GLib.markup_escape_text()` in the device row, submenu header, parent line and detach row. Plain-text labels would lose the bold detach text and the NEW marker. Escaping in the device object would change the name used for sorting.

[collapsed: Testing and verification]

[collapsed: Released package log]

[collapsed: Unit test and CI]

Fixes QubesOS/qubes-issues#11384

Written with AI assistance: AI models found the bug, wrote the patch, the test and this text, ran all tests and reviewed the code, with nothing checked by hand.
