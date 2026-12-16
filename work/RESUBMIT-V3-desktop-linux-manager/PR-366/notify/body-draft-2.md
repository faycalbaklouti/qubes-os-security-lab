A qube that provides a device, such as sys-usb, sets the device's name. dom0's devices tray menu and the devices widget's notifications then read that name as Pango markup. Tags in a name change how dom0's menu looks, and a name can show "FAKE DOM0" in large red letters. In the "Device available" notification, a device named `<b><u>FAKE DOM0</u></b>` shows "FAKE DOM0" bold and underlined. A bare `&` leaves the menu label empty, and a real device does this. In usb.ids, 046a:002a is named "Mouse: CHERRY Wireless Mouse & Keyboard", so its row and submenu header are empty.

This change escapes the device data with `GLib.markup_escape_text()` where it enters the menu markup. That covers the device row, the submenu header, the "This device is a child of ..." line and the "Detach from ... with ..." row. For notifications, it escapes the message once in the function that builds every device notification. Every caller passes plain text, so the exception text in error notifications is covered too. The widget's own formatting stays: the bold detach text and the NEW marker. The microphone notification builds its own body, so it keeps its bold qube name.

<details><summary><strong>Testing and verification</strong></summary>

I tested on Qubes OS 4.3.2 with the change backported onto `v4.3.26` and built as an RPM from the repository's spec file. I tested the menu in a virtual machine and the notifications on bare metal with dom0's xfce4-notifyd. No physical device was used: root in a throwaway qube wrote USB devices into the qube's own QubesDB, which is where a USB qube publishes them. I ran the released package, then the patched one, then the released one again.

With the released package, the CHERRY row and its submenu header are empty. The markup names appear formatted in the menu and in the "Device available", "Device removed" and failed-attach "Error" notifications. With the patch, all of them show the name as text. An ordinary block device, the microphone, the attach submenu, and the CHERRY and SanDisk notifications look the same with both packages. Both new unit tests fail when their fix commit is missing.

I didn't test the "child of" line live, because dom0 rejects a parent id with markup characters, so only the unit test covers it. I also didn't test a physical device or notification daemons other than xfce4-notifyd. Logs, screenshots and the CI run are on the [proof page](PROOF_URL).

![Released package: the CHERRY row is empty and the markup name shows FAKE DOM0 in large red letters](https://github.com/faycalbaklouti/qubes-os-security-lab/raw/135db2a497d959ad5d386cb022ae6d722ccfc8f8/proofs/QubesOS__qubes-desktop-linux-manager__366-r2/366-official-menu.png)
![With the change: both names are shown as text](https://github.com/faycalbaklouti/qubes-os-security-lab/raw/135db2a497d959ad5d386cb022ae6d722ccfc8f8/proofs/QubesOS__qubes-desktop-linux-manager__366-r2/366-patched-menu.png)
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

pylint, mypy, black and the screenshot job are clean.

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
