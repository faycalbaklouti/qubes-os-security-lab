# Bug-Class Sweep Checklist: Q43-D-0044

Target chunk: `qubes-core-admin/qubes/device_protocol.py:1-872` (tree `r43`, 872 lines, 58 functions).
Comparison tree: `r44` (`qubes-core-admin/qubes/device_protocol.py:1-872` is byte-for-byte identical to `r43`).

## a. C memory & integer safety
- Checked: `qubes-core-admin/qubes/device_protocol.py:1-872`.
- Finding: Clean (not applicable). Pure Python module with no C code, ctypes/FFI calls, struct packing, or manual buffer/integer arithmetic.

## b. Shared memory & double-fetch
- Checked: `qubes-core-admin/qubes/device_protocol.py:1-872`, plus cross-boundary callers in `qubes/ext/block.py`, `qubesusbproxy/core3ext.py`, and `qubes/api/admin.py`.
- Finding: Clean inside this chunk. No direct shared memory, Xen grant rings, vchan buffers, or QubesDB reads occur in `device_protocol.py:1-872`. Untrusted QubesDB properties are read lazily by subclasses (`USBDevice`, `BlockDevice`) and passed into `DeviceSerializer.pack_property` (146-163), `DeviceInterface.__init__` (748-786), and `Port.__init__` (271-279).

## c. Path, filename & filesystem safety
- Checked: `qubes-core-admin/qubes/device_protocol.py:1-872`, specifically `DeviceInterface.__str__` (834-872) calling `_load_classes(self.devclass)` (defined at 875-913 outside this chunk, opening `/usr/share/hwdata/{bus}.ids`).
- Finding: Clean. No filesystem operations appear in lines 1-872. `DeviceInterface.__str__` guards `_load_classes(self.devclass)` with an explicit allowlist `if self.devclass in ("usb", "pci"):` at lines 837, preventing path traversal via `devclass`.

## d. Protocol framing & escaping
- Checked:
  - `DeviceSerializer.ALLOWED_CHARS_KEY`, `ALLOWED_CHARS_PARAM` (74-77)
  - `DeviceSerializer.unpack_properties` (79-144)
  - `DeviceSerializer.pack_property` (146-163)
  - `DeviceSerializer.parse_basic_device_properties` (165-217)
  - `DeviceSerializer.serialize_str` (219-224)
  - `DeviceSerializer.deserialize_str` (226-231)
  - `DeviceSerializer.sanitize_str` (233-257)
  - `VirtualDevice.encode_device_id_for_qarg` (540-547), `_decode_device_id` (549-558), `check_device_id_for_qarg` (560-576), `repr_for_qarg` (578-583)
  - `VirtualDevice.from_qarg` (588-607), `from_str` (609-628), `_parse` (630-658), `serialize` (660-674)
  - `DeviceInterface.from_str_bulk` (803-821)
