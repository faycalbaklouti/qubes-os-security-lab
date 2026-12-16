# Facts: do device names or descriptions reach a shell or another interpreter? (#366 follow-up)

skills loaded: qubes-submission-council, qubes-description-quality, clear-human-communication (re-read 2026-12-16T18:36Z, Claude Opus 5.5)

## Why this sheet exists

On QubesOS/qubes-desktop-linux-manager#366 (`qui-devices: escape device names before Pango markup [bug:low]`):

- ben-grande, issue comment 7780867867 (16 Dec 18:09 UTC): asked for a stricter safe set than all printable ASCII, and said that "if things are passed to a shell, some symbols shouldn't be interpret differently also, so `&` should be sanitized also".
- marmarek, issue comment 7781186467 (16 Dec 18:21 UTC): "Excluding `<` and `>` from device descriptions globally is probably too far, those are valid characters to use there. Escaping when displaying them is IMO the correct approach."

So the open question is whether any Qubes code passes a device name or description to a shell or another interpreter. If one does, marmarek's principle says to fix it at that caller.

## Code searched (upstream default branch, shallow clones of 16 Dec 18:27 UTC)

The lab host's audited clones directory (/srv/qubes-lab/repos) was empty at 18:26 UTC, so fresh `--depth 1` clones were used:

| Repository | Commit |
|---|---|
| qubes-core-admin | fb2b66d8a11b8d11ded97decce978ce9b18c6f28 |
| qubes-core-admin-client | e0746d6fe3540e4f0e8d62556d931290aa7f1511 |
| qubes-desktop-linux-manager | 364dc8a94d3d22c4073ce9b1b4dc08d3e1d7e9f2 |
| qubes-app-linux-usb-proxy | 9d4e53d72a82f9a7f2f65bea5c2ec9037e78d6c2 |
| qubes-linux-utils | 3272160ced6ab83cdb43549c19b9e0c049f52e13 |
| qubes-app-linux-input-proxy | 6a517c4c7dff9b26edbb81d931d831a6ab0d1e9b |
| qubes-gui-daemon (microphone) | 4d8c2519ec7037d4cf7199404505418d343e401d |
| qubes-video-companion (webcam) | b9a06e94a758964304aa1cdee7e821c888cecc3b |
| qubes-manager | 55a87fe7ae5d91a0c8fa263dd2f06791cd19e06b |
| qubes-core-qrexec | af105736920a03d5ad1baa4c0406c67578404d20 |

Also searched: qubes-core-agent-linux, qubes-gui-agent-linux, qubes-core-admin-linux, qubes-mgmt-salt-dom0-virtual-machines, qubes-mgmt-salt-dom0-update, qubes-mgmt-salt-base, qubes-desktop-linux-common, qubes-desktop-linux-menu, qubes-core-admin-addon-whonix, qubes-app-u2f (all at `main`, 16 Dec).

Searches run (all clones, `--include='*.py'` unless noted, tests excluded):

1. `shell=True|os\.system\(|os\.popen\(|subprocess\.getoutput|subprocess\.getstatusoutput`
2. `qubes\.VMShell` and string `.run(...)` calls in device code
3. Non-Python files (shell, udev rules, scripts) that mention `ID_MODEL|ID_VENDOR|ID_SERIAL|ID_FS_LABEL|DEVNAME|/qubes-block-devices|/qubes-usb-devices|description`
4. `subprocess|run_service|Popen|check_output|notify|Notification|set_markup|markup` in the device extensions: `qubes/ext/block.py`, `qubes/ext/pci.py`, `qubes/ext/utils.py`, `qubes/device_protocol.py`, `qubes/devices.py`, `qubesusbproxy/core3ext.py`, `qubesguidaemon/mic.py`, `core3ext/qvc/__init__.py`
5. `qvm-device|qvm-usb|qvm-block|qvm-pci` in scripts (output parsed by another tool)
6. `log\.(warning|error|info|debug|exception)\(` with a description or name argument in the device extensions
7. `{{ ... desc... }}` in `.sls`, `.jinja`, `.xml` templates
8. `set_markup|markup|Notification|set_body` in `qui/devices/` and `qubes_config/global_config/`

## Results

### Shell: no caller

- Search 1 found nine hits: `qrexec/tools/qubes_policy_editor.py:151`, `qubesadmin/tools/qvm_notes.py:156` (the user's `$EDITOR`), `qubesadmin/tools/qvm_run.py:296` (the user's `--localcmd`), `qubesadmin/backup/restore.py:836,861`, `qubesmanager/backup.py:482` (`systemctl poweroff`), `vmupdate/agent/entrypoint.py:76`, `setup.py:30` (build), and one test. None of them handles device data.
- Attach and detach send the port id and the backend qube name to the qube's service, never the description:
  - USB: `qubesusbproxy/core3ext.py` 714-719 (`qubes.USBAttach`, stdin `"<backend> <port_id>"`) and 752-755 (`qubes.USBDetach`, stdin `"<port_id>"`). The port id passed `usb_device_re` first (core3ext.py 632-635). The receiving script `qubes-rpc/qubes.USBAttach` uses them quoted (lines 4-14).
  - PCI: `qubes/ext/pci.py` 516-519 (`qubes.DetachPciDevice`, stdin `00:<vm slot>`). `xl pci-list` runs from an argument list (502-503).
  - Webcam: `core3ext/qvc/__init__.py` lines 364-376 and 402-404 (port-derived argument only). Microphone: `qubesguidaemon/mic.py` 148, 183 (no device text).
