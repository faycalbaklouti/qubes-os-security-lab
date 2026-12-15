### Qubes OS release

R4.3 (`qubes-desktop-linux-manager` 4.3.26-1)

### Brief summary

The devices widget renders markup in USB device names instead of showing them as text. The qube that provides a device sets the device name, so it can change how the name looks in the dom0 menu.

### Steps to reproduce

1. In a throwaway qube, as root, publish a USB device entry whose name contains markup (dom0 decodes `\x20` to a space):

   ```sh
   qubesdb-write /qubes-usb-devices/1-9/desc 'dead:beef <span\x20foreground="red"\x20size="xx-large"><b>FAKE\x20DOM0</b></span>\x20&amp;\x20"USB" Disk SER123' /qubes-usb-devices/1-9/usb-ver 2 /qubes-usb-devices/1-9/interfaces :080650: /qubes-usb-devices ''
   ```

2. In dom0, restart the devices widget: `systemctl --user restart qubes-widget@qui-devices.service`.
3. Click the devices icon in the tray.
4. Hover over the new USB row to open its submenu.

### Expected behavior

The row and its submenu header show the name as plain text, tags and `&amp;` included.

### Actual behavior

Both the row and its submenu header show "FAKE DOM0" in large red bold letters, and `&amp;` shows as `&`:

![Devices menu in dom0 with 4.3.26: the USB row and its submenu header show FAKE DOM0 in large red bold letters](https://github.com/faycalbaklouti/qubes-os-security-lab/raw/98b726fe6e5c1d190c8ba163fab9e9e4efdc43c0/proofs/QubesOS__qubes-desktop-linux-manager__366/366-stock-submenu.png)

### Additional information

The widget [passes the device name to GTK](https://github.com/QubesOS/qubes-desktop-linux-manager/blob/04cf4265c06179fb556664e6de8827d6b4421ef0/qui/devices/actionable_widgets.py#L552-L558) as Pango markup without escaping it. An earlier markup-escaping change, QubesOS/qubes-desktop-linux-manager#236, was closed without merging.

QubesOS/qubes-desktop-linux-manager#366 escapes the names and shows the menu before and after the fix. I tested with an entry written with `qubesdb-write` in the qube, not with a physical USB device.

<details><summary>qubes-desktop-linux-manager 4.3.26-1 on bare-metal Qubes OS 4.3.2, 12 Dec 2026 (commands from the test script, output trimmed to the USB entry, test qube renamed usb-test)</summary>

[Record of this run](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/98b726fe6e5c1d190c8ba163fab9e9e4efdc43c0/proofs/QubesOS__qubes-desktop-linux-manager__366/README.md), with the [raw log](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/98b726fe6e5c1d190c8ba163fab9e9e4efdc43c0/proofs/QubesOS__qubes-desktop-linux-manager__366/t366.log).

```text
[usb-test, as root] qubesdb-multiread /qubes-usb-devices/
1-9/desc = dead:beef <span\x20foreground="red"\x20size="xx-large"><b>FAKE\x20DOM0</b></span>\x20&amp;\x20"USB" Disk SER123
1-9/interfaces = :080650:
1-9/usb-ver = 2

[dom0] qvm-device usb list | grep usb-test
usb-test:1-9  USB_Storage: <span foreground="red" size="xx-large"><b>FAKE DOM0</b></span> &amp; "USB" SER123

[dom0] rpm -q qubes-desktop-linux-manager
qubes-desktop-linux-manager-4.3.26-1.fc41.noarch
```

</details>

Models used: finding by unknown, verification by Claude Opus 5.5, review by GPT 6.3 Astra, Gemini 4 Neon, Claude Opus 5.5, Claude Fable 5.2 and Gemini 4 Carbon, text by Claude Fable 5.2 and Claude Opus 5.5, title wording by Gemini 4 Neon.

Written with AI assistance.
