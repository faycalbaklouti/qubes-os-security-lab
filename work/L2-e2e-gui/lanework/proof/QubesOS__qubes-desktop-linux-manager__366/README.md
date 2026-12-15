# qubes-desktop-linux-manager#366: device names in the qui-devices menu, live on bare-metal Qubes OS 4.3.2

PR: https://github.com/QubesOS/qubes-desktop-linux-manager/pull/366, head `cc17bfb885d1`, tested as a backport onto `v4.3.26` (`ef2a822e`), because a dom0 package built from `main` doesn't install on 4.3.

A qube that provides USB devices sets their names. The devices tray menu (`qui-devices`) renders those names as Pango markup, so a name can change how the dom0 menu looks: with the official 4.3.26 RPM, a USB device from the test qube shows the words "FAKE DOM0" in large red bold letters, in the menu row and in the submenu header. With the PR the same name is shown as literal text.

| USB device `e2e-l2-usb:1-9`, name `<span foreground="red" size="xx-large"><b>FAKE DOM0</b></span> &amp; "USB" SER123` | official `4.3.26-1` RPM | `4.3.26` + PR RPM |
|---|---|---|
| menu row | large red bold "FAKE DOM0" (`366-stock-menu.png`) | the tags as text (`366-bpdlm366-submenu.png`, row cut by the open submenu) |
| submenu header | large red bold "FAKE DOM0" (`366-stock-submenu.png`) | `<span foreground="red" size="xx-large"><b>FAKE DOM0</b></span> &amp; "USB" SER123` as text |
| other rows (block devices, microphone), submenu with qubes to attach to | normal | normal |

## How the test was run

- `e2e-l2-usb` is a throwaway qube. Root in it wrote the device entry into its own QubesDB (`/qubes-usb-devices/1-9/desc`, `usb-ver`, `interfaces`), which is where the USB proxy in a USB qube publishes its devices. dom0's `qvm-device usb list` shows the name unchanged (first lines of `t366.log`). The device was not attached anywhere.
- For each build the user's `qubes-widget@qui-devices.service` was restarted, the tray icon clicked with `xdotool`, the USB row hovered to open its submenu, and the full dom0 screen captured.
- `qubes-desktop-linux-manager` RPMs from `rpm_spec/qubes-desktop-linux-manager.spec.in` (Fedora 41 container). Restored to the official RPM at the end (header SHA-256 match, `rpm -V` clean) and the widget restarted.

## Environment

Bare-metal Qubes OS 4.3.2, Xen 4.19.6, dom0 kernel `6.18.64-1.qubes.fc41`. KSM is off in this dom0. Device rows from other test qubes on the same host appear in the menu.

## Files

`t366.log`, `366-stock-menu.png`, `366-stock-submenu.png`, `366-bpdlm366-menu.png`, `366-bpdlm366-submenu.png` (full dom0 screen), `t366.sh`, `orwins.py` (lists the menu's override-redirect windows), `trace-*.txt`, `traces.md`.

## Not covered

A physical USB device with such a name (the name reaches dom0 the same way); the `DetachWithWidget` row (shown only for an attached device).
