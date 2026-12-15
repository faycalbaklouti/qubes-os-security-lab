# PATCH-SPEC for EXP-U58-05 (for Claude Fable 5.2 writer)

Target repository: `freedomofpress/securedrop-client` (`main` head checked: `72630be6f5c6b82df7a14c21273e08b33e7db009`).
Target file: `workstation-config/mimeapps.list.sd-viewer` (or `workstation-config/securedrop-mime-handling.py`).

## Required fix

Remove `send-to-usb.desktop` as the handler for `application/x-sd-export` inside `sd-viewer` (for example via `[Removed Associations]` in `mimeapps.list.sd-viewer` or ensuring `securedrop-mime-handling.py` does not leave `send-to-usb.desktop` active outside `sd-devices`), while keeping `application/x-sd-export=send-to-usb.desktop` intact in `mimeapps.list.sd-devices`.
