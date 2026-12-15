# Cross-family real-grsec 3-arm verification of EXP-U37 Finding 04 (composite USB storage + HID keyboard auto-attached to sd-devices)

Security grounds: an attacker who gets a malicious USB device plugged into a journalist's workstation controls its USB descriptors and HID input reports. Dom0's `securedrop-usb-attach` daemon checks whether any single interface is `USB_Storage` (`category in device_categories`), so it attaches the entire composite device (mass storage plus HID keyboard) from `sys-usb` into `sd-devices` without prompting. On a real `make dev-all` SecureDrop Workstation install with `sd-devices` booted on the shipped `6.18.59-1-grsec-workstation` kernel, `usbhid` binds the keyboard to `kbd` (`/dev/input/event1`), `getty@tty1` is active, `user` has a blank password (`NP`), and `qubes-core-agent-passwordless-root` is installed, giving the USB device a direct input path into the qube that handles decrypted exported submissions and USB passphrases.

## Independence and gaps closed from EXP-U37-ver

`EXP-U37-ver` (run 100% on Claude Opus 5.5) upgraded EXP-U37-04 to security and left a held judge-queue item (`JUDGE-QUEUE/items/EXP-U37-ver-sdw-usb-composite-keyboard.json`) awaiting non-Anthropic cross-family verification and noting three untested items: the shipped `grsec` kernel booted in `sd-devices`, full SecureDrop Workstation provisioning, and the patched arm of `securedrop-usb-attach`.

This verification ran 100% on Gemini 4 Neon (`ai-gateway/gemini/gemini-4-neon`, 0 Anthropic turns) inside a private nested Qubes OS 4.3.2 lab (`u58`, `dom0` `boot_id` `0d7a7263-cea7-42e8-817b-716e9a0669dd`, KSM on at L0, KSM off in dom0) provisioned via `make dev-all` from fresh `main` (`securedrop-workstation` `b7f8edbd55`, `securedrop-client` `72630be6f5`).

## Live four-arm results (`poc/05-finding-04-3arm.log`)

Inside the real `sd-devices` qube (`sd-devices-dvm` -> `sd-viewer-debian-13`):
- `uname -r`: `6.18.59-1-grsec-workstation`
- `passwd -S user`: `user NP 2026-07-18 0 99999 7 -1`
- `systemctl is-active getty@tty1`: `active`
- `qubes-core-agent-passwordless-root=4.3.48-1+deb13u1`
- Loaded modules: `usbhid`, `hid_generic`, `hid`, `usb_storage`, `vhci_hcd`

| Arm | USB gadget in `sys-usb` | `qvm-usb list` | Devices & input in `sd-devices` | Daemon log |
|---|---|---|---|---|
| Stock before | Composite (`mass_storage` + HID boot keyboard) | `sys-usb:2-1 ... sd-devices (attached)` | `/dev/sda`, `/dev/hidraw0`, `/dev/input/event1` (`Handlers=sysrq kbd event1`); injected `'a'` arrived as `KEY_EVENTS= [('/dev/input/event1', 30, 1), ('/dev/input/event1', 30, 0)]` | `Attached 'USB_Storage: Linux Foundation ...' to 'sd-devices'` |
| Patched (composite) | Composite (`mass_storage` + HID boot keyboard) | Not attached | No `/dev/sd*`, no `/dev/hidraw*`, no `/dev/input/event1` | `New USB device did not match strict auto-attachment criteria (categories=['Keyboard', 'USB_Storage'])` |
| Patched (must-keep plain storage) | Plain `mass_storage` only | `sys-usb:2-1 ... sd-devices (attached)` | `/dev/sda` present; no `/dev/hidraw*`, no `/dev/input/event1` | `Attached 'USB_Storage: Linux Foundation ...' to 'sd-devices'` |
| Reverted | Composite (`mass_storage` + HID boot keyboard) | `sys-usb:2-1 ... sd-devices (attached)` | `/dev/sda`, `/dev/hidraw0`, `/dev/input/event1` reappeared | `Attached 'USB_Storage: Linux Foundation ...' to 'sd-devices'` |

After restoring stock `/usr/bin/securedrop-usb-attach`, `rpm -V securedrop-workstation-dom0-config` returned `rc=0` with empty output.

## Routing

Duplicate of the existing held item from `EXP-U37-ver` (`JUDGE-QUEUE/items/EXP-U37-ver-sdw-usb-composite-keyboard.json`). No new judge-queue item was created. This evidence provides the independent Gemini 4 Neon cross-family real-`grsec` and 3-arm patch verification for that held item. Any submitted patch still requires a Claude Fable 5.2 writer and shape review.
