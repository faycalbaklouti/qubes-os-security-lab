Escape device names in the devices menu and notifications

The qube that provides a device (sys-usb for USB devices) sets its name, and dom0's devices widget reads that name as markup, both in the tray menu and in its notifications. I showed that a USB device named `<b><u>FAKE DOM0</u></b>` appears as a bold, underlined "FAKE DOM0" in the "Device available" notification. In the menu, a name with markup can show "FAKE DOM0" in large red letters. A plain `&` breaks the label: the real usb.ids name of 046a:002a, "Mouse: CHERRY Wireless Mouse & Keyboard", leaves its row and its submenu header empty.

This change escapes the device data with `GLib.markup_escape_text()` where it enters the menu markup. The widget's own formatting stays, so the detach text is still bold and the NEW marker is still there. For the notifications, the message is escaped once in `emit_notification()`, which builds all seven device notifications. Every caller passes plain text, so the exception text in the error notifications is escaped too. The microphone notification builds its own body and keeps its bold qube name.

Fixes QubesOS/qubes-issues#11384

<details><summary><strong>Testing and verification</strong></summary>

I tested on Qubes OS 4.3.2: the menu in a virtual machine and the notifications on bare metal. For both, I backported the change onto `v4.3.26` and built it as an RPM from the spec file. Root in a throwaway qube wrote the test devices into its own QubesDB, the same way a USB qube publishes its devices. I ran the released package, then the patched one, then the released one again. With the released package, the names above were read as markup in the menu and in the "Device available", "Device removed" and failed-attach "Error" notifications. With the change, they were shown as text.

For normal use, I checked an ordinary block device, the microphone and the attach submenu, and they look the same with both packages. In the notifications, the CHERRY name and an ordinary SanDisk name also read the same with both. I didn't test the "This device is a child of ..." line live, because dom0 rejects a parent id with markup characters, so only the unit test covers it. I also didn't test a physical device or any notification daemon other than xfce4-notifyd. The new tests fail without the fix and pass with it, and the CI commands pass. Proof: PROOF_URL

![the released package's notification shows FAKE DOM0 bold and underlined](https://github.com/faycalbaklouti/qubes-os-security-lab/raw/TRACKER_SHA/proofs/QubesOS__qubes-desktop-linux-manager__366-r4/366n-official-markup-available.png)
![with the change, the notification shows the tags as text](https://github.com/faycalbaklouti/qubes-os-security-lab/raw/TRACKER_SHA/proofs/QubesOS__qubes-desktop-linux-manager__366-r4/366n-patched-markup-available.png)
![released: the CHERRY row is empty and the markup name shows FAKE DOM0 in large red letters](https://github.com/faycalbaklouti/qubes-os-security-lab/raw/135db2a497d959ad5d386cb022ae6d722ccfc8f8/proofs/QubesOS__qubes-desktop-linux-manager__366-r2/366-official-menu.png)
![with the change: both names are shown as text](https://github.com/faycalbaklouti/qubes-os-security-lab/raw/135db2a497d959ad5d386cb022ae6d722ccfc8f8/proofs/QubesOS__qubes-desktop-linux-manager__366-r2/366-patched-menu.png)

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
