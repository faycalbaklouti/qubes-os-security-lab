### Qubes OS release

R4.3, qubes-desktop-linux-manager 4.3.26-1

### Brief summary

The devices menu in the tray shows an empty row for a device whose name contains `&`. It happens every time the menu opens, for any device name with `&` or `<`. The name comes from the qube that provides the device, and that qube can also change the colour and size of the name in the menu.

### Steps to reproduce

Start from a running qube without network, here called `test-usb`.

1. In `test-usb`, as root, publish two USB devices in QubesDB, the way a USB qube does:
```
qubesdb-write /qubes-usb-devices/1-9/desc "dead:beef <span\x20foreground=\"red\"\x20size=\"xx-large\"><b>FAKE\x20DOM0</b></span> Disk SER123" /qubes-usb-devices/1-9/usb-ver 2 /qubes-usb-devices/1-9/interfaces ":080650:" /qubes-usb-devices/1-10/desc "046a:002a Cherry Receiver SER456" /qubes-usb-devices/1-10/usb-ver 2 /qubes-usb-devices/1-10/interfaces ":030102:" /qubes-usb-devices ""
```
2. In dom0, run `qvm-device usb list` and check that both devices are listed.
3. In dom0, click the devices icon in the tray.

### Expected behavior

The menu shows both device names as plain text.

### Actual behavior

The Mouse row and its submenu header are empty, and the storage row shows "FAKE DOM0" in large red letters.

![Official 4.3.26: the Mouse row is empty and FAKE DOM0 is large and red](https://github.com/faycalbaklouti/qubes-os-security-lab/raw/e9827506426a759c31e13dc1a6404ad158db5239/proofs/QubesOS__qubes-desktop-linux-manager__366-r2/366-official-menu.png)

### Additional information

The widget passes the device name straight to `set_markup()`: https://github.com/QubesOS/qubes-desktop-linux-manager/blob/04b471e4e88b9d8b88eb3fdbe2ce8f92afbc34ec/qui/devices/actionable_widgets.py#L552-L558

The Mouse name is a real one. It is how usb.ids lists USB ID 046a:002a.

Fix: QubesOS/qubes-desktop-linux-manager#366 escapes device names before they go into markup. With it, both names show as plain text.

I didn't test with a physical USB device. I only wrote the names into QubesDB.

<details><summary>qvm-device output and widget log</summary>

```
test-usb:1-10  Mouse: CHERRY Wireless Mouse & Keyboard
test-usb:1-9   USB_Storage: <span foreground="red" size="xx-large"><b>FAKE DOM0</b></span> SER123
```
```
qui-devices[141439]: Failed to set text 'Mouse: CHERRY Wireless Mouse & Keyboard' from markup due to error parsing markup: Error on line 1: Entity did not end with a semicolon
```

</details>

Proof page, with test runs, screenshots and logs: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/e9827506426a759c31e13dc1a6404ad158db5239/proofs/QubesOS__qubes-desktop-linux-manager__366-r2/README.md

Written with AI assistance: an AI agent ran the test on a Qubes OS 4.3.2 test system, captured and checked the screenshot, and wrote this text; no person checked them by hand.
