# Planned Upstream PR Draft for `QubesOS/qubes-desktop-linux-manager` (Fixes `QubesOS/qubes-issues#10754`)

NOTE FOR ORCHESTRATOR / E2E PROOF LANE: Do not queue to `JQ/items/` until a live Qubes OS 4.3.2 dom0 E2E run captures full-screen root-window before/after screenshots of `qui-devices` showing a newly cloned disposable template appearing and attaching a USB/block device to a new disposable (per rule 6a and `@marmarta` on `#366`), and an Opus 5.5 prose/clarity judge reviews the final body.

Suggested PR title:
`qui-devices: track created and deleted disposable templates and internal flag [bug:mid]`

Suggested PR body:

Cloning or creating a disposable template while `qui-devices` is running doesn't add it to the device attachment menu until `qui-devices` is restarted (`QubesOS/qubes-issues#10754`). Deleting a disposable template that is still in use also removes it from the menu prematurely because `DevicesTray` listens to `domain-pre-delete` (which runs before `qubesd` aborts a refused deletion) instead of `domain-delete`.

This change updates `qui-devices` and `qubes-device-agent` across four related device-target paths:
- Subscribe `DevicesTray` to `domain-add` and `domain-delete` (instead of `domain-pre-delete`), and discard deleted qubes from `vms`, `dispvm_templates`, `active_usbvms`, `dormant_usbvms`, and per-device attachment/assignment sets.
- Fix the inverted `if not value:` check in `DevicesTray.update_internal_feature()` so preloaded disposables become attachable targets when `internal` is cleared and hide when `internal` is set.
- Compare `qui.devices.backend.Device` instances by `_full_id` (`devclass:port:device_id`) instead of `str(self)` so two identical devices on different ports don't compare equal.
- Preserve the `@dispvm:` prefix in `VMAndPortListModeler._entries[...]["api_name"]` in `qubes-device-agent`.

Fixes QubesOS/qubes-issues#10754

Tested in a Fedora container with `xvfb-run -a dbus-run-session -- pytest qubes_config/tests qui/tests` (`355 passed` plus 4 new regression tests in `test_exp_u14_03_qui_devices_dispvm.py`). Live dom0 full-screen GUI before/after test and screenshots to be attached by the E2E verification pass before opening.

Written with AI assistance.
