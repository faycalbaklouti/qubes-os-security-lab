# Security Audit Findings: Q44-G-0094

Target chunk: `qubes-core-admin/qubes/device_protocol.py:1-872` (tree `r44`).

## LEAD Q44-G-0094-01 | qubes-core-admin/qubes/device_protocol.py:748 | DeviceInterface.__init__ accepts overlong and uppercase hex encodings, bypassing devices_denied (including u****** and *******)

### Trust boundary and call chain
- **Trust boundary:** `USBVM (sys-usb) -> dom0 (qubesd) -> victim AppVM` (and `any untrusted AppVM -> dom0 (qubesd) -> victim AppVM`, because every running VM can write its own QubesDB `/qubes-usb-devices/<port>/interfaces`).
- **Call chain:**
  1. Untrusted `sys-usb` (or any AppVM) writes `/qubes-usb-devices/<port>/interfaces` in its own QubesDB.
  2. Dom0 `qubesd` reads it in `USBDevice._load_interfaces_from_qubesdb()` (`qubes-app-linux-usb-proxy/qubesusbproxy/core3ext.py:254-263`), which calls `self._sanitize(ifc, safe_chars=string.hexdigits)` and passes the result to `DeviceInterface(..., devclass="usb")`.
  3. `DeviceInterface.__init__` (`qubes-core-admin/qubes/device_protocol.py:748-786`) constructs the `DeviceInterface` object without rejecting `len(ifc_padded) > 6` and without lowercasing `string.hexdigits` (`A-F`).
  4. On manual attachment via `admin.vm.device.usb.Attach` (`qubes-core-admin/qubes/api/admin.py:2147-2161`), `QubesAdminAPI.vm_device_attach` fires `admin-permission:admin.vm.device.usb.Attach`, handled by `AdminExtension.on_device_attach` (`qubes-core-admin/qubes/ext/admin.py:236-264`).
  5. `on_device_attach` parses `dest.devices_denied` via `DeviceInterface.from_str_bulk` (`device_protocol.py:803-821`) — whose values are forced by `_setter_denied_list` (`qubes-core-admin/qubes/vm/qubesvm.py:165`) to match `^([bump\*][0123456789abcdef\*]{6})*$` (strictly 7 characters, strictly lowercase) — and checks `pattern.matches(devint)` (`qubes-core-admin/qubes/ext/admin.py:261` -> `device_protocol.py:918-937`).
  6. Independently, the `devclass=None` branch of `DeviceInterface.__init__` (`:765-782`) is reached via `DeviceInterface.from_str_bulk` (`:819`) from `DeviceInfo._deserialize` (`:1232`) and `admin.vm.device.denied.Add`/`Remove` (`qubes/api/admin.py:2272,2315`).

### Attacker-controlled input, vulnerable code, and defect
The attacker controls the raw bytes stored in `/qubes-usb-devices/<port>/interfaces` in `sys-usb` (or any AppVM), and Admin API callers / serialized `DeviceInfo` supply strings to `from_str_bulk` (`devclass=None`).

Vulnerable code (`qubes-core-admin/qubes/device_protocol.py:748-786`):
```python
    def __init__(self, interface_encoding: str, devclass: Optional[str] = None):
        ifc_padded = interface_encoding.ljust(6, "*")
        if devclass:
            if len(ifc_padded) > 6:
                print(
                    f"{interface_encoding=} is too long "
                    f"(is {len(interface_encoding)}, expected max. 6) "
                    f"for given {devclass=}",
                    file=sys.stderr,
                )
            if not all(c in string.hexdigits + "*" for c in ifc_padded):
                raise ProtocolError("Invalid characters in interface encoding")
            devclass_code = devclass[0].lower()
            if devclass_code not in string.ascii_lowercase:
                raise ProtocolError("Invalid characters in devclass encoding")
            ifc_full = devclass_code + ifc_padded
        else:
            known_devclasses = {
                "p": "pci",
                "u": "usb",
                "b": "block",
                "m": "mic",
            }
            devclass = known_devclasses.get(interface_encoding[0], None)
            if len(ifc_padded) > 7:
                print(
                    f"{interface_encoding=} is too long "
                    f"(is {len(interface_encoding)}, expected max. 7)",
                    file=sys.stderr,
                )
                ifc_full = ifc_padded
            elif len(ifc_padded) == 6:
                ifc_full = "?" + ifc_padded
            else:
                ifc_full = ifc_padded

        self._devclass = devclass
        self._interface_encoding = ifc_full
        self._category = DeviceCategory.from_str(self._interface_encoding)
```

