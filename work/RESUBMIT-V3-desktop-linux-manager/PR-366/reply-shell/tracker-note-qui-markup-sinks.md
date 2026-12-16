# qubes-desktop-linux-manager: device descriptions in notification bodies and Global Config rows aren't escaped [bug:low]

Status: tracker note only. No code and no PR until the maintainers answer on QubesOS/qubes-desktop-linux-manager#366 (marmarek, 16 Dec 18:21 UTC: "Escaping when displaying them is IMO the correct approach").

## What breaks

#366 escapes device names at the three `set_markup()` calls of the devices widget menu. Two other places in the same repository still put the device description into markup as is:

1. The devices widget's notifications ("Attaching X to Y", "Device X is available.", and five more): `qui/devices/backend.py` 359, 376, 390, 401, 415 and `qui/devices/device_widget.py` 335, 373, all sent through `emit_notification` (`device_widget.py` 860-870, `Gio.Notification.set_body`). dom0's xfce4-notifyd 0.9.6 advertises `body-markup` and `body-hyperlinks` and keeps `<b>`, `<i>`, `<u>` and `<a href>` in a body that parses. From that source, a USB device name with those tags (the USB proxy allows all printable ASCII) would show as formatting or a link in a dom0 notification. On malformed markup (a bare `&`) the daemon falls back to plain text (`common/xfce-notify-common.c` 33-140 at tag xfce4-notifyd-0.9.6). Rendering not observed on screen.
2. Global Config, Device attachments list: `AssignmentWrapper.device_description()` (`qubes_config/global_config/device_attachments.py` 736-753) puts the description into `<b>...</b>` and `update()` passes it to `set_markup()` (869). A description with `&` (common in usb.ids vendor names, e.g. "AT&T Paradyne") fails to parse as Pango markup, and `set_markup()` then leaves that label empty (from the Pango check in reply-ben/FACTS-366-ben.md; not run in Global Config).

No security impact demonstrated: the effect is formatting, a link, or an empty label.

## Planned fix (option B of PLAN.md)

- `emit_notification`: `notification.set_body(GLib.markup_escape_text(message))`. None of its seven messages carries intended markup. The microphone notification builds its own body and keeps its `<b>`.
- `device_description()`: escape `long_name` (and the port and backend strings) with `GLib.markup_escape_text()` before formatting them into the `<b>` markup.
- Tests in `qui/tests/` and `qubes_config/tests/` with a name like `<b>x</b> & y`, in their own commit.

## Evidence

FACTS-366.md (lane RESUBMIT-V3-desktop-linux-manager, PR-366/), with the code citations at upstream `main` 364dc8a, the xfce4-notifyd 0.9.6 source lines, and the capability answer from a bare-metal Qubes OS 4.3.2 dom0. Rendering wasn't captured: the screenshots of that dom0 came out black.

Found and written by Claude Opus 5.5.
