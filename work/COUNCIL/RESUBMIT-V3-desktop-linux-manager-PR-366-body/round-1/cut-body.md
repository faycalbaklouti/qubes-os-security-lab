The devices tray menu in dom0 treats names set by a device provider such as sys-usb as Pango markup. The qube can thus make dom0 display "FAKE DOM0" in large red letters. A bare `&` leaves the label empty. For example, usb.ids names 046a:002a "Mouse: CHERRY Wireless Mouse & Keyboard", and its row and submenu header are blank.

Escape device data with `GLib.markup_escape_text()` where it enters the markup: the device row, the submenu header, the "This device is a child of ..." line and the "Detach from ... with ..." row. Plain-text labels would lose the bold detach text and the NEW marker. Escaping in the device object would change the name used for sorting.

<details><summary><strong>Testing and verification</strong></summary>

I tested a v4.3.26 backport in a Qubes OS 4.3.2 VM because the package built from `main` doesn't install on 4.3. Root in a throwaway qube wrote two USB devices into that qube's QubesDB. The released package left the CHERRY row and header empty and displayed "FAKE DOM0" in large red letters. The patched package showed both names as text followed by the NEW marker. An ordinary block device, a microphone and the attach submenu looked unchanged. dom0 rejects parent IDs containing markup before they reach the menu, so only the new unit test covers the "child of" line. It fails without the fix. The suite, pylint, mypy and black pass on both commits. Logs and screenshots: PROOF_URL

![Released 4.3.26: the CHERRY row is empty and the markup name shows FAKE DOM0 in large red letters](https://github.com/faycalbaklouti/qubes-os-security-lab/raw/135db2a497d959ad5d386cb022ae6d722ccfc8f8/proofs/QubesOS__qubes-desktop-linux-manager__366-r2/366-official-menu.png)

![With the change: both names are shown as text](https://github.com/faycalbaklouti/qubes-os-security-lab/raw/135db2a497d959ad5d386cb022ae6d722ccfc8f8/proofs/QubesOS__qubes-desktop-linux-manager__366-r2/366-patched-menu.png)

</details>

<details><summary>Released package log</summary>

```
Failed to set text 'Mouse: CHERRY Wireless Mouse & Keyboard' from markup due to error parsing markup: Error on line 1: Entity did not end with a semicolon
```

The patched package logs no `Failed to set text` line.

</details>

Fixes QubesOS/qubes-issues#11384

Written with AI assistance: AI models found the bug, wrote the patch, the test and this text, ran all tests and reviewed the code, with nothing checked by hand.