And the matching logic in `DeviceInterface.matches` (`qubes-core-admin/qubes/device_protocol.py:928-937`):
```python
        pattern = repr(self)
        candidate = repr(other)
        if len(pattern) != len(candidate):
            return False
        for patt, cand in zip(pattern, candidate):
            if patt == "*":
                continue
            if patt != cand:
                return False
        return True
```

What goes wrong:
1. **Overlong hex bypasses ALL `devices_denied` rules (including `u******` and `*******`):** When `devclass="usb"` and the attacker writes 7+ hex digits (for example `:0301010:` -> `u0301010`, length 8; or 13 hex digits `:080650b000000:` -> `u080650b000000`, length 14), lines 751-757 only print a warning to `sys.stderr` and keep the overlong `_interface_encoding`. In `DeviceInterface.matches:930`, `len(pattern) != len(candidate)` (7 != 8 or 7 != 14) immediately returns `False`, so **even `u******` (deny all USB devices) and `*******` (deny all devices)** fail to block attachment. Moreover, a 13-hex-digit payload produces a 14-char string (multiple of 7), so `DeviceInfo.serialize()` -> client `DeviceInterface.from_str_bulk` splits it cleanly into two valid-looking 7-char interfaces (`u080650` USB storage and `b000000` block) without triggering `UnknownDevice`, and `USBDevice.device_id` passes `check_device_id_for_qarg` cleanly.
2. **Uppercase hex bypasses `a-f` `devices_denied` rules and category/name lookup:** `string.hexdigits` accepts `A-F` at line 758 without lowercasing. Because `_setter_denied_list` enforces lowercase `[0-9a-f]` and `DeviceInterface.matches:935`, `DeviceCategory.from_str:731`, and `DeviceInterface.__str__:840-858` all compare case-sensitively against lowercase hex, uppercase values such as `:0E0100:` (Camera), `:0B0000:` (Smart Card), or `:E00101:` (Bluetooth) fail to match `u0e****`, `u0b****`, `ue00101`, and `ue0****` in `devices_denied` and misclassify as `DeviceCategory.Other`.
3. **Unvalidated `devclass=None` branch:** Lines 765-782 perform no character validation at all (relying on external callers such as `_setter_denied_list` for `devices_denied`, leaving `DeviceInfo._deserialize` unvalidated), raise `IndexError` on `""` at line 771, only log to stderr when `len > 7`, and prepend `"?"` when `len(ifc_padded) == 6` even if `interface_encoding[0]` matched a known devclass letter (`"u0301"` -> `"?u0301*"` with `devclass="usb"`).

### Preconditions and unverified assumptions
- **Preconditions under Qubes OS defaults:** Target victim qube has `devices_denied` configured (a Qubes R4.3+ feature; e.g., `u******`, `*******`, `u0e****`, `ue00101`), and an attacker compromises `sys-usb` (or uses any AppVM exposing a USB entry in QubesDB) and induces manual attachment of that USB device to the victim qube (e.g., user attaches a masqueraded USB device).
- **Important threat-model distinction:** For subclass-specific rules (such as denying keyboard `u03**01` while allowing storage `u08****`), a compromised `sys-usb` could already misreport a 6-hex storage class `080650`. However, for `u******` (deny all USB devices) and `*******` (deny all devices), no valid 6-hex USB interface can evade `u******`/`*******`; only this length-validation bug in `DeviceInterface.__init__` allows `sys-usb` to bypass them.
- **Unverified assumptions:** None for dom0 (`qubes-core-admin` + `qubes-app-linux-usb-proxy` in `r44` and `r43`); note that `qubes-core-admin-client` (which carries a sibling copy of `device_protocol.py` per line 29) is not included in the `r44` wave tree.

