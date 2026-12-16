The qube that provides a device (sys-usb for USB devices) sets its name, and dom0's devices menu and the widget's notifications read that name as markup. A name with tags can make a menu row say "FAKE DOM0" in large red letters, or make "Device X is available." show it bold and underlined. Real names break too. usb.ids names 046a:002a "CHERRY Wireless Mouse & Keyboard", and the bare `&` leaves that device's row and submenu header empty.

This escapes the device data with `GLib.markup_escape_text()` where it enters the menu's markup. That covers the device row, the submenu header, the "This device is a child of ..." line and the "Detach from ... with ..." row. The widget's own markup stays, including the bold detach text and the NEW marker. Notifications are escaped once, in the function that builds every device notification. All its callers pass plain text, so the exception text in the error notifications is covered too. The microphone notification builds its own body and keeps its bold qube name.

Escaping where the name is shown keeps that formatting. Plain-text labels would lose it, and escaping in the device object would put entities into every other use of the name. marmarek agreed with this approach above, also for the notifications.

<details><summary><strong>Testing and verification</strong></summary>

I backported the change onto `v4.3.26` and built it as an RPM for Qubes OS 4.3.2. I tested the menu in a virtual machine and the notifications on bare metal with xfce4-notifyd. In each run, root in a throwaway qube wrote test USB devices into its own QubesDB, the way a USB qube publishes them. I ran the released package, then the patched one, then the released one again.

With the released package, the CHERRY row and its submenu header are empty, and the widget logs a `Failed to set text` error. A name with tags is drawn as markup in the menu and in the "Device available", "Device removed" and attach "Error" notifications. With the change, both names show as text everywhere and the error is gone.

In normal use, an ordinary block device, the microphone and the attach submenu look the same with both packages. The CHERRY and SanDisk names read the same in the notifications with both packages, and `&` still shows as `&`.

The new tests fail without the fixes and pass with them. The suite passes (448 passed, 1 skipped), and pylint, mypy and black are clean. I didn't test the "child of" line live, because dom0 rejects such a parent id before it reaches the menu. I also didn't test a physical device or notification daemons other than xfce4-notifyd. Full logs and screenshots: PROOF_URL

Menu, released and with the change:

![Released: the CHERRY row is empty and the markup name shows FAKE DOM0 in large red letters](https://github.com/faycalbaklouti/qubes-os-security-lab/raw/135db2a497d959ad5d386cb022ae6d722ccfc8f8/proofs/QubesOS__qubes-desktop-linux-manager__366-r2/366-official-menu.png)
![With the change: both names are shown as text](https://github.com/faycalbaklouti/qubes-os-security-lab/raw/135db2a497d959ad5d386cb022ae6d722ccfc8f8/proofs/QubesOS__qubes-desktop-linux-manager__366-r2/366-patched-menu.png)

Notification, released and with the change:

![The released package's notification shows FAKE DOM0 bold and underlined](https://github.com/faycalbaklouti/qubes-os-security-lab/raw/TRACKER_SHA/proofs/QubesOS__qubes-desktop-linux-manager__366-r4/366n-official-markup-available.png)
![With the change, the notification shows the tags as text](https://github.com/faycalbaklouti/qubes-os-security-lab/raw/TRACKER_SHA/proofs/QubesOS__qubes-desktop-linux-manager__366-r4/366n-patched-markup-available.png)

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
