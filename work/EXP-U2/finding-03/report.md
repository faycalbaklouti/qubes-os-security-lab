# EXP-U2-03: `AssignmentMode.REQUIRED` Block Device Assignments Bypass Read-Only Backend Enforcement, Exclusive-Attach Checks, and Option Validation

## Summary

Assigning a block device with `--required` (`AssignmentMode.REQUIRED`, or `qvm-block attach --persistent`) bypasses `BlockDeviceExtension.pre_attachment_internal()`. At VM startup, `templates/libvirt/xen.xml` attaches required block devices directly without enforcing backend read-only mode (`device.mode == "r"`), without checking whether the block device is already attached to another running qube (`DeviceAlreadyAttached`), without validating block options at assign time, and without recording the attachment in `devices_cache`.

## Environment & Affected Versions

- Shipped Qubes OS 4.3.2 (`perf3bm`): `qubes-core-dom0-4.3.53-1.fc41.noarch` (`qubes-core-admin` `release4.3` `271eeb6a`)
- Upstream `main`: `qubes-core-admin` `afb19463`
- Configuration: Qubes with persistent `--required` block device assignments (`qvm-block assign --required` / `qvm-device block attach -p`) or delegated `admin.vm.device.block.Assign` callers.

## Root Cause & Impact

- `BlockDeviceExtension` (`qubes/ext/block.py`) only runs `pre_attachment_internal()` inside `on_device_pre_attached_block` (`device-pre-attach:block`).
- `on_domain_start()` (`qubes/ext/block.py:615`) skips `if assignment.required: continue`, because `templates/libvirt/xen.xml:163-168` directly includes `templates/libvirt/devices/block.xml` during `_update_libvirt_domain()`:
  1. **Backend read-only (`device.mode == "r"`) bypass:** `block.xml:14` only checks `options.get('read-only', 'no') == 'yes'`. If a read-only block device (`/qubes-block-devices/<port>/mode` = `r`) is assigned `--required` without an explicit `read-only=yes` option, `<readonly />` is omitted from the rendered libvirt `<disk>` XML.
  2. **Simultaneous dual-VM read-write attachment:** `QubesVM.start()` (`qubes/vm/qubesvm.py:1447-1460`) only checks `not isinstance(device, UnknownDevice)` and never checks `device.attachment`. If `sys-usb:sda` is already attached read-write to `vm1`, starting `vm2` attaches the same block device read-write to `vm2` simultaneously instead of raising `DeviceAlreadyAttached`.
  3. **Missing `device-pre-assign:block` option validation and `devices_cache` tracking:** Invalid `frontend-dev`, `devtype`, or `read-only` options are stored unvalidated in `qubes.xml`, and `self.devices_cache` is not updated when `vm2` spawns with a required block device.

## Fix

- `templates/libvirt/devices/block.xml`: emit `<readonly />` whenever `options.get('read-only', 'no') == 'yes' or device.mode == 'r'`.
- `qubes/ext/block.py`: validate options in `on_device_pre_assign_block` (`device-pre-assign:block`, defaulting `read-only="yes"` and rejecting `read-only="no"` when `device.mode == "r"`), and enforce option validity, read-only compatibility, exclusive attachment (`DeviceAlreadyAttached`), and `devices_cache` registration in `on_domain_pre_spawn` (`domain-pre-spawn`).

## Verification (Evidence Tier: Unit/Harness With Real Jinja2 Libvirt Templates & `BlockDeviceExtension`)

- `poc/verify_finding_03.py`: pre-fix `FAILED (failures=3)` (`poc/output-before.txt`) -> post-fix `Ran 3 tests in 0.011s - OK` (`poc/output-after.txt`).
