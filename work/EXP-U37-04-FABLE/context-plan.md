# Context for the plan round (EXP-U37-04-FABLE)

This is a vendor security report and a fix proposal for the SecureDrop Workstation project. Reviewers judge the channel, the scope and the fix described in PLAN.md. No exploit code is involved.

## SECURITY.md of freedomofpress/securedrop-workstation (main, b7f8edbd55)

    # Reporting security issues

    ### Reporting a Vulnerability

    If you have found a vulnerability, please **DO NOT** file a public issue. Please send us your report privately either via:

    - Email to security@freedom.press (Optionally GPG-encrypted to [734F6E707434ECA6C007E1AE82BD6C9616DABB79](https://securedrop.org/documents/6/fpf-email.asc))

## Issue freedomofpress/securedrop-workstation#1481 (excerpts, fetched 15 Dec 2026)

Design discussion for moving USB auto-attach from udev rules in sys-usb into dom0 on Qubes 4.3.

    How would this affect the SecureDrop Workstation threat model?
    Current implementation:
    sys-usb can connect arbitrary devices to sd-devices
    A malicious device is auto-attached to sd-devices

    Simply Auto-attach
    Simply move udev logic out of sys-usb and into dom0 (using the Devices API). This would be qubes
    extension that listens to newly listed devices and if these match the desired interfaces (i.e. it's
    a printer or USB device), auto-attach it to sd-devices.

    Confirm-once, then auto-attach
    First time the device is attached, if it's either a printer ...
    Threat model implications: Adds some user-acknowledgement of new devices being plugged in.
    A malicious device can pretend to be one already trusted.

Issue #1317 (the feature exploration for the same move) lists "consider risks of device identity spoofing".

## files/securedrop-usb-attach.py on main (unchanged since 5dcd32f, release 1.9.1, advisory GHSA-mp93-xwqc-7rm5)

    def on_usb_added(backend: QubesVM, event: str, device: DeviceInfo) -> None:
        device_categories = {interface.category for interface in device.interfaces}

        # Filter out non-relevant devices
        for category, qube in device_attach_map.items():
            if category in device_categories:
                usb_attach(device, qube)
                return

        log.info("New USB device did not match criteria for auto-attachment")

    ...
    device_attach_map.update(
        {
            DeviceCategory.USB_Storage: app.domains["sd-devices"],
            DeviceCategory.Printer: app.domains["sd-printers"],
        }
    )

`usb_attach()` calls `frontend_domain.devices["usb"].attach(DeviceAssignment(device))`: Qubes attaches the whole USB device (every interface), not one interface.

## What was shown, by evidence tier

- Real SecureDrop Workstation install (`make dev-all`, `sd-devices` on the grsec workstation kernel), one model family: a USB device with a storage and a keyboard interface is attached whole to `sd-devices` with no prompt; the keyboard appears there as an input device and its key events arrive; `getty@tty1` is active and `user` has an empty password. With a prototype strict check in place (its log line: `New USB device did not match strict auto-attachment criteria (categories=['Keyboard', 'USB_Storage'])`), the same device stays in `sys-usb` and a plain storage device still attaches; restoring the stock script brings the attach back, and `rpm -V securedrop-workstation-dom0-config` is clean afterwards. The prototype was lab code by another model and is not part of the report. A second model family checked these logs.
- Hand-built template with the stock kernel, another model family: the same device logs in on tty1 as `user` and `sudo` gives uid 0 inside `sd-devices`.
- Not shown: anything beyond `sd-devices` (no effect on `sd-app`, `sd-gpg` or dom0).
