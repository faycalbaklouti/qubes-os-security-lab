The devices widget reads device names as markup, both in the tray menu and in its notifications. The qube that provides a device sets that name (sys-usb for USB devices). Tags in the name change how dom0 shows the device. A name with `<span foreground="red" size="xx-large">` shows in large red letters in the menu. A name with `<b><u>` shows bold and underlined in "Device X is available." and the other device notifications. A bare `&` leaves the menu label empty. A real device hits this: usb.ids names 046a:002a "CHERRY Wireless Mouse & Keyboard", so its menu row and its submenu header are blank.

This change escapes the device data with `GLib.markup_escape_text()` where it enters the menu markup. It also escapes the message once in `emit_notification()`, which builds every device notification. The widget keeps its own markup, such as the bold detach text and the NEW marker. Escaping in the device object would instead put entities into every other place that uses the name. Every caller of `emit_notification()` passes plain text, so the exception text in error notifications is escaped too. The microphone notification builds its own body and keeps its bold qube name.

<details><summary><strong>Testing and verification</strong></summary>

I backported the change onto `v4.3.26`, built an RPM from the repository's spec file and installed it in dom0 of Qubes OS 4.3.2. I ran the menu test in a virtual machine and the notification test on bare metal. In both tests a throwaway qube wrote USB devices into its own QubesDB, the same way a USB qube publishes its devices. With the released package, the CHERRY row and its submenu header were empty and the `<span>` name showed in large red letters. The `<b><u>` name showed bold and underlined in the "Device available", "Device removed" and attach "Error" notifications. With the change, all of these showed the names as text, and an ordinary block device, the microphone and the attach submenu looked the same as before. The unit tests pass (448 passed, 1 skipped), and each new test fails when its fix is reverted. I did not test a physical device, notification daemons other than xfce4-notifyd, or the "This device is a child of ..." line live, because dom0 rejects such a parent id and only the unit test covers that line. Logs and screenshots are on the [proof page](PROOF_URL).

![Released package: the CHERRY row is empty and the markup name shows FAKE DOM0 in large red letters](https://github.com/faycalbaklouti/qubes-os-security-lab/raw/135db2a497d959ad5d386cb022ae6d722ccfc8f8/proofs/QubesOS__qubes-desktop-linux-manager__366-r2/366-official-menu.png)
![With the change: both names are shown as text](https://github.com/faycalbaklouti/qubes-os-security-lab/raw/135db2a497d959ad5d386cb022ae6d722ccfc8f8/proofs/QubesOS__qubes-desktop-linux-manager__366-r2/366-patched-menu.png)
![The released package's notification shows FAKE DOM0 bold and underlined](https://github.com/faycalbaklouti/qubes-os-security-lab/raw/TRACKER_SHA/proofs/QubesOS__qubes-desktop-linux-manager__366-r4/366n-official-markup-available.png)
![With the change, the notification shows the tags as text](https://github.com/faycalbaklouti/qubes-os-security-lab/raw/TRACKER_SHA/proofs/QubesOS__qubes-desktop-linux-manager__366-r4/366n-patched-markup-available.png)

</details>

<details><summary>Notification bodies as the daemon received them, and the unit test results</summary>

```
######## official
   notification as the daemon received it: Device available -> Device USB_Storage: <b><u>FAKE DOM0</u></b> SER123 is available.
######## patched
   notification as the daemon received it: Device available -> Device USB_Storage: &lt;b&gt;&lt;u&gt;FAKE DOM0&lt;/u&gt;&lt;/b&gt; SER123 is available.
   notification as the daemon received it: Device available -> Device Mouse: CHERRY Wireless Mouse &amp; Keyboard is available.
```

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