### Decisive verification observation
- Configure a target qube with `devices_denied` set to `u******` (deny all USB) and separately `*******` (deny all devices) and `u0e****` (deny USB cameras).
- Publish a USB device from `sys-usb` with `/qubes-usb-devices/1-1/interfaces` containing 13 lowercase hex digits (e.g. `:080650b000000:`) or 7 hex digits (`:0301010:`), and separately uppercase `:0E0100:`.
- Observe that `DeviceInterface("080650b000000", devclass="usb")` returns `repr == "u080650b000000"` (length 14) without raising `ProtocolError`, `DeviceInterface("u******").matches(...)` and `DeviceInterface("*******").matches(...)` both return `False`, `DeviceInterface("u0e****").matches(DeviceInterface("0E0100", devclass="usb"))` returns `False`, and `AdminExtension.on_device_attach` permits attaching the device instead of raising `PermissionDenied`.
- After fixing `DeviceInterface.__init__` to reject `len(ifc_padded) != 6` with `ProtocolError`, normalize hex to lowercase, and validate characters/length in the `devclass=None` branch (with callers like `USBDevice` safely mapping invalid QubesDB entries to a `devclass`-preserving unknown interface such as `u******` or rejecting), `on_device_attach` rejects the attachment with `PermissionDenied`.

### Duplicate check
- **Partially overlapped / unfixed root cause in `qubes-core-admin`:**
  - `QubesOS/qubes-issues#11339` and PR `QubesOS/qubes-app-linux-usb-proxy#66` (tracker item `U2-01`) addressed malformed `/qubes-usb-devices/<port>/interfaces` ONLY on the caller side in `qubesusbproxy/core3ext.py` (using `usb_interface_re = re.compile(rb"[0-9a-f]{6}")`, mapping invalid values to `DeviceInterface.unknown()`), and is **not merged** in `r44` or `r43`.
  - Earlier tracker triage (`ref/tracker/docs/uncovered-territories-coverage-2026-12-12.md:127`) dismissed U2-01's `devices_denied` bypass claim as "not a boundary: the backend already chooses what interfaces it reports", overlooking that `u******` (deny all USB) and `*******` (deny all devices) ARE bypassed by overlong interfaces (and note that mapping invalid USB entries to `?******` instead of `u******` would still fail to match `u******`!).
  - `qubes-core-admin/qubes/device_protocol.py:748-786` (`DeviceInterface.__init__`) itself has **never been patched or reported** in `history.tsv` or `ref/tracker/`.
  - Unrelated prior issue `QubesOS/qubes-issues#11323` concerned `mode='auto-attach'` skipping `on_device_attach` (closed as intended).

### Presence in `r43`
- **Yes — identical.** Lines 1-872 of `qubes-core-admin/qubes/device_protocol.py` are byte-for-byte identical between `r43` and `r44`.

### Cross-repo variant check
- `qubesidx.py similar -k 10 r44:qubes-core-admin/qubes/device_protocol.py:DeviceInterface.__init__:748`:
  - `qubes-core-admin/qubes/ext/pci.py:pcidev_interface:105-109` — checked: reads PCI class from dom0 libvirt XML (`capability[@type='pci']/class/text()`), strips `0x`, trusted dom0 hardware metadata.
  - Other top hits are sibling methods in `device_protocol.py` (`DeviceInterface.__str__`, `devclass`, `DeviceCategory.from_str`, `__repr__`, `unknown`, `category`, `AnyPort.__init__`, `Port.devclass`) — all checked in this chunk.
- `qubesidx.py query --tree r44 -k 10 'interface encoding length check hex digits matches denied device pattern'`:
  - `qubes-app-linux-usb-proxy/qubesusbproxy/core3ext.py:USBDevice._sanitize:325-361` — checked: replaces disallowed bytes with `'_'` and uses `string.hexdigits` (including uppercase `A-F`), feeding directly into this lead.
  - `qubes-core-admin/qubes/vm/qubesvm.py:_setter_denied_list:147-174` — checked: strictly enforces `^([bump\*][0123456789abcdef\*]{6})*$`, which is why the mismatch with `DeviceInterface.__init__` causes the bypass.
  - `qubes-core-admin/qubes/device_protocol.py:VirtualDevice.check_device_id_for_qarg:560-576` — checked: strict allowlist + round-trip check (clean).
  - Sibling copy note: file docstring (`device_protocol.py:29-30`) states `qubes-core-admin-client` ships the same `device_protocol.py` (outside `r44` tree; likely carries the exact same defect).

### Confidence
- **High.** Every step of the call chain (`USBDevice._load_interfaces_from_qubesdb` -> `DeviceInterface.__init__` -> `AdminExtension.on_device_attach` -> `DeviceInterface.matches` vs `_setter_denied_list`) is directly verified in the `r44` and `r43` source trees with zero unverified hops.

---

## LEAD Q44-G-0094-02 | qubes-core-admin/qubes/device_protocol.py:79 | DeviceSerializer.unpack_properties misparses trailing '=' in property values, enabling USB/block option injection and UI metadata spoofing

