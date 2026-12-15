# EXP-U14-03: `qui-devices` misses `domain-add`/`domain-delete` for disposable templates (`qubes-issues#10754`), inverts `update_internal_feature()`, equates distinct ports in `Device.__eq__`, and strips `@dispvm:` in `qubes-device-agent`

Cloning or creating a disposable template while `qui-devices` is running never adds it to the `qui-devices` attachment menu (`QubesOS/qubes-issues#10754`), while a refused deletion (`domain-pre-delete` aborted by `QubesVMInUseError`) prematurely evicts an in-use disposable template from the tray. In the same widget stack, `update_internal_feature()` has an inverted boolean check (`if not value:`) that hides preloaded disposables when they transition from internal (`internal=1`) to active user disposables (`internal` deleted), `backend.Device.__eq__` compares `str(self)` instead of `_full_id` (colliding identical USB models on different ports, related to `QubesOS/qubes-issues#10181`), and `qubes-device-agent` stores `vm_name` instead of `@dispvm:<name>` in `api_name`.

## Affected Component & Versions

| Field | Value |
|---|---|
| Repository | `QubesOS/qubes-desktop-linux-manager` |
| `main` SHA | `364dc8a94d3d22c4073ce9b1b4dc08d3e1d7e9f2` |
| `release4.3` SHA | `abed786495fbef3cb4471bd33cb496847d35233f` (`v4.3.26`) |
| Shipped R4.3.2 package | `qubes-desktop-linux-manager-4.3.26-1.fc41.noarch` (`logs/dom0-r4.3.2-packages.txt`) |
| Existing user issues | `QubesOS/qubes-issues#10754` (open, unassigned, no linked PR), `QubesOS/qubes-issues#10181` |
| Upstream disposition | `existing-issue (https://github.com/QubesOS/qubes-issues/issues/10754, https://github.com/QubesOS/qubes-issues/issues/10181)` |

## Root Cause

1. Missing `domain-add` and premature `domain-pre-delete` in `DevicesTray` (`qui/devices/device_widget.py:152-175, 465-478`):
   - `DevicesTray.initialize_dispatcher()` never registers `"domain-add"`. When a user clones or creates a disposable template (`qvm-clone default-dvm custom-dvm` or `qvm-create --property template_for_dispvms=True`), `qubesd` sets `template_for_dispvms` during creation before `QubesMgmtEventsDispatcher.on_domain_add` attaches `vm.add_handler("*", ...)` (`qubes/api/admin.py:96-98`), and emits `"domain-add"` rather than `"property-set:template_for_dispvms"`. `qui-devices` therefore never shows the new disposable template until restarted (`QubesOS/qubes-issues#10754`).
   - Line 155 hooks `"domain-pre-delete"` instead of `"domain-delete"`. In `qubes/app.py:863, 1954`, `"domain-pre-delete"` runs before `on_domain_pre_deleted` checks whether the domain is still referenced (`QubesVMInUseError`), and before `qubesadmin.events.EventsDispatcher.handle()` (`qubesadmin/events/__init__.py:271`) invalidates `app.domains` cache (which happens only on `domain-add` and `domain-delete`). If deletion of an in-use disposable template is refused, `remove_domain_item()` has already removed it from `self.dispvm_templates`. Furthermore, `remove_domain_item()` fails to remove deleted qubes from `self.vms`, `self.active_usbvms`, `dev.attachments`, and `dev.assignments`.
2. Inverted boolean in `DevicesTray.update_internal_feature()` (`qui/devices/device_widget.py:554-573`):
   - Line 560 checks `if not value: self.vms.discard(wrapped_vm); self.dispvm_templates.discard(wrapped_vm); return`.
   - In Qubes R4.3 preloaded disposables, a preloaded qube starts with `features["internal"] = "1"` (hidden) and becomes a normal user disposable when `domain-feature-delete:internal` fires (`value=None`, `oldvalue="1"`). Because of `if not value:`, deleting `internal` discards the disposable instead of adding it to `self.vms`, whereas setting `internal="1"` (`value="1"`) falls through and adds the internal qube to `self.vms` / `self.dispvm_templates`!
3. `backend.Device.__eq__()` (`qui/devices/backend.py:249-250`):
   - Compares `str(self) == str(other)` (`self._dev_name`, the human-readable vendor/product string without backend or port), even though `Device.__hash__()` hashes the underlying `(backend, port_id, devclass)` `DeviceInfo` and `self._full_id` holds `devclass:backend:port:device_id`. Two identical USB drives or YubiKeys on `sys-usb:1-1` and `sys-usb:1-2` compare `d1 == d2` (`True`), causing `list.remove(dev)` (`device_widget.py:499-500`) or equality lookups to hit the wrong physical port.
4. `VMAndPortListModeler.__init__()` (`qui/tools/qubes_device_agent.py:72-86`):
   - Strips `"@dispvm:"` into `vm_name` for icon lookup (`:74-75`) and then stores `"api_name": vm_name` (`:82`) instead of `"api_name": name`, losing the `@dispvm:` prefix so selecting a disposable target in the `qubes.DeviceAttach` prompt returns the template's name (`default-dvm`) rather than `@dispvm:default-dvm`.

## Threat-Model Placement

Functional and device-target accuracy defects in `qui-devices` and `qubes-device-agent` affecting standard Qubes OS R4.3 disposable-template device workflows (`QubesOS/qubes-issues#10754`, `#10181`). Non-QSB (`LOW`/`[bug:mid]`), eligible for upstream submission under the `qubes-devel` steer (`existing-issue`) after the orchestrator's live dom0 full-screen GUI screenshot E2E lane (`planned-pr-10754.md`).

## Verification

Reproduced in the Fedora `expu14-ci` GTK3/Xvfb test container against `qubes-desktop-linux-manager` `main` (`364dc8a94d3d22c4073ce9b1b4dc08d3e1d7e9f2`):

- Reproducer: `finding-03/poc/test_exp_u14_03_qui_devices_dispvm.py`
- Pre-fix output (`finding-03/poc/pre-fix.log`): 4 failed (`rc=1`)
- Post-fix output (`finding-03/poc/post-fix.log`): 24 passed (`rc=0`, 4 new regression tests + all 20 upstream `qui/tests/test_devices.py`, `test_device_widget.py`, and `test_device_input_warning.py` tests; full repo suite `355 passed` in `logs/dlm-full-suite-post.log`)
- Patches: `finding-03/patch/0001-qui-devices-fix-disposable-template-lifecycle-intern.patch` (`main`) and `finding-03/patch/0001-qui-devices-fix-disposable-template-lifecycle-intern-release4.3.patch` (`origin/release4.3`), both `git apply --check` clean
