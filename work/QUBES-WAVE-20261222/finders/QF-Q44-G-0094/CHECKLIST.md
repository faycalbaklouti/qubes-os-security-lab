# Bug-Class Audit Checklist: Q44-G-0094

Target chunk: `qubes-core-admin/qubes/device_protocol.py:1-872` (tree `r44`, 58 functions, 872 lines).

## a. C memory & integer safety
- **Checked:** Pure Python module (no C/ctypes/FFI/struct/memoryview calls in lines 1-872). Audited Python string indexing, slicing, and length assumptions across all 58 functions:
  - `DeviceSerializer.unpack_properties` (`device_protocol.py:129`): `ut_value = ut_rest[:-1]` slices unconditionally without verifying `ut_rest.endswith("'")`, silently truncating the final byte of malformed inputs (covered in LEAD Q44-G-0094-02).
  - `DeviceInterface.__init__` (`device_protocol.py:771`): `interface_encoding[0]` raises unhandled `IndexError` if `interface_encoding == ""` when `devclass is None` (covered in LEAD Q44-G-0094-01).
  - `DeviceInterface.__str__` (`device_protocol.py:839-860`): negative slices `[1:-2]`, `[1:]`, `[1:-4]` never raise `IndexError` in Python; lookup misses fall back safely to `f"{self.devclass.upper()} device"`.
  - `DeviceCategory.from_str` (`device_protocol.py:721`): explicit length check `len(interface_encoding) != 7` guards `zip`.
- **Result:** No memory-safety issues; indexing/slicing defects noted above are captured in LEAD Q44-G-0094-01 and LEAD Q44-G-0094-02.

## b. Shared memory & double-fetch
- **Checked:** Verified whether any function in `device_protocol.py:1-872` reads Xen grant rings, X11 SHM, XenStore, or QubesDB directly, or performs TOCTOU multi-read validation.
  - None of the 58 functions in lines 1-872 access QubesDB, XenStore, or shared memory directly. Lazy QubesDB reads occur in external subclasses (`qubesusbproxy/core3ext.py`, `qubes/ext/block.py`) before passing strings into `Port`, `VirtualDevice`, `DeviceInterface`, and `DeviceSerializer`.
  - `DeviceSerializer.parse_basic_device_properties` (`device_protocol.py:165-217`) mutates the caller-supplied `properties` dict in place (pops `backend_domain`, `port_id`, `devclass`; sets `device_id`, `port`); callers `DeviceInfo._deserialize:1218` and `DeviceAssignment._deserialize:1547` pass freshly unpacked dicts with no concurrent access.
- **Result:** Clean.

## c. Path, filename & filesystem safety
- **Checked:** Audited all file/path operations and string-to-path flows in lines 1-872.
  - Only filesystem-adjacent call in 1-872 is `DeviceInterface.__str__` (`device_protocol.py:837-858`) invoking `self._load_classes(self.devclass)` (defined at `:875-916`, reading `/usr/share/hwdata/{bus}.ids`). Line `:837` strictly gates this with `if self.devclass in ("usb", "pci"):`, preventing path traversal or arbitrary file opens.
  - `Port.__init__` (`:271-279`) and `VirtualDevice._parse` (`:630-658`) store `port_id` without filesystem operations; extensions (`qubes/ext/block.py:42,421`, `qubesusbproxy/core3ext.py:100,633`) enforce regex allowlists (`name_re`, `usb_device_re`) on QubesDB-discovered `port_id`s.
- **Result:** Clean.