### Trust boundary and call chain
- **Trust boundary:** `Physical USB device -> uncompromised sys-usb -> dom0 (qubesd) -> dom0/GuiVM Admin API client (qubes-core-admin-client / qvm-device / Qubes Devices widget)`, OR `compromised sys-usb / untrusted AppVM -> dom0 (qubesd) -> client`, OR `Admin API caller -> dom0 (qubesd)`.
- **Call chain:**
  1. A physical USB device provides a crafted `iManufacturer` or `iProduct` string descriptor ending with `=` (e.g., `SanDisk' _interfaces=` or `SanDisk' _attachment=` or `SanDisk' _vendor=`), OR a compromised `sys-usb` / any AppVM writes `/qubes-usb-devices/<port>/desc` (or `/qubes-block-devices/<port>/desc` ending in `=`).
  2. In an uncompromised `sys-usb`, `qubes-linux-utils/udev/udev-usb-add-change:19,33` writes `ID_VENDOR_ENC` and `ID_MODEL_ENC` to `/qubes-usb-devices/<port>/desc`.
  3. Dom0 `qubesd`'s `USBDevice._load_desc_from_qubesdb()` (`qubes-app-linux-usb-proxy/qubesusbproxy/core3ext.py:317-320`) runs `USBDevice._sanitize()` (`:325-361`), which decodes `\xHH` escapes and permits `self.safe_chars = string.ascii_letters + string.digits + string.punctuation + " "` (`:131-133`) — including `'`, space, and `=`. (For block devices, `BlockDevice._load_lazily_name_and_serial` at `qubes/ext/block.py:113` permits `=` in `name` and `serial`.)
  4. When dom0/GuiVM queries `admin.vm.device.usb.Available` (`qubes-core-admin/qubes/api/admin.py:1910`), `DeviceInfo.serialize()` (`device_protocol.py:1148-1174`) packs `default_attrs` (`vendor`, `product`, `manufacturer`, `name`, `serial`) via `DeviceSerializer.pack_property` (`:146-163`) BEFORE packing `attachment` (`:1157`) and `interfaces` (`:1161`).
  5. `DeviceSerializer.pack_property` -> `serialize_str` (`:224`) emits `name='SanDisk\' _interfaces='` followed by `... attachment='vault' interfaces='u080650u030101'`.
  6. When `DeviceInfo.deserialize()` (`:1180-1243`, shared with `qubes-core-admin-client`) unpacks the serialized bytes, `DeviceInfo._deserialize` calls `DeviceSerializer.unpack_properties()` (`:1213`) and merges `properties.update(options)` (`:1216`).
  7. `DeviceSerializer.unpack_properties()` is also invoked directly inside dom0 `qubesd` via `DeviceAssignment.deserialize()` (`:1542`) from `QubesAdminAPI.vm_device_assign` (`qubes/api/admin.py:2054`) and `vm_device_attach` (`:2149`).

### Attacker-controlled input, vulnerable code, and defect
The attacker controls USB `manufacturer` / `name` (even from an untrusted physical USB device attached to an uncompromised `sys-usb`), block device `desc` (`name`/`serial`), or raw `untrusted_serialization` bytes in Admin API payloads.

Vulnerable code (`qubes-core-admin/qubes/device_protocol.py:106-144`):
```python
        ut_key, _, ut_rest = ut_decoded.partition("='")

        key = cls.sanitize_str(
            ut_key.strip(),
            cls.ALLOWED_CHARS_KEY,
            error_message="Invalid chars in property name: ",
        )
        keys.append(key)
        while "='" in ut_rest:
            ut_value_key, _, ut_rest = ut_rest.partition("='")
            ut_value, _, ut_key = ut_value_key.rpartition("' ")
            value = cls.sanitize_str(
                cls.deserialize_str(ut_value),
                cls.ALLOWED_CHARS_PARAM,
                error_message="Invalid chars in property value: ",
            )
            values.append(value)
            key = cls.sanitize_str(
                ut_key.strip(),
                cls.ALLOWED_CHARS_KEY,
                error_message="Invalid chars in property name: ",
            )
            keys.append(key)
        ut_value = ut_rest[:-1]  # ending '
        value = cls.sanitize_str(
            cls.deserialize_str(ut_value),
            cls.ALLOWED_CHARS_PARAM,
            error_message="Invalid chars in property value: ",
        )
        values.append(value)

        for key, value in zip(keys, values):
            if key.startswith("_"):
                # it's handled in cls.__init__
                options[key[1:]] = value
            else:
                properties[key] = value

        return properties, options
