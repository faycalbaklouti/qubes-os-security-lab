# EXP-U58-05: sd-viewer leaves application/x-sd-export bound to send-to-usb.desktop

In `sd-viewer-debian-13`, `securedrop-export` is installed because `sd-devices-dvm` shares the same template. That package registers `application/x-sd-export` (`*.sd-export`) with `send-to-usb.desktop` (`/usr/bin/send-to-usb`). Because `workstation-config/mimeapps.list.sd-viewer` does not override `application/x-sd-export`, opening a source submission named `*.sd-export` from `sd-app` in an `sd-viewer` disposable resolves to `send-to-usb.desktop` rather than a benign viewer or refusal.

## Live verification

Tested in nested lab `u58` (`dom0` `boot_id` `0d7a7263-cea7-42e8-817b-716e9a0669dd`, KSM on at L0, KSM off in dom0, `securedrop-workstation-config=1.9.0~alpha.dev20261214061615+trixie`, `securedrop-export=1.9.0~alpha.dev20261214061615+trixie`, `poc/01b-viewer-file-isolation.log`):

Inside running `sd-viewer` disposable `disp7379`:

```
$ xdg-mime query default application/x-sd-export
send-to-usb.desktop
```

## Threat model and priority

Proposed tag: `[bug:low]`.

An `sd-viewer` disposable is already the isolated, networkless, USB-less viewer boundary designed to hold untrusted submissions, so invoking `send-to-usb` inside `sd-viewer` does not cross a Qubes trust boundary. It is a defense-in-depth MIME-handling cleanup related to upstream `freedomofpress/securedrop-workstation#842`.

## Duplicates and routing

Related to open tracking issue `freedomofpress/securedrop-workstation#842` ("Treat file types consistently across all components"). Tracker-only note with `PATCH-SPEC.md`.
