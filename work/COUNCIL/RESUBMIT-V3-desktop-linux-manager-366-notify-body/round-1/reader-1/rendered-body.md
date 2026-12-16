The qube that provides a device (sys-usb for USB devices) sets its name, and dom0's devices menu and the widget's notifications read that name as markup. A name with tags can make a menu row say "FAKE DOM0" in large red letters, or make "Device X is available." show it bold and underlined.  usb.ids names 046a:002a "CHERRY Wireless Mouse & Keyboard", and the bare `&` leaves that device's row and submenu header empty.

The menu escapes device data with `GLib.markup_escape_text()` before inserting it into markup. That covers the device row, the submenu header, the "This device is a child of ..." line and the "Detach from ... with ..." row. The widget's own markup stays, including the bold detach text and the NEW marker. The shared notification function escapes each message once. All callers pass plain text, including exception messages. The microphone notification builds its own body and keeps its bold qube name.

 Plain-text labels would lose the formatting. Escaping in the device object would expose entities to every other caller. marmarek agreed to both changes.

[collapsed: Testing and verification]

[collapsed: Notification bodies as the daemon received them]

[collapsed: Unit tests]

Fixes QubesOS/qubes-issues#11384

Written with AI assistance: AI models found the bug, Claude Opus 5.5 and Claude Fable 5.1 wrote the patch and the tests and ran them on Qubes OS 4.3.2, Claude Opus 5.5 wrote this text, GPT 6.3 Astra and Gemini 4 Neon reviewed the code, and GPT 6.3 Astra reviewed the text, with nothing checked by hand.
