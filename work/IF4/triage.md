# Lane IF4 Triage — User-Reported Device Issues (2026-12-12)

Scope: USB (`qubes-app-linux-usb-proxy`, `sys-usb`), block devices, PCI passthrough, microphone/webcam attach, `qvm-device`/DeviceAPIv2 (`qubes-core-admin`, `qubes-core-admin-client`), and devices GUI (`qui-devices`, Global Config device assignments).

| Issue | Decision | Reason |
|---|---|---|
| `QubesOS/qubes-issues#11120` | **claimed / doable (Fix 1)** | Multiple auto-attach USB devices intermittently fail on VM boot with `usb-import: line 78: printf: write error: Device or resource busy`; concurrent `usb-import` calls race between `find_port` (`$DEVPATH/status`) and `attach` (`$DEVPATH/attach`). Unassigned, no open PR, zero overlap with `qubes-app-linux-usb-proxy` open PRs (#37, #50, #59, #65, #66). |
| `QubesOS/qubes-issues#10896` | **claimed / doable (Fix 2)** | Global Config Device Assignment renders unplugged device-ID rules identically (`unknown device` / blank) and `AttachmentDescriptionRow.validate()` compares rendered `device_description()` strings instead of assignment identity `(backend_domain, devclass, port_id, device_id)`, triggering false `Duplicate rules` errors when another rule is added/edited; `ProtocolError` fallback also leaves `device.device = None` (crashing `run_for_existing`). Unassigned, no open PR, zero overlap on `qubes-desktop-linux-manager`. |
| `QubesOS/qubes-issues#11339` | skip | Covered by our open PR `QubesOS/qubes-app-linux-usb-proxy#66` (explicitly excluded by brief). |
| `QubesOS/qubes-issues#11338` | skip | Covered by our open PR `QubesOS/qubes-video-companion#49` (`core3ext: handle malformed QubesDB parent and format data`). |
| `QubesOS/qubes-issues#11271` | obsolete / skip | Already fixed on `qubes-desktop-linux-manager` `main` (`5ee6fd9c`, dynamic device classes); pending R4.3 backport per @marmarek. |
| `QubesOS/qubes-issues#11212` | skip | Feature/API design change (`Backend does not expose block device size via DeviceAPIv2`); touches `DeviceInfo` protocol across multiple repos where `core-admin#840` is active. |
| `QubesOS/qubes-issues#11208` | skip | Labeled `pr submitted` (`qubes-ctap`). |
| `QubesOS/qubes-issues#11128` | skip | `frontend-dev` validation in `qubes/ext/block.py` (`pre_attachment_internal`) sits inside the exact lines rewritten by active open PR `QubesOS/qubes-core-admin#840`; skipped to avoid competing diff conflicts (lane cap is 2 fixes). |
| `QubesOS/qubes-issues#11112` | skip | `qubesdb.DisconnectedError` when reading `sys-usb` QubesDB during transient `qubesdb-daemon` disconnect; reporter could not reproduce after reboot. |
| `QubesOS/qubes-issues#11075` | being worked on / skip | Partition detach/re-attach QubesDB parent refresh is actively addressed by open PRs `QubesOS/qubes-linux-utils#143` (`udev: fix parent mapping and restore on detach`), `#144`, `qubes-core-admin#840`, and `qubes-desktop-linux-manager#310`. |
| `QubesOS/qubes-issues#11027` | skip | Reporter noted uncertain repro across USB block devices; overlaps active `qui-devices` partition/busy work (`#310`, `#333`/`#341`). |
| `QubesOS/qubes-issues#10916` | obsolete / skip | `RemoteVM` `AttributeError` in `qubes.ext.utils.device_list_change` and `qui` is already fixed on `qubes-core-admin` `main` (`if front_vm.klass == "RemoteVM": continue`) and `qubes-desktop-linux-manager` `main` (`00edd60`). |
| `QubesOS/qubes-issues#10902` | being worked on / skip | `DetachAndAttachWidget` / `AttachDisposableWidget` lines in `qui/devices/actionable_widgets.py` overlap `@marmarek`/`@piotrbartman`'s active open PR `qubes-desktop-linux-manager#341` (`#333`). |
| `QubesOS/qubes-issues#10829` | being worked on / skip | Covered by `@piotrbartman`'s active `device busy` PR series (`qubes-core-admin#840`, `qubes-linux-utils#144`, `qubes-desktop-linux-manager#333`). |
| `QubesOS/qubes-issues#10814` | being worked on / skip | Overlaps `qubes-linux-utils#143` and `qubes-desktop-linux-manager#310`. |
| `QubesOS/qubes-issues#10812` | obsolete / skip | `ProtocolError: No devices matches to assignment` on missing PCI devices was fixed on `main` (`qubes-core-admin#929` and `DeviceAssignment.device` returning `UnknownDevice`). |
| `QubesOS/qubes-issues#10790` | being worked on / skip | Missing parent disk `sda` while `sda1`/`sda2` are shown is covered by open PR `qubes-linux-utils#143`. |
| `QubesOS/qubes-issues#10754` | obsolete / skip | Stale `qui-devices` startup state before events connection opens was fixed on `qubes-desktop-linux-manager` `main` (`fd020bc`). |
| `QubesOS/qubes-issues#10741` | being worked on / skip | Overlaps `DemiMarie`'s open PR `qubes-core-admin#447` (`Disallow persistent attachment of block devices`) and `#11075`/`qubes-linux-utils#143`. |
| `QubesOS/qubes-issues#10731` | being worked on / skip | Covered by open PRs `qubes-linux-utils#143` and `qubes-desktop-linux-manager#310`. |
| `QubesOS/qubes-issues#9888` | doable (not taken, cap 2) | `qvm-usb attach dom0` returns early in `on_device_attach_usb` (`vm.qid == 0`) without raising, firing `device-attach:usb` and desynchronizing `qui-devices`; held due to 2-fix lane cap and to avoid stacking a second PR on `qubes-app-linux-usb-proxy` alongside `#65`, `#66`, and Fix 1. |
| `QubesOS/qubes-issues#9793` | obsolete / skip | Missing qubes at `qui-devices` startup due to race with events connection was fixed on `qubes-desktop-linux-manager` `main` (`fd020bc`). |
