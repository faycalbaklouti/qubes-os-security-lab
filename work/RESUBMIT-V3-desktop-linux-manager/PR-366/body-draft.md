Escape device names in the devices tray menu

A qube that provides a device, such as sys-usb, sets that device's name, and dom0's devices tray menu reads the name as Pango markup. That lets the qube change how dom0's menu looks, for example by showing "FAKE DOM0" in large red letters. A bare `&` leaves the label empty. That happens with a real device: usb.ids names 046a:002a "Mouse: CHERRY Wireless Mouse & Keyboard", and its row and submenu header are blank.

This change escapes device data with `GLib.markup_escape_text()` at the point where it enters the markup. That covers the device row, the submenu header, the "This device is a child of ..." line and the "Detach from ... with ..." row. The widget's own markup stays, including the bold detach text and the NEW marker. I escaped at each use because plain-text labels would lose that formatting. Escaping in the device object would put entities into every other use of the name.

Fixes QubesOS/qubes-issues#11384

<details><summary><strong>Testing and verification</strong></summary>

I tested on Qubes OS 4.3.2 in a virtual machine, with the change backported to v4.3.26 because a package built from `main` doesn't install on 4.3. Root in a throwaway qube wrote two USB devices into that qube's QubesDB, which is where a USB qube publishes its devices. With the released package, the CHERRY row and header were empty and the markup name showed "FAKE DOM0" in large red letters. With the patched package, both names showed as text followed by the NEW marker, and an ordinary block device, a microphone and the attach submenu looked the same as before. I didn't test the "child of" line live because dom0 rejects such a parent id before it reaches the menu, so only the new unit test covers it. That test fails without the fix, and screenshots and logs are on the proof page: PROOF_URL

</details>

<details><summary>Released package log</summary>

```
Failed to set text 'Mouse: CHERRY Wireless Mouse & Keyboard' from markup due to error parsing markup: Error on line 1: Entity did not end with a semicolon
```

The patched package logs no `Failed to set text` line.

</details>
