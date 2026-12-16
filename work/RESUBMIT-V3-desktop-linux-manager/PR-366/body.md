The devices tray menu in dom0 treats device names as Pango markup. A provider qube such as sys-usb can make dom0 display "FAKE DOM0" in large red letters. A bare `&` leaves the label empty. The usb.ids name for 046a:002a is "Mouse: CHERRY Wireless Mouse & Keyboard", and its row and submenu header are blank.

Escape device data with `GLib.markup_escape_text()` in the device row, submenu header, parent line and detach row. Plain-text labels would lose the bold detach text and the NEW marker. Escaping in the device object would change the name used for sorting.

<details><summary><strong>Testing and verification</strong></summary>

I tested a v4.3.26 backport in a Qubes OS 4.3.2 VM because the package built from `main` doesn't install on 4.3. Root in a throwaway qube wrote two USB devices into its own QubesDB. The released package left the CHERRY row and header empty and displayed "FAKE DOM0" in large red letters. The patched package showed both names as text followed by the NEW marker, and an ordinary block device, a microphone and the attach submenu looked unchanged. dom0 rejects parent IDs with markup before they reach the menu, so only the unit test covers the "child of" line, and the logs, screenshots and CI runs are at https://github.com/faycalbaklouti/qubes-os-security-lab/blob/238befc8d91f79741fbe705bbc307f693b392936/proofs/QubesOS__qubes-desktop-linux-manager__366-r3/README.md

![Released 4.3.26: the CHERRY row is empty and the markup name shows FAKE DOM0 in large red letters](https://github.com/faycalbaklouti/qubes-os-security-lab/raw/135db2a497d959ad5d386cb022ae6d722ccfc8f8/proofs/QubesOS__qubes-desktop-linux-manager__366-r2/366-official-menu.png)

![With the change: both names are shown as text](https://github.com/faycalbaklouti/qubes-os-security-lab/raw/135db2a497d959ad5d386cb022ae6d722ccfc8f8/proofs/QubesOS__qubes-desktop-linux-manager__366-r2/366-patched-menu.png)

</details>

<details><summary>Released package log</summary>

```
Failed to set text 'Mouse: CHERRY Wireless Mouse & Keyboard' from markup due to error parsing markup: Error on line 1: Entity did not end with a semicolon
```

The patched package logs no `Failed to set text` line.

</details>

<details><summary>Unit test and CI</summary>

```
# fix commit alone, then with the test commit (run-tests.sh)
================ 446 passed, 1 skipped, 357 warnings in 47.12s =================
================ 447 passed, 1 skipped, 357 warnings in 48.28s =================
# the new test on main's code, on the branch, with the fix commit reverted
================= 1 failed, 447 deselected, 1 warning in 0.33s =================
================= 1 passed, 447 deselected, 1 warning in 0.31s =================
================= 1 failed, 447 deselected, 1 warning in 0.32s =================
```

</details>

Fixes QubesOS/qubes-issues#11384

Written with AI assistance: AI models found the bug, wrote the patch, the test and this text, ran all tests and reviewed the code, with nothing checked by hand.