```

What goes wrong:
1. **Trailing-`=` delimiter confusion and `_`-option injection:** Because `serialize_str` only escapes `'` as `\'` and never escapes `=`, any value ending with `=` serializes as `key='...='`, whose final two characters are the delimiter `='`. In `unpack_properties`, `ut_rest.partition("='")` (`:115`) searches globally without tracking single-quote boundaries and stops prematurely at the closing `='` of that value. Immediately afterward, `ut_value_key.rpartition("' ")` (`:116`) does not check whether `'` is backslash-escaped (`\'`), so it splits on an escaped `\' ` *inside* the value.
2. **Concrete impact on `DeviceInfo.deserialize()`:**
   - With `name = "SanDisk' _interfaces="`, `unpack_properties` parses `properties['name'] = 'SanDisk\\'`, `properties['interfaces'] = 'u080650u030101'`, and **`options['interfaces'] = ''`**. `DeviceInfo._deserialize:1216` then runs **`properties.update(options)`**, overwriting `properties['interfaces']` with `""`. `DeviceInterface.from_str_bulk("")` returns `[]`, causing `device.interfaces` to become `[DeviceInterface.unknown()]`. A physical BadUSB composite device (Mass Storage + HID Keyboard `u030101`) thereby hides its keyboard interface from the user in `qvm-device` / Qubes Devices UI while keeping a normal-looking name.
   - With `name = "SanDisk' _attachment="`, `options['attachment'] = ''` overwrites `properties['attachment']` (`DeviceInfo._deserialize:1222` turns `""` into `None`), hiding from the user/UI that the USB device is actively attached to a qube (e.g. `vault`).
   - With `name = "SanDisk' _vendor="` or `manufacturer = "x' _product="`, `options` clears the trusted `/usr/share/hwdata/usb.ids` vendor/product name so `DeviceInfo.description` falls back to attacker-controlled strings.
   - With any space before trailing `=` (e.g., `name = "USB Drive="` or a block device label `"(My Disk=)"`), `ut_key` contains `' '` and fails `ALLOWED_CHARS_KEY` with `ProtocolError`, which `DeviceInfo.deserialize:1200-1202` catches and silently downgrades to `UnknownDevice` (stripping all metadata, interfaces, and attachment status).
3. **Missing structural validation on untrusted payloads:** `unpack_properties` also ignores whether `='` was present (`:106`; `b"foo"` parses as `{'foo': ''}`), ignores whether `' ` was present (`:116`; `b"a='b='c'"` parses as `{'a': '', 'b': 'c'}`), never checks `ut_rest.endswith("'")` (`:129`; `b"a='true"` truncates to `{'a': 'tru'}`), allows empty keys (`b"='v'"`, `b"_='v'"`), and lets duplicate keys silently overwrite earlier keys (`:137-142`).

### Preconditions and unverified assumptions
- **Preconditions under Qubes OS defaults:** User plugs in a crafted physical USB device (into default `sys-usb`), OR an attacker controls `sys-usb` or any AppVM exposing a USB/block device, and dom0 or GuiVM lists devices via `admin.vm.device.<devclass>.Available` and deserializes them with `DeviceInfo.deserialize()`.
- **Unverified assumptions:** `qubes-core-admin-client` (which hosts client tools such as `qvm-device` and the Qubes Devices widget) is outside the `r44` wave tree; the module docstring at `qubes-core-admin/qubes/device_protocol.py:29-30` states it is the same file in both repositories, which should be confirmed against `qubes-core-admin-client/qubesadmin/device_protocol.py` during verification. Also note that dom0's `devices_denied` check runs on the live `USBDevice` object in `qubesd` rather than the deserialized client copy, so the primary impact is client/UI spoofing (hiding HID/keyboard interfaces, active attachments, or trusted `usb.ids` names) and `UnknownDevice` downgrade.

### Decisive verification observation
- Construct a `USBDevice` (via `/qubes-usb-devices/1-1/desc` and `/interfaces = :080650:030101:` and `/connected-to = vault`) whose `name` is `SanDisk' _interfaces=` (and a second test with `SanDisk' _attachment=`, and a third with `USB Drive=`).
- Run `raw = dev.serialize()` and `parsed = DeviceInfo.deserialize(b"1-1:" + dev.device_id.encode() + b" " + raw, expected_backend_domain=sys_usb, expected_devclass="usb")`.
- Observe that before fix:
  - For `SanDisk' _interfaces=`, `DeviceSerializer.unpack_properties(raw)` returns `options == {'interfaces': ''}`, and `parsed.interfaces` is `[DeviceInterface('?******')]` instead of `[u080650, u030101]`.
  - For `SanDisk' _attachment=`, `parsed.attachment` is `None` instead of `vault`.
  - For `USB Drive=`, `DeviceInfo.deserialize` catches `ProtocolError` and returns `UnknownDevice`.
