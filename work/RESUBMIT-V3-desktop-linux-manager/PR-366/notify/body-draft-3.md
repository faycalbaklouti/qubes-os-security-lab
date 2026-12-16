A qube that provides devices, such as sys-usb, sets the device names, and dom0's devices widget reads those names as Pango markup. I showed that a USB device named `<b><u>FAKE DOM0</u></b>` makes the devices menu show "FAKE DOM0" in large red letters, and makes the "Device available" notification show it bold and underlined. A bare `&` breaks the label instead. A real CHERRY receiver, "Wireless Mouse & Keyboard" in usb.ids, gets an empty row and an empty submenu header.

This change escapes device data with `GLib.markup_escape_text()` where it goes into the menu's markup. It also escapes the notification body once in `emit_notification()`, which builds all seven device notifications. The widget's own markup stays: the bold detach text, the NEW marker and the microphone notification's bold qube name. I followed marmarek's comment here and escaped the names when they are displayed. Escaping them in the device object would put entities into every other place the name is used.

<details><summary><strong>Testing and verification</strong></summary>

I tested on Qubes OS 4.3.2 with the change backported onto `v4.3.26` and built as an RPM. Root in a throwaway qube wrote fake USB devices into its own QubesDB, the same way a USB qube publishes them. With the released package, the markup name was styled in the menu and in the "Device available", "Device removed" and attach "Error" notifications, and the CHERRY row was empty. With the change, both names show as text, and an ordinary block device, the microphone, the attach submenu and an ordinary SanDisk name look the same as before. I didn't test a physical device or any notification daemon other than xfce4-notifyd. I also didn't test the "This device is a child of ..." line live, because dom0 rejects such a parent id before it reaches the menu, so only the unit test covers it. Each new unit test fails without its fix, and the suite, pylint, mypy and black pass. Logs and screenshots are on the [proof page](PROOF_URL).

Released, menu:
![Released package: the CHERRY row is empty and the markup name shows FAKE DOM0 in large red letters](https://github.com/faycalbaklouti/qubes-os-security-lab/raw/135db2a497d959ad5d386cb022ae6d722ccfc8f8/proofs/QubesOS__qubes-desktop-linux-manager__366-r2/366-official-menu.png)

Patched, menu:
![With the change, both names are shown as text](https://github.com/faycalbaklouti/qubes-os-security-lab/raw/135db2a497d959ad5d386cb022ae6d722ccfc8f8/proofs/QubesOS__qubes-desktop-linux-manager__366-r2/366-patched-menu.png)

Released, notification:
![The released package's notification shows FAKE DOM0 bold and underlined](https://github.com/faycalbaklouti/qubes-os-security-lab/raw/TRACKER_SHA/proofs/QubesOS__qubes-desktop-linux-manager__366-r4/366n-official-markup-available.png)

Patched, notification:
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
