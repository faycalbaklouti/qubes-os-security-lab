# qubes-desktop-linux-manager#366: with the PR, a USB device name no longer restyles the devices menu

The devices tray menu in dom0 rendered USB device names as markup, letting the qube that supplies a device restyle the menu through its name. With the official 4.3.26 RPM, a USB device from the test qube showed the words "FAKE DOM0" in large red bold letters, in the menu row and in the submenu header. With the PR the same name is shown as literal text. Both builds ran on bare-metal Qubes OS 4.3.2. The raw output is in [`t366.log`](t366.log).

Pull request: [QubesOS/qubes-desktop-linux-manager#366](https://github.com/QubesOS/qubes-desktop-linux-manager/pull/366), open on 18 December 2026. It closes [QubesOS/qubes-issues#11384](https://github.com/QubesOS/qubes-issues/issues/11384). This page covers the menu change at head `cc17bfb885d1`. The pull request now has head `950cf747`, with four commits. Two more commits were added on 16 December to escape device descriptions in the notifications of the devices widget as well. The later records:

- [QubesOS__qubes-desktop-linux-manager__366-r2](../QubesOS__qubes-desktop-linux-manager__366-r2/README.md): the live menu run.
- [QubesOS__qubes-desktop-linux-manager__366-r3](../QubesOS__qubes-desktop-linux-manager__366-r3/README.md): CI.
- [QubesOS__qubes-desktop-linux-manager__366-r4](../QubesOS__qubes-desktop-linux-manager__366-r4/README.md): the notifications.

## Result

The device is `1-9` of the test qube, and its name is `<span foreground="red" size="xx-large"><b>FAKE DOM0</b></span> &amp; "USB" SER123`.

| | official `4.3.26-1` RPM | `4.3.26` + PR RPM |
|---|---|---|
| menu row | large red bold "FAKE DOM0" | the tags as text |
| submenu header | large red bold "FAKE DOM0" | the name as text, tags included |
| other rows, for block devices and the mic, and the qubes in the submenu | normal | normal |

The menu rows are in `366-stock-menu.png` and `366-bpdlm366-menu.png`, and the submenu headers in `366-stock-submenu.png` and `366-bpdlm366-submenu.png`. With the PR, the open submenu covers part of the USB row (`366-bpdlm366-submenu.png`).

The menu with the official 4.3.26-1 RPM: the USB row and the submenu header show "FAKE DOM0" in large red bold letters.

![Official 4.3.26-1: the device name is rendered as large red bold text](366-stock-submenu.png)

With the PR, both the row and submenu header show the tags as text.

![With the PR: the device name is shown as literal text](366-bpdlm366-submenu.png)

Device rows from other test qubes on the same host appear in the menu.

## How the test was run

- Root in a throwaway test qube wrote the device entry into its own QubesDB (`/qubes-usb-devices/1-9/desc`, `usb-ver`, `interfaces`), which is where the USB proxy in a USB qube publishes its devices. dom0's `qvm-device usb list` shows the name unchanged (first lines of `t366.log`). The device was not attached anywhere.
- For each build the user's `qubes-widget@qui-devices.service` was restarted, the tray icon clicked with `xdotool`, the USB row hovered to open its submenu, and the full dom0 screen captured.
- The `qubes-desktop-linux-manager` RPMs were built from `rpm_spec/qubes-desktop-linux-manager.spec.in` in a Fedora 41 container ([`rpmb.sh`](rpmb.sh)). The PR was backported to `v4.3.26` as commit `ef2a822e`, because a dom0 package built from `main` doesn't install on 4.3. At the end the official RPM was restored (header SHA-256 match, `rpm -V` clean) and the widget restarted.

## Environment

- Bare-metal Qubes OS 4.3.2, Xen 4.19.6, dom0 kernel `6.18.64-1.qubes.fc41`.
- KSM is off in this dom0, and no result here is a timing or memory figure.

## Not covered

- A physical USB device with such a name. The name reaches dom0 the same way.
- The `DetachWithWidget` row, which is shown only for an attached device.

## Files

- [`t366.log`](t366.log): the whole run with both builds.
- [`366-stock-menu.png`](366-stock-menu.png), [`366-stock-submenu.png`](366-stock-submenu.png), [`366-bpdlm366-menu.png`](366-bpdlm366-menu.png) and [`366-bpdlm366-submenu.png`](366-bpdlm366-submenu.png): the full dom0 screen with the menu, then with the submenu open.
- [`t366.sh`](t366.sh), [`orwins.py`](orwins.py) (lists the menu's override-redirect windows) and [`rpmb.sh`](rpmb.sh): the test scripts and the RPM build.
- [`trace-1-before.txt`](trace-1-before.txt), [`trace-2-after.txt`](trace-2-after.txt), [`traces.md`](traces.md) and [`tested-paragraph.md`](tested-paragraph.md): the traces as files and in folded blocks, and the summary written for the pull request.

Models used: tests by Claude Opus 5.5, page text by Claude Opus 5.5, text review by GPT 6.3 Astra.

Written with AI assistance.