- After fixing `unpack_properties` to parse quoted `key='value'` tokens sequentially with proper escape/quote state tracking and strict delimiter/duplicate/empty-key checks, all three cases round-trip identically (`parsed.name == dev.name`, `parsed.interfaces == dev.interfaces`, `parsed.attachment == vault`).

### Duplicate check
- **New.** Checked `/srv/lanes/qubeswave/history.tsv` and `/srv/lanes/qubeswave/ref/tracker/` (`advisories/`, `docs/`, `proofs/`, `work/`): zero prior reports, issues, or advisories mention `DeviceSerializer.unpack_properties`, `pack_property`, or trailing-`=` property injection.

### Presence in `r43`
- **Yes — identical.** Lines 1-872 of `qubes-core-admin/qubes/device_protocol.py` are byte-for-byte identical between `r43` and `r44`.

### Cross-repo variant check
- `qubesidx.py similar -k 10 r44:qubes-core-admin/qubes/device_protocol.py:DeviceSerializer.unpack_properties:79`:
  - All top 10 hits are sibling serialization/deserialization methods in `qubes-core-admin/qubes/device_protocol.py` (`DeviceInfo._deserialize:1206`, `DeviceAssignment._deserialize:1533`, `parse_basic_device_properties:165`, `pack_property:146`, `VirtualDevice.serialize:660`, `DeviceInfo.deserialize:1180`, `DeviceInfo.serialize:1138`, `DeviceAssignment.deserialize:1518`, `DeviceAssignment.serialize:1498`); note `DeviceInfo._deserialize:1216` (`properties.update(options)`) amplifies the `unpack_properties` bug by letting injected `_`-options overwrite real properties!
- `qubesidx.py query --tree r44 -k 10 'unpack deserialize key value properties partition rpartition quoted string escape'`:
  - `qubes-app-linux-split-gpg2/splitgpg2/__init__.py:GpgServer.sanitize_key_desc:691-708` — checked: decodes `%HH`, filters to printable ASCII + `\n`, re-escapes `%`, `+`, `\n`, space cleanly.
  - `qubes-app-linux-split-gpg2/splitgpg2/__init__.py:GpgServer.unescape_D:1358-1370` — checked: splits on `%`, validates 2 hex digits per chunk (clean).
  - `qubes-core-agent-linux/qubesagent/vmexec.py:decode_part:13-29` and `decode:32-43` — checked: strict regex allowlist `^[a-zA-Z0-9._-]*$` and post-sub `-` check (clean).
  - `qubes-core-admin/qubes/__init__.py:property.sanitize:380-414` — checked: ASCII strict decode and `string.printable` check (clean).
  - Sibling copy note: `qubes-core-admin-client/qubesadmin/device_protocol.py` (outside `r44` tree, noted at line 29) likely carries the identical `unpack_properties` implementation.

### Confidence
- **High.** The delimiter-confusion flaw in `unpack_properties`, the `properties.update(options)` overwrite in `DeviceInfo._deserialize`, and the full input path from physical USB descriptors through `udev-usb-add-change` and `USBDevice._sanitize` are all verified directly in `r44` and `r43` source and reproduced against the exact parser logic.

---

## LEAD Q44-G-0094-03 | qubes-core-admin/qubes/device_protocol.py:630 | VirtualDevice._parse runs qarg-only '_'/'_______' decoding on raw from_str headers and bypasses the '*:*' guard on '_+_'

