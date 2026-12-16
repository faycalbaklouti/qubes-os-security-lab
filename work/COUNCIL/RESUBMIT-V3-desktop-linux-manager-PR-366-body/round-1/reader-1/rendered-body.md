The devices tray menu in dom0 treats names set by a device provider such as sys-usb as Pango markup. The qube can thus make dom0 display "FAKE DOM0" in large red letters. A bare `&` leaves the label empty. For example, usb.ids names 046a:002a "Mouse: CHERRY Wireless Mouse & Keyboard", and its row and submenu header are blank.

Escape device data with `GLib.markup_escape_text()` where it enters the markup: the device row, the submenu header, the "This device is a child of ..." line and the "Detach from ... with ..." row. Plain-text labels would lose the bold detach text and the NEW marker. Escaping in the device object would change the name used for sorting.

[collapsed: Testing and verification]

[collapsed: Released package log]

Fixes QubesOS/qubes-issues#11384

Written with AI assistance: AI models found the bug, wrote the patch, the test and this text, ran all tests and reviewed the code, with nothing checked by hand.
