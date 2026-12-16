# Facts for the reply to ben-grande on QubesOS/qubes-desktop-linux-manager#366

skills loaded: qubes-description-quality, clear-human-communication 2026-12-16T17:40Z (Claude Opus 5.5)

## The question (issue comment 7778275094, 16 Dec 16:39 UTC)

> Should this be sanitized on core-admin before passing to clients? And I don't mean markup escape, I mean really replacing character outside safe set with underline.

## What the code does today (upstream `main`, shallow clones of 16 Dec)

Revisions: qubes-core-admin fb2b66d, qubes-app-linux-usb-proxy 9d4e53d, qubes-desktop-linux-manager 364dc8a, qubes-core-admin-client e0746d6, qubes-manager 55a87fe.

1. Block devices already work the way ben describes. `qubes/ext/block.py` lines 111-112 pass the qube's `desc` through `_sanitize` with the safe set `ascii_letters + digits + "()+,-.:=_/ "`, and `_sanitize` (lines 299-311) replaces every other character with `_`. `<`, `>`, `&` and quotes can't reach a client in a block device name.
2. USB devices use the same replace-with-`_` mechanism, but the safe set is all printable ASCII: `qubesusbproxy/core3ext.py` lines 128-131 set `safe_chars = ascii_letters + digits + punctuation + " "`, and `_sanitize` (lines 325-361) decodes `\xNN` escapes and then replaces characters outside that set with `_`. So `<`, `>`, `&`, `"` and `'` pass. The set applies to the qube-supplied manufacturer and name (lines 316-319), and to the vendor and product names looked up in dom0's `/usr/share/hwdata/usb.ids` (lines 311-315).
3. The admin API serialization accepts the same characters: `ALLOWED_CHARS_PARAM` is the key set plus `string.punctuation + " "` in `qubes/device_protocol.py` lines 74-77 and in qubes-core-admin-client `qubesadmin/device_protocol.py` lines 65-69.
4. qui-devices uses `description` as the device name (`qui/devices/backend.py` line 241). For USB, `DeviceInfo.description` (`qubes/device_protocol.py` lines 1053-1078) is built from the product or name and the vendor or manufacturer, so the usb.ids strings end up in the label. On `main` that name goes into `Gtk.Label.set_markup()` unescaped at `qui/devices/actionable_widgets.py` lines 534 and 600/606, and the parent into lines 548-549.
5. qubes-manager shows `dev.description` with `QListWidgetItem.setText()` (`qubesmanager/settings.py` lines 1568-1575), which is plain text. CLI tools print the string. Neither is a markup sink.

## Real hardware names

usb.ids version 2024.03.18 (the copy on our build host) has 175 non-comment lines with `&` (for example vendor 0467 "AT&T Paradyne", "Wireless Mouse & Keyboard", "PS/2 Keyboard, Mouse & Joystick Ports"), 49 with `"` ("LP1965 19\" Monitor Hub") and 7 with `<` or `>` ("HID->COM RS232 Adapter", "CPX Adapter >=HW10.09 [CP2102]"). pci.ids has 113 non-comment lines with `&`. A strict safe set without `&` would show "AT_T Paradyne".

## Pango check (Pango 1.52.1, PyGObject, on our build host)

`Pango.parse_markup()` rejects `"Wireless Mouse & Keyboard (Logitech, Inc.)"` and `"AT&T Paradyne"` with "Entity did not end with a semicolon; most likely you used an ampersand character without intending to start an entity". `GLib.markup_escape_text()` turns them into `Wireless Mouse &amp; Keyboard (Logitech, Inc.)` and `AT&amp;T Paradyne`, which parse. A `Gtk.Label.set_markup()` that fails to parse leaves the label empty. So on `main` a real USB device whose usb.ids name has `&` gets an empty row label in qui-devices, with no attacker involved. That last sentence follows from the parse failure; we didn't plug such a device into a live system.

## Answer and recommendation

- Sanitizing in core-admin (in practice in the USB proxy's `safe_chars`, since block already does it) can drop `<` and `>` for every client, and only 7 usb.ids lines use them. That's a reasonable extra defence, but it belongs in qubes-app-linux-usb-proxy and is a separate change.
- It can't replace the escaping in qui-devices. `&` is common in real vendor and product names, so a safe set either keeps `&` (and `set_markup()` still fails on it) or turns "AT&T" into "AT_T" for every user. The usb.ids names come from dom0 itself, not from the qube.
- Escaping with `GLib.markup_escape_text()` right before `set_markup()` is the usual GTK rule for any text inserted into markup, whatever its source, and the PR does exactly that at the three places.
- Recommendation: keep #366 as it is. If ben wants a tighter character set too, it is a USB-proxy change that drops `<` and `>` and keeps `&`, and it doesn't make the escaping unnecessary.

## Models for this reply

- Code reading, Pango check, facts: Claude Opus 5.5 (this lane).
- Reply text: prose_writer.py (model recorded in its output).
- Cut-only reply round: council.py critic (recorded in the round folder).
