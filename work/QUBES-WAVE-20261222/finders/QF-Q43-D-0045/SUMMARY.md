# Audit Summary: Q43-D-0045

- **Chunk:** `Q43-D-0045` (`tree r43`, `class R43D`)
- **Target:** `qubes-core-admin/qubes/device_protocol.py:873-1563` (691 lines)
- **Model run:** `ai-gateway/gemini/gemini-4-neon` (reasoning level `xhigh`)

## Ledger Counts
- **Total functions:** 47
- **clean:** 34
- **lead:** 4
- **unreachable:** 9
- **not-built:** 0

## Leads Grouped by Confidence

### High (0)
- None.

### Medium (2)
- `LEAD Q43-D-0045-01` | `qubes-core-admin/qubes/device_protocol.py:915` | `DeviceInterface.matches` fails open on >7-char, uppercase-hex, and unknown/wildcard (`?`/`*`) candidate interfaces from `sys-usb`, bypassing `devices_denied` (including `u******` and `*******`).
- `LEAD Q43-D-0045-02` | `qubes-core-admin/qubes/device_protocol.py:1137` | `DeviceInfo.serialize` double-fetches uncached `self.attachment` (QubesDB TOCTOU `AttributeError` in `qubesd`) and concatenates unvalidated >7-char `interfaces` (client `UnknownDevice` DoS and 14-char parser differential with `from_str_bulk`).

### Low (2)
- `LEAD Q43-D-0045-03` | `qubes-core-admin/qubes/device_protocol.py:1434` | `DeviceAssignment._deserialize` forwards untrusted `frontend_domain` to `DeviceAssignment.frontend_domain` setter before permission checks, exposing a hidden-VM existence oracle and cross-VM `frontend_domain` spoofing on `Assign`.
- `LEAD Q43-D-0045-04` | `qubes-core-admin/qubes/device_protocol.py:1542` | `DeviceAssignment._deserialize` accepts arbitrary unvalidated `device_id` (including spaces) when qarg uses wildcard `_`, persistently corrupting `qubes.xml`, `Assigned` line framing, and qarg-based `Unassign`.

## Notable Exclusions / Non-Security Notes
- `DeviceAssignment._deserialize` accepting `mode='auto-attach'` on `admin.vm.device.*.Attach` (skipping `AdminExtension.on_device_attach`) was previously reported in `QubesOS/qubes-issues#11323` and closed upstream as intended (`R: not applicable`).
- Trailing-`=` framing ambiguity via `DeviceSerializer.serialize_str` / `unpack_properties` (`device_protocol.py:224`, chunk `Q43-D-0044`) is already recorded in `ref/tracker/audit/phase1/core-admin.md` (`L5`).
- Functional non-security bugs noted in `CHECKLIST.md`: `DeviceAssignment.clone` shallow-copying `options` dict mutated in place by `BlockDeviceExtension`; `DeviceInfo.subdevices` dereferencing `dev.parent_device.port` without a `None` check (unreachable in `r43`); `DeviceAssignment.device` raising `ProtocolError` on 0 matches in `r43` (fixed in `r44`).