## d. Protocol framing & escaping
- **Checked:** Audited all serialization, deserialization, escaping, and string-parsing functions: `DeviceSerializer.unpack_properties` (`:79-144`), `pack_property` (`:146-163`), `parse_basic_device_properties` (`:165-217`), `serialize_str` (`:219-224`), `deserialize_str` (`:226-231`), `sanitize_str` (`:233-257`), `VirtualDevice.encode_device_id_for_qarg` (`:540-547`), `_decode_device_id` (`:549-558`), `check_device_id_for_qarg` (`:560-576`), `repr_for_qarg` (`:578-583`), `from_qarg` (`:588-607`), `from_str` (`:609-628`), `_parse` (`:630-658`), `serialize` (`:660-674`), `DeviceInterface.__init__` (`:748-786`), `from_str_bulk` (`:803-821`).
- **Findings:**
  1. **LEAD Q44-G-0094-02** (`DeviceSerializer.unpack_properties:79-144`): `while "='" in ut_rest:` (`:114-115`) searches for `"='"` globally without tracking single-quote state, and `ut_value_key.rpartition("' ")` (`:116`) splits on escaped `\' ` inside a value. Any serialized property value ending in `'='` (permitted by `ALLOWED_CHARS_PARAM`, `USBDevice.safe_chars`, and `BlockDevice._sanitize`) terminates early at `='` and injects a bogus property or `_`-prefixed option key. Combined with `DeviceInfo._deserialize:1216` (`properties.update(options)`), a malicious physical USB device or compromised `sys-usb` with `name`/`manufacturer` such as `SanDisk' _interfaces=` overwrites `properties['interfaces']` (or `attachment`, `vendor`, `product`) with `""`, hiding HID/keyboard interfaces or active attachments in client deserializers, or downgrading the device to `UnknownDevice`. In addition, `unpack_properties` ignores missing `='` (`:106`), missing `' ` (`:116`), missing trailing `'` (`:129`), empty keys (`='v'`, `_='v'`), and duplicate keys (`:137-142`).
  2. **LEAD Q44-G-0094-03** (`VirtualDevice._parse:630-658`): Shared by both `from_qarg` (`:607`) and `from_str` (`:628`), yet unconditionally applies qarg-only decoding (`_` -> `*` at `:644,:652`; `_decode_device_id` `_______` -> `?******` at `:654`). On `DeviceInfo.deserialize:1191` (`from_str`), a USB device whose serial contains `_______` (7 underscores, allowed by `USBDevice._device_id_safe_chars`) has `expected_device.device_id` corrupted to `?******`, triggering `UnexpectedDeviceProperty` in `parse_basic_device_properties:208` and downgrading the device to `UnknownDevice`.
  3. **LEAD Q44-G-0094-01** (`DeviceInterface.__init__:748-786`): Overlong interface encodings (`len > 6`) are not rejected (`:751-757`); a 13-hex-digit string from `sys-usb` produces a 14-char single `DeviceInterface` in dom0 that `DeviceInterface.from_str_bulk:803-821` splits into two 7-char `DeviceInterface` objects on deserialization. The `devclass=None` branch (`:765-782`) performs no character validation and prepends `"?"` to 1-6 char strings even when char 0 matched a known devclass prefix (`:779-780`).
  - `serialize_str` (`:219-224`) and `deserialize_str` (`:226-231`) round-trip bijectively on isolated values; `sanitize_str` (`:233-257`) enforces strict character allowlists; `check_device_id_for_qarg` (`:560-576`) verifies safe qrexec charset and round-trip equality.

## e. Command & option injection (Shell/C/Python)
- **Checked:** Verified absence of `subprocess`, `os.system`, `popen`, `eval`, `exec`, shell expansion, or environment variable manipulation anywhere in `device_protocol.py:1-872`.
  - `VirtualDevice.check_device_id_for_qarg` (`:560-576`) restricts qrexec arguments to `set(string.ascii_letters + string.digits + "-_.+")` (no spaces, quotes, wildcards, newlines, or shell metacharacters).
  - `DeviceSerializer.ALLOWED_CHARS_KEY` (`:74-76`) and `ALLOWED_CHARS_PARAM` (`:77`) allow printable ASCII only (excluding NUL, CR, LF, tab, and non-ASCII bytes).
- **Result:** Clean.

## f. Policy, authorization & state machine
- **Checked:** Traced all policy/authorization consumers of chunk classes: `qubes/ext/admin.py:236-264` (`on_device_attach` `devices_denied` enforcement), `qubes/vm/qubesvm.py:147-174` (`_setter_denied_list`), `qubes/api/admin.py:1886-2332` (`vm_device_*`), `qubes/devices.py`, `qubes/ext/utils.py:85-102`, `qubesusbproxy/utils.py:82-98`, `qubes/vm/__init__.py:500-615`.
- **Findings:**
  1. **LEAD Q44-G-0094-01** (`DeviceInterface.__init__:748-786`): Because `qubes/vm/qubesvm.py:165` restricts every `devices_denied` pattern to strictly 7-char lowercase `^([bump\*][0123456789abcdef\*]{6})*$` and `DeviceInterface.matches:930-936` rejects any length mismatch (`len(pattern) != len(candidate)`) and compares case-sensitively, accepting `len(ifc_padded) > 6` (`:751-757`) and uppercase hex `A-F` (`:758-763`) lets a compromised `sys-usb` (or any AppVM exposing a USB device via QubesDB) bypass EVERY `devices_denied` rule on a target qube — including `u******` (deny all USB) and `*******` (deny all devices) via 7+ hex digits, and `a-f` rules (`u0e****`, `u0b****`, `ue00101`, `ue0****`) via uppercase hex.
  2. **LEAD Q44-G-0094-03** (`VirtualDevice._parse:630-658`): Constructing `Port(backend_domain=None, port_id="*", devclass=devclass)` instead of `AnyPort(devclass)` (`:656`) bypasses `VirtualDevice.__init__:416` and `VirtualDevice.port.setter:443` guards against `*:*` assignments on `_+_` / `*+*` args. Auto-attach does not match `backend_domain=None` (`DeviceAssignment.devices:1395`, `matches:1563`), and `qubes.xml` reload drops `backend-domain="*"`, limiting impact to invariant bypass / ordering inconsistency with `VirtualDevice.__lt__:516-521`.
  3. Checked `DeviceSerializer.parse_basic_device_properties:165-217`: enforces `backend_domain`, `port_id`, `devclass`, and non-wildcard `device_id` against `expected_device`; when `expected_devid == "*"`, `properties["device_id"]` from `untrusted_payload` is accepted without `DEVICE_ID_SAFE_CHARS` validation (only reachable by callers already granted `admin-local-rwx` for `admin.vm.device.*.Assign`/`Attach`).
  4. Checked `VirtualDevice.__lt__:506-535`: callers sort in reverse or take max, placing `<port>:<devid>` ahead of `<port>:*` and `*:<devid>` as intended.
  5. Out-of-chunk note: `qubes/ext/admin.py:246` (`if mode != "manual": return`) was previously reported in `QubesOS/qubes-issues#11323` and closed upstream as intended behavior.

