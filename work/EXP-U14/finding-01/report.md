# EXP-U14-01: Global Config Device Attachments merges `ask-to-attach` and `auto-attach` rules, silently upgrading `ask-to-attach` qubes to unprompted `auto-attach` and failing to clear `read-only`

Opening and saving a device rule in Qubes Global Config -> Device Attachments silently merges `ask-to-attach` and `auto-attach` assignments for the same device into a single row and overwrites every listed qube with `AssignmentWrapper.mode` (from `assignments[0].mode`), upgrading `ask-to-attach` qubes to unprompted `auto-attach`. Unchecking `read-only` on a block device rule in the same dialog also fails to delete `options["read-only"]` before reassigning.

## Affected Component & Versions

| Field | Value |
|---|---|
| Repository | `QubesOS/qubes-desktop-linux-manager` |
| `main` SHA | `364dc8a94d3d22c4073ce9b1b4dc08d3e1d7e9f2` |
| `release4.3` SHA | `abed786495fbef3cb4471bd33cb496847d35233f` (`v4.3.26`) |
| Shipped R4.3.2 package | `qubes-desktop-linux-manager-4.3.26-1.fc41.noarch` (`logs/dom0-r4.3.2-packages.txt`) |
| Upstream disposition | `tracker-only (code analysis, no user report)` |

## Root Cause

1. `AttachmentHandler.assignment_id()` (`qubes_config/global_config/device_attachments.py:954-961`) groups existing assignments using only `(device_assignment.device_id, device_assignment.port_id, str(device_assignment.options))`, omitting `mode`, `backend_domain`, and `devclass` (and relying on dict insertion order via `str(options)`).
   - Because `DevAttachmentHandler._filter_auto()` (`:1032`) accepts both `AssignmentMode.ASK` and `AssignmentMode.AUTO`, if a device is assigned `auto-attach` to `vm-a` and `ask-to-attach` to `vm-b` (via `qvm-device` or `qui-devices`), both collapse into one `AssignmentWrapper` whose `self.mode` is taken exclusively from `assignments[0].mode` (`:684`). Editing that row and clicking OK/Save reassigns all frontends with `self.mode` (`:786`), silently upgrading `vm-b` from `ask-to-attach` to unprompted `auto-attach`.
   - Port-only rules (`device_id="*"`, `port_id="2-23"`) across two distinct USB backends (for example `sys-usb` and `sys-usb-2`) also collide on `("*", "2-23", "{}")`, overwriting the second backend's port rule onto `assignments[0].backend_domain` (`:784`).
2. `AssignmentWrapper.save()` (`device_attachments.py:769-778`) copies `self.assignments[0].options.copy()` and deletes `"no-strict-reset"` and `"permissive"` before checking `self.no_strict_reset` / `self.permissive`, but omits `"read-only"`. Once `read-only=True` is set on a block rule, unchecking `read-only` leaves `_read-only='True'` set permanently.
3. `AttachmentDescriptionRow.update()` (`device_attachments.py:846-847`) unconditionally sets `self.valid = True`, and `DevicePolicyHandler.edit_rule()` (`qubes_config/global_config/device_widgets.py:277-280`) runs on `row-activated` (double-click) without checking `current_row.valid` (unlike `enable_buttons()` at `:270`), allowing double-click editing of `AdminVM` (`dom0`) or `*:*` rows that `enable_buttons()` marks non-editable.
4. `DeviceEditDialog.initialize_model()` (`device_widgets.py:94-96`) keys `dev_list` solely by `dw.device_id`, dropping earlier ports when two identical USB or PCI devices share the same `vendor:product::interface` `device_id` on different ports.
5. `DevicePolicyHandler.save()` (`device_widgets.py:299-305`) executes `row.save()` on `rule_list` before `row.remove_self()` on `removed_rows`, so deleting a rule and adding a replacement rule for the same `(device, qube)` in one session immediately unassigns the newly saved assignment.

## Threat-Model Placement

Requires a dom0 user opening Global Config -> Device Attachments and editing/saving an affected rule. No untrusted guest triggers this autonomously, so this is outside the QSB bar (non-QSB admin-UI device-policy fail-open and state-loss bug, severity `LOW`, marked `tracker-only` per the `qubes-devel` steer).

## Verification

Reproduced in the Fedora `expu14-ci` GTK3/Xvfb test container against `qubes-desktop-linux-manager` `main` (`364dc8a94d3d22c4073ce9b1b4dc08d3e1d7e9f2`):

- Reproducer: `finding-01/poc/test_exp_u14_01_device_attachments.py`
- Pre-fix output (`finding-01/poc/pre-fix.log`): 5 failed (`rc=1`)
- Post-fix output (`finding-01/poc/post-fix.log`): 40 passed (`rc=0`, 5 new regression tests + all 35 upstream `qubes_config/tests/test_device_attachments.py` tests)
- Patch: `finding-01/patch/0001-global_config-separate-device-attachment-modes-backe.patch` (`git apply --check` clean on both `main` and `origin/release4.3`)