- The udev scripts that produce the descriptions run in the qube that owns the device (`udev/udev-block-add-change` lines 8 and 190-195, `udev/udev-usb-add-change` lines 19 and 32-36 in qubes-linux-utils). They quote every value and hand it to `qubesdb-write`. Neither uses `eval` or `sh -c`.
- `qubes-input-trigger` (qubes-app-linux-input-proxy) uses list-form `subprocess.call` and `check_output` (lines 138, 158, 171-173) and passes no device name to a shell.
- Search 5: no script parses `qvm-device` output. Search 6: one log line, `qubes/ext/block.py:427`, logs the qube name only. Search 7: no Salt or libvirt template uses a description.
- Terminal output (`qvm-device` printing): both safe sets keep only printable ASCII (`qubes/ext/block.py` 111-112: `ascii_letters + digits + "()+,-.:=_/ "`; `qubesusbproxy/core3ext.py` 129-130: `ascii_letters + digits + punctuation + " "`), so no control character (and no terminal escape sequence) reaches a terminal.

### Other interpreters: two markup sinks outside #366, both in qubes-desktop-linux-manager

#366 escapes the device name at the three `set_markup()` calls in `qui/devices/actionable_widgets.py`. Two more places put the description into markup unescaped:

1. **qui-devices notifications.** `backend.Device.description` is the device's description as is (`qui/devices/backend.py` 241, 244, 266-268). It is formatted unescaped into the body of seven notifications: `qui/devices/backend.py` 359, 376, 390, 401, 415 and `qui/devices/device_widget.py` 335, 373. All go through `emit_notification` (`device_widget.py` 860-870), which calls `Gio.Notification.set_body(message)` (864). The same file's microphone notification (731-737) puts `<b>` into a body on purpose, so the widget expects body markup.
   - GLib sends the body unchanged to `org.freedesktop.Notifications` (`gio/gfdonotificationbackend.c` 403-410 at GLib `main`).
   - On bare-metal Qubes OS 4.3.2 (host boot_id 7824a2b8-eb42-41a8-83e8-a7c58072aefd, glib2-2.82.5-1.fc41, xfce4-notifyd-0.9.6-1.fc41, qubes-desktop-linux-manager-4.3.26-1.fc41) the dom0 notification server answers `GetCapabilities` with `['action-icons', 'actions', 'body', 'body-hyperlinks', 'body-markup', 'icon-static', 'x-canonical-private-icon-only']` and `GetServerInformation` with `('Xfce Notify Daemon', 'Xfce', '0.9.6', '1.2')`.
   - xfce4-notifyd 0.9.6 (`common/xfce-notify-common.c` 33-140, tag `xfce4-notifyd-0.9.6`, commit 31f96a6) parses the body with GMarkup. When it parses, `<b>`, `<i>`, `<u>` and `<a href="...">` are kept and other tags dropped. When it doesn't parse (a bare `&` such as "AT&T"), the whole body is escaped and shown as plain text.
   - So the name can't blank a notification. But a USB name containing `<b>`, `<i>`, `<u>` or `<a href=...>` (all printable ASCII, allowed by the USB proxy's safe set) shows as formatting or a hyperlink in a dom0 notification. Block names can't, since their safe set has no `<`, `>` or `&`.
   - Not observed on screen: three test notifications were sent through gdbus on that host under `/root/e2e/LOCK.display` (`Device <b>BOLD</b> is available.`, `Device AT&T Paradyne is available.`, `Device AT&amp;T Paradyne is available.`; replies `(uint32 29,)` to `(uint32 31,)`), but the full-screen captures (Gdk root window and `xfce4-screenshooter -f`) came out black, so the rendering claim rests on the source above. The screensaver timeout and DPMS were restored to their earlier values (SWAP.log lines of 18:31-18:34 UTC).
2. **Global Config, device attachments list.** `AssignmentWrapper.device_description()` (`qubes_config/global_config/device_attachments.py` 736-753) puts `self.device.long_name`, which is the device description (632), into `"<b>({}) {}</b> "`, and `update()` passes that to `self.dev_label.set_markup()` (869). A description with `&` (usb.ids has 175 non-comment lines with `&`, see `reply-ben/FACTS-366-ben.md`) makes `set_markup()` fail on this row as well. Not run on a live system.

Plain-text uses, which need nothing: `identity_description` goes to `set_text` (`device_attachments.py` 162, 453); qubes-manager uses `setText` (`qubesmanager/settings.py` 1568-1575).

## Answer and recommendation

- No Qubes code passes a device name or description to a shell, so ben's shell concern needs no change today. Attach and detach pass only validated port ids, and every subprocess call uses an argument list.
- Applying marmarek's principle (escape where it's displayed) leaves two display sinks that #366 doesn't cover, both in the same repository: the qui-devices notification bodies and the Global Config device-attachment rows. The fix belongs at those callers: `GLib.markup_escape_text()` on the description where it's formatted into the notification text and into `device_description()`.
- Per the orchestrator's note, no code and no PR before the maintainers agree. The reply tells them about these two places and asks whether they want them in #366 or in a separate PR.

## Models

- Code search, live capability check, xfce4-notifyd and GLib source reading, this sheet: Claude Opus 5.5 (this lane, transcript /srv/lanes/RESUBMIT-V3-desktop-linux-manager/out.jsonl).