### Trust boundary and call chain
- **Trust boundary:** `Physical USB device -> uncompromised sys-usb -> dom0 (qubesd) -> client (DeviceInfo.deserialize)` (for `from_str` corruption), and `Admin API caller -> dom0 (qubesd)` (for `from_qarg` `*:*` wildcard creation).
- **Call chain:**
  1. For `from_str`: A physical USB device (or compromised `sys-usb`) supplies a serial number containing 7 consecutive underscores `_______` (e.g., `1234567_______`, valid in `USBDevice._device_id_safe_chars = string.ascii_letters + string.digits + "-_.:"` at `qubesusbproxy/core3ext.py:141`).
  2. `qubes-linux-utils/udev/udev-usb-add-change:19` writes `ID_SERIAL_SHORT` into `/qubes-usb-devices/<port>/desc`.
  3. Dom0 `qubesd`'s `admin.vm.device.usb.Available` (`qubes/api/admin.py:1910-1914`) emits `<port_id>:<device_id> <serialized_properties>\n` with raw unencoded `device_id` (`1234:5678:_______:u030101`).
  4. `DeviceInfo.deserialize()` (`device_protocol.py:1190-1203`) passes `<port_id>:<device_id>` to `VirtualDevice.from_str()` (`:609-628`), which delegates to `VirtualDevice._parse(..., sep=":")` (`:630-658`).
  5. For `from_qarg`: `QubesAdminAPI.load_device_info` (`qubes/api/admin.py:2083`), `vm_device_unassign` (`:2121`), and `vm_device_set_required` (`:2225`) pass `self.arg` to `VirtualDevice.from_qarg()` (`:588-607`) -> `VirtualDevice._parse(..., sep="+")` (`:630-658`).

### Attacker-controlled input, vulnerable code, and defect
The attacker controls USB `iSerial` (or QubesDB `/qubes-usb-devices/<port>/desc`) for `from_str`, or `self.arg` (e.g., `_+_`) for `from_qarg`.

Vulnerable code (`qubes-core-admin/qubes/device_protocol.py:630-658`):
```python
    @classmethod
    def _parse(
        cls,
        representation: str,
        devclass: Optional[str],
        get_domain: Callable,
        backend: Optional[QubesVM],
        sep: str,
    ) -> "VirtualDevice":
        """
        Parse string representation and return instance of VirtualDevice.
        """
        if backend is None:
            backend_name, identity = representation.split(sep, 1)
            if backend_name == "_":
                backend_name = "*"
            if backend_name != "*":
                backend = get_domain(backend_name)
        else:
            identity = representation

        port_id, _, devid = identity.replace(sep, ":").partition(":")
        if port_id == "_":
            port_id = "*"
        devid = cls._decode_device_id(devid)
        return cls(
            Port(backend_domain=backend, port_id=port_id, devclass=devclass),
            device_id=devid or None,
        )
```

What goes wrong:
1. **`from_str` corrupts unencoded `device_id` (and `port_id`/`backend_name` `"_"`):** `VirtualDevice._parse` performs qarg-specific decoding (`backend_name == "_" -> "*"`, `port_id == "_" -> "*"`, and `cls._decode_device_id(devid)` mapping `"_"` -> `"*"` and `"_______"` -> `"?******"`) regardless of whether it was called from `from_qarg` (`sep="+"`) or `from_str` (`sep=":"`). When `DeviceInfo.deserialize()` parses the unencoded header `1-1:1234:5678:_______:u030101`, `expected_device.device_id` becomes `1234:5678:?******:u030101`, which disagrees with `properties["device_id"]` (`1234:5678:_______:u030101`) in `DeviceSerializer.parse_basic_device_properties:208`. `UnexpectedDeviceProperty` is raised and caught at `DeviceInfo.deserialize:1200-1202`, silently downgrading the device to `UnknownDevice` (stripping its interfaces, vendor, product, and attachment status in the client UI/CLI).
2. **`*:*` invariant bypass and `Port` vs `AnyPort` type mismatch:** When `from_qarg` receives `"_+_"` or `"_+_+_"` (or `from_str` receives `"*:*"`), `_parse` constructs `Port(backend_domain=None, port_id="*", devclass=devclass)` with `device_id=None` instead of `AnyPort(devclass)`. This bypasses both `VirtualDevice.__init__:416` (`assert not isinstance(port, AnyPort) or device_id is not None`) and `VirtualDevice.port.setter:443` (`Cannot set port to '*' if device_is is '*'`), producing a `*:*` `VirtualDevice` that violates `VirtualDevice.__lt__:516-521` (which checks `isinstance(self.port, AnyPort)`) and fails to reload from `qubes.xml` (`qubes/vm/__init__.py:535` raises `KeyError` on `self.app.domains["*"]`). (Note: `DeviceAssignment.devices:1395` and `matches:1563` do not auto-attach `backend_domain=None`, so `*:*` does not cause wildcard auto-attach.)
3. **Unhandled `ValueError` on malformed `representation`:** Line 643 `representation.split(sep, 1)` raises raw `ValueError` instead of `ProtocolError` if `sep` is missing.