- Findings:
  - **LEAD Q43-D-0044-01 (`device_protocol.py:79-144`, `219-224`)**: `DeviceSerializer.serialize_str` wraps values in single quotes escaping only `'` -> `\'`, leaving any value ending in `=` with a literal trailing `='`. `DeviceSerializer.unpack_properties` parses via raw `partition("='")` and `rpartition("' ")` without tracking quote state or verifying delimiter presence (`106`, `115`, `129`), empty keys, or duplicate keys. Because `USBDevice._sanitize` (`core3ext.py:128-130`) allows `=` and `'` and `BlockDevice._sanitize` (`block.py:104`) allows `=`, a compromised `sys-usb`, malicious USB descriptor, or AppVM exposing a block device can inject empty-valued keys (wiping earlier trusted `usb.ids` `vendor`/`product` fields) or trigger `ProtocolError`/`UnexpectedDeviceProperty`/`KeyError` inside `DeviceInfo._deserialize`, silently downgrading the device to `UnknownDevice` (hiding real USB interfaces and active `attachment` VM from dom0/GuiVM clients).
  - **LEAD Q43-D-0044-03 (`device_protocol.py:630-658`)**: `VirtualDevice._parse` unconditionally invokes `cls._decode_device_id(devid)` at line 654 (and rewrites `_` -> `*` at lines 644, 652) even when called from `VirtualDevice.from_str` (`sep=":"`, used by `DeviceInfo.deserialize:1172` to parse `admin.vm.device.*.Available` output). Any literal `_______` in `device_id` (for example 7 underscores or 7 sanitized spaces/non-ASCII bytes in a USB serial descriptor via `USBDevice._sanitize`) is corrupted to `?******`, causing `parse_basic_device_properties` (208-213) to raise `UnexpectedDeviceProperty` and silently downgrading the device to `UnknownDevice`.
  - Noted minor non-default observation in `parse_basic_device_properties` (206-215): when `expected_device.device_id == "*"`, `properties["device_id"]` accepts arbitrary `ALLOWED_CHARS_PARAM` characters (including spaces and `=`) without checking `DEVICE_ID_SAFE_CHARS`; only reachable by callers already granted `admin.vm.device.*.Assign`/`Attach` (`admin-local-rwx`, empty by default).
  - `check_device_id_for_qarg` (560-576) properly enforces charset and round-trip equality for `from_qarg` / `repr_for_qarg`.

## e. Command & option injection (Shell/C/Python)
- Checked: `qubes-core-admin/qubes/device_protocol.py:1-872`.
- Finding: Clean. No shell invocations, `subprocess`, `os.system`, `eval`, `exec`, or environment variable handling exist in this chunk. `repr_for_qarg` (578-583) restricts qrexec argument characters via `check_device_id_for_qarg` to `[a-zA-Z0-9-_.+]`.

## f. Policy, authorization & state machine
- Checked:
  - `DeviceInterface.__init__` (748-786), `from_str_bulk` (803-821), `DeviceCategory.from_str` (716-740), `DeviceInterface.__str__` (834-872) in conjunction with `DeviceInterface.matches` (915-934), `qubes/ext/admin.py:209-232` (`on_device_attach`), and `qubes/vm/qubesvm.py:138-165` (`_setter_denied_list`).
  - `DeviceSerializer.parse_basic_device_properties` (165-217) in conjunction with `qubes/api/admin.py:1562-1731` and `DeviceAssignment._deserialize` (1523-1549).
  - `VirtualDevice.__lt__` (506-535) and `Port.__eq__`/`__lt__` (284-303) used by auto-attach conflict resolution (`qubes/ext/utils.py:89-108`).
- Findings:
  - **LEAD Q43-D-0044-02 (`device_protocol.py:748-786`)**: When `devclass` is provided (as in `USBDevice._load_interfaces_from_qubesdb`, `qubesusbproxy/core3ext.py:255`), `DeviceInterface.__init__` only prints a warning to `sys.stderr` when `len(ifc_padded) > 6` (751-756) without rejecting or truncating, and accepts uppercase hex `A-F` via `string.hexdigits` (757) without lowercasing. Because `_setter_denied_list` (`qubes/vm/qubesvm.py:155`) restricts `dest.devices_denied` to lowercase 7-char patterns `[bump*][0-9a-f*]{6}` and `DeviceInterface.matches` (`927-933`) requires exact length equality and case-sensitive match, a compromised `sys-usb` writing 7+ hex digits (e.g. `0301010` or 13-digit `0806500000000`) bypasses EVERY `devices_denied` pattern—including `*******` (all devices) and `u******` (all USB devices)—and misclassifies the device as `DeviceCategory.Other` / `"USB device"`. Furthermore, the `devclass=None` branch (`763-782`, called by `from_str_bulk`) performs zero charset/devclass validation, so a 13-hex-digit interface (`u0806500000000`, length 14) passes `from_str_bulk` (`14 % 7 == 0`) as `[u080650, 0000000]`, disguising the device as Mass Storage in clients while bypassing `devices_denied` in `qubesd`. Uppercase hex (e.g. `0E0100`, `0B0000`, `E00101`) likewise bypasses `u0e****`, `u0b****`, and `ue0****`.
  - `VirtualDevice.__lt__` specificity ordering (`<port>:<devid>` > `<port>:*` > `*:<devid>` > `*:*`) verified sound for valid port IDs.
  - Related out-of-chunk context noted during tracing: `qubes/ext/admin.py:212` (`mode != "manual"` skipping `devices_denied`) was previously reported in `qubes-issues#11323` and closed as intended; `qubesusbproxy/core3ext.py:254-260` (empty list on `b":::"` and `ProtocolError` on non-hex `_`) was addressed on the USB proxy side in `qubes-issues#11339` / PR #66, leaving `device_protocol.py` itself unpatched.

