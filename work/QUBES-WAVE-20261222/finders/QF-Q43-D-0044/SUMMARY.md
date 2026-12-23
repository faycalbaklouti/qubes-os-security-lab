# Audit Summary: Q43-D-0044

- **Chunk:** `Q43-D-0044` (`qubes-core-admin/qubes/device_protocol.py:1-872`, tree `r43`, class `R43D`, 872 lines)
- **Model run:** `ai-gateway/gemini/gemini-4-neon` (reasoning level `xhigh`)
- **Comparison tree (`r44`):** `qubes-core-admin/qubes/device_protocol.py:1-872` is byte-for-byte identical in `r43` and `r44`; all three leads apply identically to `r44`.

## Ledger Counts (`LEDGER.tsv`)
- **Total functions:** 58
- **clean:** 50
- **lead:** 4 (`DeviceSerializer.unpack_properties`, `DeviceSerializer.serialize_str`, `VirtualDevice._parse`, `DeviceInterface.__init__`, mapping to 3 distinct security leads in `FINDINGS.md`)
- **unreachable:** 4 (`qbool`, `Port.from_qarg`, `Port.from_str`, `Port._parse`)
- **not-built:** 0

## Leads Grouped by Confidence

### High (0)
- None.

### Medium (3)
1. **LEAD Q43-D-0044-01** (`qubes-core-admin/qubes/device_protocol.py:79`, `219`): Trailing `=` in device property values breaks `DeviceSerializer` framing (`serialize_str` + `unpack_properties`), allowing compromised `sys-usb`, malicious USB string descriptors, or AppVM block descriptions to inject empty-valued keys (wiping trusted `usb.ids` `vendor`/`product`) or crash `DeviceInfo._deserialize` into `UnknownDevice` (hiding USB interfaces and active attachment from dom0/GuiVM clients). Previously noted internally in `ref/tracker/audit/phase1/core-admin.md` (`L5`); not yet reported or fixed upstream.
2. **LEAD Q43-D-0044-02** (`qubes-core-admin/qubes/device_protocol.py:748`): `DeviceInterface.__init__` fails to reject overlong (`len > 6`) interface encodings, fails to lowercase hex (`A-F`), and omits charset/prefix validation when `devclass is None`. A compromised `sys-usb` writing 7+ hex-digit (or 13-hex-digit) or uppercase interfaces bypasses all `dest.devices_denied` rules—including catch-all `*******` and `u******`—and misclassifies devices in `DeviceCategory` / client listings. New for `qubes-core-admin/qubes/device_protocol.py` (distinct from closed `#11323`; partially mitigated on the USB side if `qubes-app-linux-usb-proxy` PR #66 is deployed).
3. **LEAD Q43-D-0044-03** (`qubes-core-admin/qubes/device_protocol.py:630`): `VirtualDevice._parse` unconditionally invokes qarg decoding (`_decode_device_id`) even for `VirtualDevice.from_str`, corrupting any literal `_______` in `device_id` (such as 7 underscores or 7 sanitized spaces/non-ASCII bytes in a USB serial) into `?******`, causing `DeviceInfo.deserialize` to fail identity matching and silently downgrade the device to `UnknownDevice` (hiding interfaces, `usb.ids` vendor/product, and active attachment). New.

### Low (0)
- None.
