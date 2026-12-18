# Device attachment prompt shows "qubes.MyOperation" instead of some device names

## What breaks

When two or more qubes have an assignment for the same USB device, dom0 asks which qube gets it ("Device attachment" prompt, `qubes-device-agent`). For a device whose name contains `&`, the Device row shows `qubes.MyOperation`, the placeholder from the .glade file, instead of the device. One real example is 046a:002a, which usb.ids in dom0 names "CHERRY Wireless Mouse & Keyboard". The user then picks a target without seeing which device it is.

The backend qube (sys-usb for USB) sets the device name, or picks the vendor and product IDs that select a usb.ids name. `AttachmentConfirmationWindow.__init__()` passes that name to `Gtk.Label.set_markup()`. A bare `&` is invalid markup, so GTK logs a warning and keeps the old label text. Names with valid tags would be drawn as markup. In this run, though, the markup test name didn't reach the prompt: dom0 built the description from other fields ("Evil SER123"), so markup rendering in the prompt was not shown.

Our open QubesOS/qubes-desktop-linux-manager#366 escapes device names in the devices menu and in the widget's notifications, but not in this prompt (`qui/tools/qubes_device_agent.py` is not in its diff). Two of our earlier audit notes say this prompt uses `set_text()` or that #366 covers it. Both are wrong for upstream main `5c645d0` and for the shipped 4.3.26-1.

## How to see it

On Qubes OS 4.3.2 (`qubes-desktop-linux-manager-4.3.26-1.fc41`): in a throwaway qube, publish a USB device with ID 046a:002a in its own QubesDB:

    qubesdb-write /qubes-usb-devices/1-10/desc "046a:002a Cherry Receiver SER456" \
      /qubes-usb-devices/1-10/usb-ver 2 /qubes-usb-devices/1-10/interfaces ":080650:" /qubes-usb-devices ""

In dom0, assign it with `--ask --port` to two running qubes (`qvm-device usb assign --ask --port <qube> <backend>:1-10`), then remove the device and publish it again. The prompt opens, and the device agent logs:

    Gtk-WARNING **: 08:23:20.138: Failed to set text 'USB_Storage: CHERRY Wireless Mouse & Keyboard' from markup due to error parsing markup: Error on line 1: Entity did not end with a semicolon; ...

The screenshot `evidence/shots/G-shipped-amp-crop.png` shows "Device: qubes.MyOperation". With the change, `evidence/shots/G-settext-amp-crop.png` shows the real name.

## Patch

`0001-devices-show-attach-prompt-device-names-as-text.patch` (on main `5c645d0`, 1 line):

    -        self._device_label.set_markup(device_name)
    +        self._device_label.set_text(device_name)

`set_text()` fits better than `markup_escape_text()` here: the prompt adds no markup of its own to this label. If #366 is revised again, this line belongs there, because it has the same cause and marmarek already agreed to escaping device names.

## Test results

Bare-metal Qubes OS 4.3.2 with Xfce. The shipped file was used first, then the one-line edit was applied to the installed file, then the original was put back (`rpm -V qubes-desktop-linux-manager` clean). The device agent was restarted for each build.

| Device name | Shipped | With `set_text` |
|---|---|---|
| CHERRY Wireless Mouse & Keyboard (046a:002a) | `qubes.MyOperation`, two Gtk warnings | real name |
| SanDisk Corp. Ultra Fit (0781:5583) | real name | real name |
| test name with tags (dead:beef) | "Evil SER123", tags not used by dom0 | same |

No unit test was written, because no submission is planned. A test would go in `qui/tests/`, using the repository's fixtures.

Kind: `bug:low`, with no security impact demonstrated. This is a tracker note only, because non-security submissions are stopped.

Written with AI assistance: Claude Opus 5.5 found it, ran the live test and wrote the patch and this note, and no second model family has verified it yet.