## g. Network & firewall
- Checked: `qubes-core-admin/qubes/device_protocol.py:1-872`.
- Finding: Clean (not applicable). No networking, routing, DNS, or nftables/iptables firewall code in this chunk.

## h. Error paths & resource exhaustion
- Checked:
  - `DeviceSerializer.unpack_properties` (79-144) quadratic slicing complexity under `QubesDaemonProtocol.buffer_size = 65536` (`qubes/api/__init__.py:267`): benchmarked worst-case 65 KB `b"a='" * 21666` completes in ~22 ms; not a practical `qubesd` DoS.
  - `VirtualDevice.__init__` (411-418) + `VirtualDevice.port.setter` (436-446): passing `port=None` or `port="*"` would raise `AttributeError` because `self.port = port` executes before `self._device_id` and `self._port` are initialized; checked all callers in `r43` and none pass non-`Port` values.
  - `DeviceInterface.__init__` (770): empty `interface_encoding=""` with `devclass=None` raises `IndexError` on `interface_encoding[0]`; `from_str_bulk("")` returns `[]` before invoking `__init__`, so unreachable via Admin API.
  - Silent downgrade error path in `DeviceInfo.deserialize` (1181-1183, outside chunk) amplifies Leads 01 and 03 into client-side interface/attachment hiding.

## i. Historical QSB & duplicate check
- Searched `/srv/lanes/qubeswave/history.tsv` and `/srv/lanes/qubeswave/ref/tracker/` for `device_protocol`, `DeviceSerializer`, `unpack_properties`, `serialize_str`, `DeviceInterface`, `devices_denied`, `_decode_device_id`, `from_str_bulk`, and `UnknownDevice`.
- Results:
  - **LEAD Q43-D-0044-01**: Previously noted in internal tracker (`ref/tracker/audit/phase1/core-admin.md:118-125`, item `L5`, focused on `BlockDevice` `serial='x='`/`device_id='`); NOT present in `history.tsv` or `tracker/docs/submissions.md` (not yet reported or fixed upstream). Earlier audit notes (`EXP-U18/covered-clean.md:32`, `EXP-U2/covered-clean.md:41`) had missed the trailing-`=` case and marked `unpack_properties` clean.
  - **LEAD Q43-D-0044-02**: New for `qubes-core-admin/qubes/device_protocol.py`. Distinct from closed `qubes-issues#11323` (`mode='auto-attach'` intentional bypass) and related to `qubes-issues#11339` / `qubes-app-linux-usb-proxy` PR #66 (which addressed non-hex `_` DoS and 6-lowercase-hex validation in `core3ext.py`, leaving `DeviceInterface.__init__` in `qubes-core-admin` unfixed in both `r43` and `r44`).
  - **LEAD Q43-D-0044-03**: New. Absent from `history.tsv` and `ref/tracker/`; prior notes (`EXP-U2/covered-clean.md:46`, `ENTRY-ADMINAPI-20261217/logs/raw/cc2.out:47`) only audited `check_device_id_for_qarg` on the `from_qarg` path and did not notice `VirtualDevice._parse:654` invoking `_decode_device_id` on `VirtualDevice.from_str`.