### Preconditions and unverified assumptions
- **Preconditions under Qubes OS defaults:** A physical USB device plugged into `sys-usb` (or a compromised `sys-usb`) advertises a serial containing 7 consecutive underscores (`_______`), and dom0/GuiVM calls `admin.vm.device.usb.Available` and deserializes the output via `DeviceInfo.deserialize()`.
- **Unverified assumptions:** As with LEAD Q44-G-0094-02, `qubes-core-admin-client` is outside the `r44` wave tree; client UI impact assumes `qubes-core-admin-client/qubesadmin/device_protocol.py` retains the shared `_parse` implementation referenced in the docstring (`:29-30`). Also note that `check_device_id_for_qarg` (`:560-576`) already prevents attaching a device with `_______` in its serial via `repr_for_qarg`.

### Decisive verification observation
- Construct a `USBDevice` with serial `"_______"` (`device_id = "1234:5678:_______:u030101"`), serialize it via `dev.serialize()`, and deserialize `f"1-1:{dev.device_id} ".encode() + raw` with `DeviceInfo.deserialize(...)`.
- Observe that before fix, `VirtualDevice.from_str` returns `device_id == "1234:5678:?******:u030101"`, causing `parse_basic_device_properties` to raise `UnexpectedDeviceProperty` and `DeviceInfo.deserialize` to return `UnknownDevice` (losing `interfaces = [u030101]` and metadata).
- Also observe `VirtualDevice.from_qarg("_+_", "usb", domains)` returns a `VirtualDevice` with `backend_domain is None`, `port_id == "*"`, `device_id == "*"` without raising `ValueError` or `AssertionError`, whereas `VirtualDevice(AnyPort("usb"), None)` fails the guard.
- After restricting `_` / `_decode_device_id` translation strictly to `from_qarg` and constructing `AnyPort` (while rejecting `*:*` with `ProtocolError`), `DeviceInfo.deserialize` preserves the real `DeviceInfo` with `serial == "_______"` and `VirtualDevice.from_qarg("_+_", ...)` is rejected.

### Duplicate check
- **New.** Checked `/srv/lanes/qubeswave/history.tsv` and `/srv/lanes/qubeswave/ref/tracker/`: zero prior reports or advisories mention `VirtualDevice._parse`, `from_str` running `_decode_device_id`, or `from_qarg("_+_")` bypassing the `*:*` invariant.

### Presence in `r43`
- **Yes — identical.** Lines 1-872 of `qubes-core-admin/qubes/device_protocol.py` are byte-for-byte identical between `r43` and `r44`.

### Cross-repo variant check
- `qubesidx.py similar -k 10 r44:qubes-core-admin/qubes/device_protocol.py:VirtualDevice._parse:630`:
  - `qubes-core-admin/qubes/device_protocol.py:Port._parse:344-353` — checked: unreachable in `r44`, does not perform `_` -> `*` or `_decode_device_id`.
  - `qubes-core-admin/qubes/api/admin.py:QubesAdminAPI.load_device_info:2070-2102` — checked: calls `VirtualDevice.from_qarg(self.arg, ...)` and explicitly guards lossy qarg encoding via `check_device_id_for_qarg()` on `check_qarg=True`.
  - `qubes-core-admin/qubes/device_protocol.py:DeviceInfo.deserialize:1180-1204` — checked: direct caller of `VirtualDevice.from_str` affected by this bug.
- `qubesidx.py query --tree r44 -k 10 'parse device id underscore wildcard decode qrexec argument from_str'`:
  - `qubes-core-agent-linux/qubesagent/vmexec.py:decode:32-43` and `decode_part:13-29` — checked: only used for qrexec argument decoding with explicit `--`/`-HH` escaping (clean).
  - Remaining hits are all inside `qubes-core-admin/qubes/device_protocol.py` (audited in this chunk).
  - Sibling copy note: `qubes-core-admin-client/qubesadmin/device_protocol.py` (outside `r44` tree) likely shares `_parse`.

### Confidence
- **Medium.** The `from_str` decoding bug and `*:*` invariant bypass are 100% verified in `r44`/`r43` source; security confidence is `medium` because the main cross-boundary effect is client-side metadata/interface stripping via `UnknownDevice` downgrade (and `check_device_id_for_qarg` already rejects `_______` during qarg-encoded attach), while the `*:*` bypass does not trigger wildcard auto-attach.
