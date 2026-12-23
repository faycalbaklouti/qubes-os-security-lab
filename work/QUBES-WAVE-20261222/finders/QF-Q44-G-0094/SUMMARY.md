# Audit Summary: Q44-G-0094

- **Chunk:** `Q44-G-0094` (`qubes-core-admin/qubes/device_protocol.py:1-872`, tree `r44`, class `G`, 872 lines)
- **Model run:** `ai-gateway/gemini/gemini-4-neon` (reasoning: `xhigh`)
- **Ledger verification:** `python3 /srv/lanes/qubeswave/ledger_check.py Q44-G-0094 LEDGER.tsv` -> `OK Q44-G-0094 rows=58` (exit 0)
- **r43 comparison:** Lines 1-872 are byte-for-byte identical between `r43` and `r44`; all three leads are present in both trees.

## Function Counts

| Category | Count |
|---|---:|
| Total functions | 58 |
| `clean` | 51 |
| `lead` | 3 |
| `unreachable` | 4 |
| `not-built` | 0 |

Unreachable functions in `r44`: `qbool` (47-66), `Port.from_qarg` (318-329), `Port.from_str` (331-342), `Port._parse` (344-353).

## Leads by Confidence

### High (2)
- **LEAD Q44-G-0094-01** (`qubes-core-admin/qubes/device_protocol.py:748`, `DeviceInterface.__init__`): Accepts overlong (>6 hex chars, only prints to stderr) and uppercase (`A-F`) interface encodings from untrusted `sys-usb`/AppVM QubesDB, bypassing `devices_denied` enforcement in `qubes/ext/admin.py:261` (including `u******` deny-all-USB and `*******` deny-all-devices rules via length mismatch in `DeviceInterface.matches:930`, and `a-f` rules via case-sensitive match); also lacks character validation in its `devclass=None` branch (`from_str_bulk`). Partially overlaps caller-side `QubesOS/qubes-issues#11339` / unmerged `QubesOS/qubes-app-linux-usb-proxy#66`, while `qubes-core-admin/qubes/device_protocol.py` itself is unpatched and the `u******`/`*******` bypass was not previously identified.
- **LEAD Q44-G-0094-02** (`qubes-core-admin/qubes/device_protocol.py:79`, `DeviceSerializer.unpack_properties`): Global `partition("='")` and unescaped `rpartition("' ")` misparse any serialized value ending in `'='` as a new property/option key, letting a physical USB device (through uncompromised `sys-usb` `udev-usb-add-change` + `USBDevice._sanitize`), compromised `sys-usb`, or untrusted AppVM inject `_interfaces=''`, `_attachment=''`, `_vendor=''`, or `_product=''` into `options` (overwriting real fields via `DeviceInfo._deserialize:1216`'s `properties.update(options)`) or downgrade devices to `UnknownDevice`. Also lacks framing/duplicate/empty-key checks. New.

### Medium (1)
- **LEAD Q44-G-0094-03** (`qubes-core-admin/qubes/device_protocol.py:630`, `VirtualDevice._parse`): Applies qarg-only `_`/`_______` decoding unconditionally inside `VirtualDevice.from_str` (`DeviceInfo.deserialize:1191`), causing USB devices with `_______` (7 underscores) in their serial to fail `parse_basic_device_properties` and downgrade to `UnknownDevice` (hiding interfaces/metadata in client UI); also constructs `Port(None, "*", devclass)` instead of `AnyPort` on `_+_` args, bypassing `VirtualDevice`'s `*:*` invariant. New.

### Low (0)
- None.
