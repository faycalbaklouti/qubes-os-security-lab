# EXP-U2-01: Untrusted QubesDB USB `interfaces` Causes `qubesd` Cross-VM Startup DoS, Category Spoofing, and `devices_denied` Bypass

## Summary

A compromised `sys-usb` writing malformed, overlong, or uppercase hex tokens to `/qubes-usb-devices/<port>/interfaces` in its own QubesDB triggers an unhandled `ProtocolError` inside `qubesd` (aborting USB hotplug state updates, breaking `admin.vm.device.usb.Available`, and killing any starting qube that has a wildcard-port persistent USB assignment), or bypasses `DeviceCategory` classification and `devices_denied` manual-attach guards.

## Environment & Affected Versions

- Shipped Qubes OS 4.3.2 (`perf3bm`, `boot_id: ef0697c8-6fe4-404b-a5cb-a2e10a927de9`):
  - `qubes-usb-proxy-dom0-4.3.6-1.fc41.noarch` (`qubes-app-linux-usb-proxy` `release4.3` `ae8b603`)
  - `qubes-core-dom0-4.3.53-1.fc41.noarch` (`qubes-core-admin` `release4.3` `271eeb6a`)
  - `qubes-core-admin-client-4.3.36-1.fc41.noarch` (`qubes-core-admin-client` `release4.3` `57a4b6c`)
- Upstream `main` (checked 12 Dec 2026):
  - `qubes-app-linux-usb-proxy` `4591e95`
  - `qubes-core-admin` `afb19463`
  - `qubes-core-admin-client` `5b0fa85`
- Configuration: Default Qubes OS 4.3.2 installation with `sys-usb` (`qubesd` watches `/qubes-usb-devices` on every running VM).
- Duplicate check: Not covered by `p5-ipc-userspace/qubes-app-linux-usb-proxy-main.patch` (which only handled delimiter-only `b":::"`).

## Root Cause & Cross-Boundary Impact

1. **Unhandled `ProtocolError` in `qubesd` and Cross-VM Startup Kill (`qubesusbproxy/core3ext.py:244-261`):**
   `USBDevice._load_interfaces_from_qubesdb()` calls `self._sanitize(ifc, safe_chars=string.hexdigits)` on each `:`-delimited token from `/qubes-usb-devices/<port>/interfaces`. `_sanitize()` replaces any byte outside `string.hexdigits` with `"_"`, which `DeviceInterface(..., devclass="usb")` (`qubes/device_protocol.py:758`) immediately rejects with `ProtocolError("Invalid characters in interface encoding")`.
   - In `USBDeviceExtension.on_qdb_change` (`core3ext.py:630` -> `qubes/ext/utils.py:69`), firing `device-added:usb` evaluates `str(device)` -> `device.device_id` -> `device.interfaces`, raising `ProtocolError` before `ext.devices_cache` is updated or legitimate devices auto-attach.
   - In `admin.vm.device.usb.Available` (`qubes/api/admin.py:1433`), listing USB devices fails with `ProtocolError` for `qvm-usb`, `qui-devices`, and Global Config.
   - In `QubesVM.start()` (`qubes/vm/qubesvm.py:1578-1598`), any qube with a wildcard-port persistent USB assignment (`sys-usb:*:<device_id>`, the standard assignment format created by Global Config) runs `USBDeviceExtension.on_domain_start` -> `_auto_attach_devices()`, which inspects `dev.device_id` across all `sys-usb` ports, hits `ProtocolError`, and enters `QubesVM.start()`'s error handler (`await self.kill()`), killing the newly booted victim qube.

2. **Uppercase Hex Category Spoofing and `devices_denied` Bypass (`qubes/device_protocol.py:717-787, 915-935`):**
   `DeviceInterface.__init__()` accepts uppercase `A-F` (`string.hexdigits`) without normalizing to lowercase, whereas `DeviceCategory` patterns (`ue0****`, `u0e****`, `u0b****`), `/usr/share/hwdata/usb.ids`, and `DeviceInterface.matches()` compare case-sensitively. Uppercase tokens such as `E00101` (wireless/Bluetooth/RNDIS network) or `0E0100` (camera) fall back to `DeviceCategory.Other` in `qui-devices` and return `False` in `pattern.matches(devint)` in both `qui/devices/backend.py:413` and `qubes/ext/admin.py:229`.

3. **Overlong Hex Token (>6 Digits) Length Mismatch (`qubes/device_protocol.py:751-763`):**
   When `len(ifc_padded) > 6`, `DeviceInterface.__init__()` only prints a message to `sys.stderr` and builds a >7-character encoding (e.g. `"u03010100"`). `DeviceInterface("u03****").matches(DeviceInterface("03010100", "usb"))` returns `False` due to `len(pattern) != len(candidate)` (bypassing `AdminExtension.on_device_attach`), while `DeviceInfo.deserialize()` on clients fails `len(interfaces) % 7 != 0` and degrades the entry to `UnknownDevice`.

## Fix

- `qubes/device_protocol.py` and `qubesadmin/device_protocol.py`: normalize hex interface codes for known buses (`pci`, `usb`, `block`, `mic`) to lowercase and raise `ProtocolError` when `len(ifc_padded) > 6` (with `devclass`) or `> 7` (without `devclass`).
- `qubesusbproxy/core3ext.py`: validate each sanitized lowercase interface token in `_load_interfaces_from_qubesdb()` (`len(decoded) <= 6` and lowercase hex), logging a warning and substituting `DeviceInterface.unknown()` (`?******`) on invalid untrusted QubesDB data instead of raising inside `qubesd`.

## Verification (Evidence Tier: Unit/Harness Against Real Upstream Code)

- `poc/verify_finding_01.py`: pre-fix `FAILED (failures=3)` (`poc/output-before.txt`) -> post-fix `Ran 3 tests in 0.032s - OK` (`poc/output-after.txt`).
- Upstream regression suites: `qubes/tests/devices.py` (`58/58 PASS`), `qubesadmin/tests/devices.py` + `storage.py` (`63/63 PASS`), `qubesusbproxy/tests.py -k TC_30` (`15/15 PASS`).