## g. Network & firewall
- **Checked:** Confirmed `device_protocol.py:1-872` contains no network, firewall, nftables, routing, conntrack, or DNS logic.
- **Result:** Clean (not applicable).

## h. Error paths & resource exhaustion
- **Checked:**
  - `DeviceSerializer.unpack_properties:114-129`: `while "='" in ut_rest:` slices `O(N)` per iteration (`O(N^2)` worst case). Verified `qubes/api/__init__.py:382` caps dom0 `qubesd` requests at `QubesDaemonProtocol.buffer_size = 65536`; benchmarked 63 KiB worst-case (`b"a='" * 21000`) at ~0.016s — not a practical CPU DoS in `qubesd`.
  - `DeviceInterface.__init__:758-759`: raises `ProtocolError` on `'_'` emitted by `USBDevice._sanitize` (`qubesusbproxy/core3ext.py:259`), aborting `admin.vm.device.usb.Available` for that VM when a VM writes non-hex bytes to `/qubes-usb-devices/<port>/interfaces` (already tracked caller-side in `QubesOS/qubes-issues#11339` / `qubes-app-linux-usb-proxy#66`, unmerged in `r44`).
  - `VirtualDevice.__init__:411-418` with default `port=None` raises `AttributeError` in `port.setter:443` before `_device_id`/`_port` exist (no caller passes `port=None`).
  - `VirtualDevice._parse:643` raises unhandled `ValueError` if `sep` is absent in `representation` (caught by `qubesd` protocol wrapper).
  - `DeviceInterface.__init__:771` raises `IndexError` on `""` when `devclass=None`.
- **Result:** No cross-boundary resource exhaustion; error-handling gaps noted under LEAD Q44-G-0094-01 and LEAD Q44-G-0094-03.

## i. Historical QSB & duplicate check
- **Checked:** Searched `/srv/lanes/qubeswave/history.tsv` and `/srv/lanes/qubeswave/ref/tracker/` (`advisories/`, `docs/`, `proofs/`, `work/`) for `device_protocol`, `DeviceInterface`, `DeviceSerializer`, `unpack_properties`, `devices_denied`, `from_str_bulk`, `VirtualDevice`, `_decode_device_id`, and compared `r43` vs `r44`.
- **Results:**
  - `r43` vs `r44`: `qubes-core-admin/qubes/device_protocol.py` lines 1-872 are byte-for-byte identical in both trees (the `r43->r44` diff touches only lines 893-1430).
  - `QubesOS/qubes-issues#11323` (closed as intended): covered `sys-gui` `backend_domain` and `mode='auto-attach'` skipping `devices_denied` (out-of-chunk `admin.py`/`ext/admin.py`).
  - `QubesOS/qubes-issues#11339` / `QubesOS/qubes-app-linux-usb-proxy#66` (tracker `U2-01`, unmerged in `r44`): fixed malformed USB interfaces only in caller `qubesusbproxy/core3ext.py` (`usb_interface_re`), did not patch `qubes-core-admin/qubes/device_protocol.py` (`DeviceInterface.__init__`), and did not identify the `u******` / `*******` `devices_denied` bypass (LEAD Q44-G-0094-01).
  - LEAD Q44-G-0094-02 (`DeviceSerializer.unpack_properties`) and LEAD Q44-G-0094-03 (`VirtualDevice._parse`) have zero prior mentions in `history.tsv` or `/srv/lanes/qubeswave/ref/tracker/` (new).
