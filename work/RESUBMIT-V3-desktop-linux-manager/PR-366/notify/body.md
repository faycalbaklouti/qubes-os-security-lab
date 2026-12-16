The qube that provides a device (sys-usb for USB devices) sets its name, and dom0's devices menu and the widget's notifications read that name as markup. A name with tags can make a menu row say "FAKE DOM0" in large red letters, or make "Device X is available." show it bold and underlined.  usb.ids names 046a:002a "CHERRY Wireless Mouse & Keyboard", and the bare `&` leaves that device's row and submenu header empty.

The menu escapes device data with `GLib.markup_escape_text()` before inserting it into markup. That covers the device row, the submenu header, the "This device is a child of ..." line and the "Detach from ... with ..." row. The widget's own markup stays, including the bold detach text and the NEW marker. The shared notification function escapes each message once. All callers pass plain text, including exception messages. The microphone notification builds its own body and keeps its bold qube name.

 Plain-text labels would lose the formatting. Escaping in the device object would expose entities to every other caller. marmarek agreed to both changes.

<details><summary><strong>Testing and verification</strong></summary>

I backported the change onto `v4.3.26` and built it as an RPM for Qubes OS 4.3.2. I tested the menu in a virtual machine and the notifications on bare metal with xfce4-notifyd. In each run, root in a throwaway qube wrote test USB devices into its own QubesDB. I ran the released, patched and released packages in that order.

With the released package, the CHERRY row and its submenu header are empty, and the widget logs a `Failed to set text` error. A name with tags is drawn as markup in the menu and in the "Device available", "Device removed" and attach "Error" notifications. With the change, both names show as text everywhere and the error is gone.

An ordinary block device, the microphone and the attach submenu look the same with both packages. Both packages show the same CHERRY and SanDisk names in notifications, with `&` displayed as `&`.

The new tests fail without the fixes and pass with them. 448 tests passed, 1 skipped. pylint, mypy and black are clean. I didn't test the "child of" line live, because dom0 rejects such a parent id before it reaches the menu. I didn't test physical devices or other notification daemons. Full logs and screenshots: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/31d9dd2940fbdac9a29ebbaeb124009b8f1445c4/proofs/QubesOS__qubes-desktop-linux-manager__366-r4/README.md

Menu, released and with the change:

![Released: the CHERRY row is empty and the markup name shows FAKE DOM0 in large red letters](https://github.com/faycalbaklouti/qubes-os-security-lab/raw/135db2a497d959ad5d386cb022ae6d722ccfc8f8/proofs/QubesOS__qubes-desktop-linux-manager__366-r2/366-official-menu.png)
![With the change: both names are shown as text](https://github.com/faycalbaklouti/qubes-os-security-lab/raw/135db2a497d959ad5d386cb022ae6d722ccfc8f8/proofs/QubesOS__qubes-desktop-linux-manager__366-r2/366-patched-menu.png)

Notification, released and with the change:

![The released package's notification shows FAKE DOM0 bold and underlined](https://github.com/faycalbaklouti/qubes-os-security-lab/raw/31d9dd2940fbdac9a29ebbaeb124009b8f1445c4/proofs/QubesOS__qubes-desktop-linux-manager__366-r4/366n-official-markup-available.png)
![With the change, the notification shows the tags as text](https://github.com/faycalbaklouti/qubes-os-security-lab/raw/31d9dd2940fbdac9a29ebbaeb124009b8f1445c4/proofs/QubesOS__qubes-desktop-linux-manager__366-r4/366n-patched-markup-available.png)

</details>

<details><summary>Notification bodies as the daemon received them</summary>

```
######## official
   notification as the daemon received it: Device available -> Device USB_Storage: <b><u>FAKE DOM0</u></b> SER123 is available.
######## patched
   notification as the daemon received it: Device available -> Device USB_Storage: &lt;b&gt;&lt;u&gt;FAKE DOM0&lt;/u&gt;&lt;/b&gt; SER123 is available.
   notification as the daemon received it: Device available -> Device Mouse: CHERRY Wireless Mouse &amp; Keyboard is available.
```

</details>

<details><summary>Unit tests</summary>

```
# notification fix commit alone, then with its test commit (run-tests.sh)
================ 447 passed, 1 skipped, 357 warnings in 52.80s =================
================ 448 passed, 1 skipped, 357 warnings in 51.63s =================
# the new test on the PR's earlier head, on the branch, with the fix commit reverted
================= 1 failed, 448 deselected, 1 warning in 0.40s =================
================= 1 passed, 448 deselected, 1 warning in 0.28s =================
================= 1 failed, 448 deselected, 1 warning in 0.44s =================
```

</details>

Fixes QubesOS/qubes-issues#11384

Written with AI assistance: AI models found the bug, Claude Opus 5.5 and Claude Fable 5.1 wrote the patch and the tests and ran them on Qubes OS 4.3.2, Claude Opus 5.5 wrote this text, GPT 6.3 Astra and Gemini 4 Neon reviewed the code, and GPT 6.3 Astra reviewed the text, with nothing checked by hand.
