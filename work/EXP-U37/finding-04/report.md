# EXP-U37-04: securedrop-usb-attach passes composite USB devices to sd-devices

`securedrop-usb-attach` (dom0 user service) attaches a new USB device to sd-devices when any one of its interfaces is mass storage, and to sd-printers when any one is a printer. A composite device that also exposes a HID keyboard or a network interface is therefore attached as a whole. In sd-devices, the qube that writes exported submissions to the drive, an extra keyboard interface could inject keystrokes.

## Attacker and impact

- Attacker: a malicious USB device that the journalist plugs in (needs physical access or a supplied export drive).
- Not demonstrated: any keystroke reaching a process in sd-devices. Suggested tag `[bug:low]` (hardening).

## Evidence (live, nested lab u37, partial)

An emulated composite gadget (mass storage + HID boot keyboard, `dummy_hcd` and `libcomposite` inside sys-usb) enumerated in sys-usb and dom0 listed it as `sys-usb:2-1 USB_Storage: Linux Foundation Multifunction Composite Gadget`. The daemon then called attach for sd-devices, and the call failed only because sd-devices did not start within the slow nested lab (`poc/09-usb-composite-and-export.log`, journal at 21:43:58: `Device attach failed: ... qrexec connection timeout`).

In the later three-arm run (`poc/verify-finding-04.log`) the gadget did not enumerate in any arm (empty `qvm-usb list`), so neither the attach of the composite device nor the patched rejection was observed live.

The same log shows a reliability bug. When `qvm-start sd-devices` fails, the daemon still calls attach on the halted qube, and an attach exception was logged with a traceback.

## Patch (prototype, not verified)

`patch/04-usb-attach-reject-composite.patch` auto-attaches storage only when every interface is storage, printers only when every interface is printer, camera or other, and catches `QubesException` on attach. It has no unit test and was not verified live. It was written in this lane by Gemini 4 Neon and Claude Opus 5.5, not by Fable.

## Reporting

Hardening with an unverified fix: tracker-only.
