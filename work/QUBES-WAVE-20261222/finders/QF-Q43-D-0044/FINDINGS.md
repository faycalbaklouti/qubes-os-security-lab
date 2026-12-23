# Security Findings: Q43-D-0044

Chunk: `qubes-core-admin/qubes/device_protocol.py:1-872` (tree `r43`).

---

## LEAD Q43-D-0044-01 | qubes-core-admin/qubes/device_protocol.py:79 | Trailing '=' in device property values breaks DeviceSerializer framing, injecting keys or downgrading devices to UnknownDevice

- **Trust boundary & call chain:**
  - `USBVM (sys-usb) or malicious physical USB device -> dom0 / GuiVM` (and `guest (any AppVM exposing a block device) -> dom0 / GuiVM`).
  - Producer chain in dom0 (`qubesd`):
    1. Compromised `sys-usb` writes `/qubes-usb-devices/<port>/desc` in QubesDB (or a physical USB device provides a crafted `iManufacturer`/`iProduct` string descriptor), read by `USBDevice._load_desc_from_qubesdb` (`qubes-app-linux-usb-proxy/qubesusbproxy/core3ext.py:277-322`), where `USBDevice.safe_chars` (`core3ext.py:128-130`) explicitly permits `=`, `'`, and spaces. Alternatively, any compromised AppVM writes `/qubes-block-devices/<port>/desc` in QubesDB, read by `BlockDevice._load_lazily_name_and_serial` (`qubes-core-admin/qubes/ext/block.py:98-116`), where `BlockDevice._sanitize` (`block.py:103-105`) explicitly permits `=` and spaces.
    2. `QubesAdminAPI.vm_device_available` (`qubes-core-admin/qubes/api/admin.py:1433`) calls `dev.serialize()` -> `DeviceInfo.serialize` (`qubes/device_protocol.py:1128-1157`) -> `DeviceSerializer.pack_property` (`146-163`) -> `DeviceSerializer.serialize_str` (`219-224`).
  - Consumer chain in dom0 / GuiVM management clients (`qvm-device`, `qui-devices`, `qubes-manager`, using the identical shared `qubesadmin/device_protocol.py` copy of `qubes/device_protocol.py`):
    3. `DeviceInfo.deserialize` (`device_protocol.py:1171-1185`) -> `DeviceInfo._deserialize` (`1194`) -> `DeviceSerializer.unpack_properties` (`79-144`) -> `DeviceSerializer.parse_basic_device_properties` (`165-217`) -> `DeviceInfo(**properties)` (`1224`).
  - Also reached directly inside dom0 (`qubesd`) via `QubesAdminAPI.vm_device_assign` (`qubes/api/admin.py:1566`) and `vm_device_attach` (`1656`) -> `DeviceAssignment.deserialize` (`1509`) -> `DeviceAssignment._deserialize` (`1532`) -> `DeviceSerializer.unpack_properties` (`79-144`).

- **Attacker-controlled input, vulnerable code, and failure mode:**
  - The attacker controls `USBDevice.name` and `USBDevice.manufacturer` (including `'` and `=`) or `BlockDevice.name` and `BlockDevice.serial` (including `=`).
  - Vulnerable code in `qubes-core-admin/qubes/device_protocol.py:219-224`:
    ```python
    @staticmethod
    def serialize_str(value: str) -> str:
        """
        Serialize python string to ensure consistency.
        """
        return "'" + str(value).replace("'", r"\'") + "'"
    ```
  - Vulnerable code in `qubes-core-admin/qubes/device_protocol.py:104-134`:
    ```python
        keys = []
        values = []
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
    ```
  - Because `serialize_str` only escapes `'` -> `\'` and appends a closing `'`, any value ending in `=` emits a literal `='` at its closing quote (e.g., `name='Kingston=='` or `manufacturer='Safe\' vendor='`). `unpack_properties` scans for raw `"='"` without tracking single-quote boundaries or checking separator presence (`106`, `115`, `129`), so it splits inside the closing `='`:
    1. A value ending in `==` (e.g. `Kingston==` in USB `name` or `Model==` in block `serial`) leaves `=` in `ut_key`, raising `ProtocolError("Invalid chars in property name: {'='}")`. A value like `USB' device_id=` overwrites `properties["device_id"]` with `""`, raising `UnexpectedDeviceProperty` in `parse_basic_device_properties:208-213`. A value like `USB' parent_port_id=` sets `parent_port_id=""` without `parent_devclass`, raising `KeyError` at `1219`. In all of these cases, `DeviceInfo.deserialize` (`1181-1183`) catches `Exception` and silently replaces the device with `UnknownDevice.from_device(device)`—hiding the device's real USB interfaces (such as HID keyboard `u030101`), trusted `usb.ids` `vendor`/`product`, parent device, and active `attachment` VM from dom0/GuiVM clients (`qvm-device`, `qui-devices`, `qubes-manager`).
    2. A USB device setting `manufacturer="Safe' vendor="` and `name="Drive' product="` injects empty-valued `vendor` and `product` keys without throwing, silently overwriting the trusted dom0 `/usr/share/hwdata/usb.ids` `vendor` and `product` strings to `"unknown"` in deserialized `DeviceInfo` objects (whenever serialized after `vendor`/`product` in `default_attrs` set iteration).
    3. Additionally, `unpack_properties` fails to reject missing `='`, missing closing `'` (silently slicing off the last value character at line 129), empty keys (`b"='v'"`), and duplicate keys, and breaks round-tripping for `DeviceAssignment` option values ending in `=`.

- **Preconditions under Qubes OS defaults & unverified assumptions:**
  - Triggerable under Qubes OS defaults with no non-default configuration: `sys-usb` exposes USB devices via QubesDB by default, and any running AppVM can publish `/qubes-block-devices/<port>/desc` entries to its own QubesDB.
  - Note: `qubes-core-admin-client` is not included in `/srv/lanes/qubeswave/trees/r43/`, but the shipped dom0 `qubesadmin/device_protocol.py` copy in `/srv/lanes/qubeswave/ref/tracker/work/EXP-U7/shipped/perf3bm-dom0/usr/lib/python3.13/site-packages/qubesadmin/device_protocol.py` (lines 91, 231) was verified to contain the exact same `unpack_properties` and `serialize_str` implementations. Impact on specific GUI widgets (`qui-devices` display behavior when receiving `UnknownDevice` or wiped `vendor`/`product`) is inferred from `DeviceInfo.deserialize` returning `UnknownDevice` and has not been live-tested in this source-only audit.

- **Decisive observation for verification:**
  - Construct a `DeviceInfo` for `sys-usb` port `1-1` (`devclass="usb"`) with `interfaces=[DeviceInterface("030101", "usb")]`, `vendor="RealVendor"`, `product="HID Keyboard"`, `attachment=<work VM>`, and `name="Kingston=="` (or `name="USB' device_id="`), serialize it with `f"{dev.port_id}:{dev.device_id} ".encode() + dev.serialize()`, and pass the bytes to `DeviceInfo.deserialize(...)`.
  - Observe that before a fix, `DeviceInfo.deserialize` returns `UnknownDevice` with `interfaces=[DeviceInterface("?******")]`, `attachment=None`, `vendor="unknown"`, and `product="unknown"`, whereas with `manufacturer="Safe' vendor="` and `name="Drive' product="` it returns `DeviceInfo` with `vendor="unknown"` and `product="unknown"`. After fixing serialization/parsing (quote-aware parser or escaping trailing `=` / backslashes), `DeviceInfo.deserialize` must preserve the exact original `name`, `manufacturer`, `vendor`, `product`, `interfaces`, and `attachment` across all characters in `ALLOWED_CHARS_PARAM`.

- **Duplicate check (`history.tsv` & `ref/tracker/`):**
  - Previously noted as an internal phase-1 finding in `/srv/lanes/qubeswave/ref/tracker/audit/phase1/core-admin.md:118-125` (`L5`, demonstrated for `BlockDevice` `serial='x='`/`device_id='`). Not reported or fixed upstream: absent from `/srv/lanes/qubeswave/history.tsv` and `/srv/lanes/qubeswave/ref/tracker/docs/submissions.md`. (Earlier tracker notes `EXP-U18/covered-clean.md:32` and `EXP-U2/covered-clean.md:41` missed the trailing-`=` collision and marked `unpack_properties` clean.)

- **Status in `r44`:**
  - Same vulnerable code present identically in `/srv/lanes/qubeswave/trees/r44/qubes-core-admin/qubes/device_protocol.py` (lines 79-144 and 219-224).

- **Cross-repo variant check (`qubesidx.py similar` & `qubesidx.py query`):**
  - `qubesidx.py similar r43:qubes-core-admin/qubes/device_protocol.py:DeviceSerializer.unpack_properties:79`: top hits were `DeviceInfo._deserialize` (1187), `DeviceAssignment._deserialize` (1523), `DeviceSerializer.parse_basic_device_properties` (165), `DeviceSerializer.pack_property` (146), `VirtualDevice.serialize` (660), `DeviceInfo.deserialize` (1161), `DeviceInfo.serialize` (1119) — all part of this same serializer/deserializer pipeline.
  - `qubesidx.py similar r43:qubes-core-admin/qubes/device_protocol.py:DeviceSerializer.serialize_str:219`: checked `qubes-core-admin/qubes/api/admin.py:410` (`vm_volume_info._serialize`, line-delimited `key=value\n` on trusted dom0 storage volume attrs, no quote framing) and `qubes-core-admin/qubes/vm/mix/net.py:102` (`StrSerializableTuple.__str__`, explicitly rejects spaces before `" ".join`).
  - `qubesidx.py query --tree r43 "partition quote serialize unpack key value property escape"`: checked `qubes-core-admin/qubes/api/admin.py:192` (`_serialize_property`, fixed 3-field `default=... type=... <val>` format) and `qubes-core-admin/qubes/__init__.py:409` (`property.sanitize`) and `qubes-desktop-linux-common/qubesappmenus/__init__.py:45` (`vm_name_escape`, escapes `_` first before `-`/`.`, lossless). No other affected variant in `r43`; the identical `qubesadmin/device_protocol.py` copy in `qubes-core-admin-client` is directly affected.

- **Confidence:** `medium` — 100% reproduced via Python unit check on `r43`/`r44` code and directly triggerable from `sys-usb` / AppVM QubesDB under Qubes OS defaults, causing client-side `UnknownDevice` downgrade (hiding USB interfaces and active attachment) and `vendor`/`product` spoofing/wiping, while `qubesd` itself retains the real `DeviceInfo` in memory (so impact is UI/client spoofing and broken deserialization rather than dom0 code execution).

---

## LEAD Q43-D-0044-02 | qubes-core-admin/qubes/device_protocol.py:748 | DeviceInterface.__init__ fails to reject overlong (>6) or normalize uppercase interface codes and skips validation when devclass is None, bypassing devices_denied and DeviceCategory

- **Trust boundary & call chain:**
  - `USBVM (sys-usb) -> dom0` (`qubesd` `devices_denied` check and device categorization / client display).
  - Call chain:
    1. Compromised `sys-usb` writes an overlong (7+ hex digits, e.g. `0301010` or 13-digit `0806500000000`) or uppercase hex (`0E0100`, `0B0000`, `E00101`) entry to `/qubes-usb-devices/<port>/interfaces` in QubesDB.
    2. `USBDevice._load_interfaces_from_qubesdb` (`qubes-app-linux-usb-proxy/qubesusbproxy/core3ext.py:249-260`) splits on `b":"`, passes each token through `self._sanitize(ifc, safe_chars=string.hexdigits)` (which allows arbitrary length and uppercase `A-F`), and constructs `DeviceInterface(sanitized, devclass="usb")`.
    3. `DeviceInterface.__init__` (`qubes-core-admin/qubes/device_protocol.py:748-786`) accepts the overlong or uppercase string without rejecting/truncating or lowercasing, and computes `self._category = DeviceCategory.from_str(self._interface_encoding)` (`786`).
    4. On manual attachment (`admin.vm.device.usb.Attach`), `AdminExtension.on_device_attach` (`qubes-core-admin/qubes/ext/admin.py:209-232`) loads `dest.devices_denied` (enforced by `_setter_denied_list`, `qubes/vm/qubesvm.py:155`, to strictly lowercase 7-char patterns `^([bump*][0-9a-f*]{6})*$`) and checks `pattern.matches(devint)` (`qubes/device_protocol.py:915-934`).
    5. When serialized via `admin.vm.device.usb.Available` (`qubes/api/admin.py:1433`) -> `DeviceInfo.serialize` (`1142-1144`) and deserialized via `DeviceInfo._deserialize` (`1211-1213`) -> `DeviceInterface.from_str_bulk` (`803-821`) -> `DeviceInterface(chunk)` (`devclass=None`, lines `763-782`), a 13-hex-digit string (`u0806500000000`, length 14) is accepted as two 7-char interfaces (`u080650` and `0000000`) without error.

- **Attacker-controlled input, vulnerable code, and failure mode:**
  - A compromised `sys-usb` controls `/qubes-usb-devices/<port>/interfaces`.
  - Vulnerable code in `qubes-core-admin/qubes/device_protocol.py:748-786`:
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
  - Three flaws combine:
    1. **Overlong interface accepted (`751-756`):** When `len(ifc_padded) > 6`, `__init__` only prints to `sys.stderr` and stores an 8+ character `_interface_encoding` (e.g. `u0301010` or `u0806500000000`). Because `DeviceInterface.matches` (`927-928`) immediately returns `False` whenever `len(pattern) != len(candidate)`, and `dest.devices_denied` only permits 7-character patterns (`qubesvm.py:155`), an 8+ character interface bypasses **every** `devices_denied` rule—including `*******` (deny all devices) and `u******` (deny all USB devices), neither of which a compromised `sys-usb` could bypass with any valid 6-hex-digit USB interface. It also fails `DeviceCategory.from_str` (`722`, length != 7 -> `DeviceCategory.Other`) and `DeviceInterface.__str__` (`837-870` -> `"USB device"`).
    2. **Uppercase hex not normalized (`757`):** `string.hexdigits` permits `A-F`, which is stored verbatim without `.lower()`. Because `_setter_denied_list` (`qubesvm.py:155`), `DeviceCategory` (`682-714`), and `_load_classes` (`875-913`, lowercase `usb.ids`) all use lowercase hex, uppercase interfaces such as `0E0100` (Camera), `0B0000` (Smart Card), and `E00101` (Bluetooth/Wireless) return `False` against `u0e****`, `u0b****`, and `ue0****` and misclassify as `DeviceCategory.Other` / `"USB device"`.
    3. **Missing validation in `devclass=None` branch (`763-782`):** When `from_str_bulk` splits a 14-char serialized `u0806500000000` into `["u080650", "0000000"]`, `DeviceInterface("0000000")` accepts the invalid devclass prefix `'0'` and performs no character validation, allowing the overlong bypass device to appear in dom0/GuiVM clients with a harmless `u080650` (Mass Storage) interface instead of failing deserialization. (In addition, `interface_encoding=""` with `devclass=None` raises `IndexError` at line 770.)

- **Preconditions under Qubes OS defaults & unverified assumptions:**
  - `devices_denied` defaults to `""` on Qubes OS 4.3 (`qubes/vm/qubesvm.py:948`, `qubes/vm/adminvm.py:82`), so the `devices_denied` bypass requires that the user/administrator configured `devices_denied` (such as `u******` or `*******` on `vault` or `dom0`) and then manually attaches a device from a compromised `sys-usb`. Note that on `qubes-issues#11323`, a maintainer clarified that `devices_denied` is designed to guard against accidental manual attachment rather than malicious API callers; here, however, the attacker is an untrusted backend VM (`sys-usb`) defeating even a catch-all `u******`/`*******` deny rule and spoofing `DeviceCategory` / UI classification.
  - Note also that an out-of-chunk PR (`qubes-app-linux-usb-proxy` PR #66 for `qubes-issues#11339`) was opened to restrict `core3ext.py` to 6 lowercase hex digits; in the audited `r43` tree `core3ext.py:256` still passes arbitrary-length `string.hexdigits`, and `qubes-core-admin/qubes/device_protocol.py` itself remains unfixed in both `r43` and `r44`.

- **Decisive observation for verification:**
  - Instantiate `DeviceInterface("0301010", devclass="usb")`, `DeviceInterface("0806500000000", devclass="usb")`, and `DeviceInterface("0E0100", devclass="usb")`, and test `DeviceInterface("*******").matches(...)`, `DeviceInterface("u******").matches(...)`, `DeviceInterface("u0e****").matches(...)`, `.category`, and `DeviceInterface.from_str_bulk("u0806500000000")`.
  - Observe that before a fix, `DeviceInterface("*******").matches(DeviceInterface("0301010", "usb"))` and `DeviceInterface("u******").matches(DeviceInterface("0806500000000", "usb"))` both return `False`, `DeviceInterface("u0e****").matches(DeviceInterface("0E0100", "usb"))` returns `False`, all three classify as `DeviceCategory.Other`, and `from_str_bulk("u0806500000000")` succeeds returning `[u080650, 0000000]`. After fixing `DeviceInterface.__init__` to raise `ProtocolError` on `len > 6` (or `len != 7` when `devclass is None`), lowercase hex characters, and validate the `devclass=None` charset/prefix, all overlong or malformed encodings are rejected and uppercase hex normalizes to lowercase and matches `u0e****` / `Camera`.

- **Duplicate check (`history.tsv` & `ref/tracker/`):**
  - New defect in `qubes-core-admin/qubes/device_protocol.py`. Checked `/srv/lanes/qubeswave/history.tsv` and `/srv/lanes/qubeswave/ref/tracker/`:
    - `QubesOS/qubes-issues#11323` (`RETRACTED-19`) covered `mode='auto-attach'` skipping `on_device_attach` (`qubes/ext/admin.py:212`), closed as intended — different mechanism.
    - `tracker/docs/uncovered-territories-coverage-2026-12-12.md:127` (`U2-01`) dismissed arbitrary class spoofing by a compromised backend, whereas the `len > 6` flaw here bypasses even catch-all `*******` and `u******` rules that a backend cannot evade with valid 6-hex-digit USB codes.
    - `qubes-issues#11339` / `qubes-app-linux-usb-proxy` PR #66 fixed non-hex `_` DoS and 6-lowercase-hex parsing in `core3ext.py`, not `DeviceInterface.__init__` in `qubes-core-admin`.

- **Status in `r44`:**
  - Same vulnerable code present identically in `/srv/lanes/qubeswave/trees/r44/qubes-core-admin/qubes/device_protocol.py:748-786`.

- **Cross-repo variant check (`qubesidx.py similar` & `qubesidx.py query`):**
  - `qubesidx.py similar r43:qubes-core-admin/qubes/device_protocol.py:DeviceInterface.__init__:748`: top hits were `DeviceInterface.__str__` (834), `DeviceInterface.devclass` (788), `DeviceCategory.from_str` (716), `DeviceInterface.__repr__` (823), `DeviceInterface.unknown` (798), `AnyPort.__init__` (390) — all in this file; `DeviceCategory.from_str` and `DeviceInterface.__str__` depend on `DeviceInterface.__init__` for length/case normalization.
  - `qubesidx.py query --tree r43 "device interface encoding hex length wildcard matches devices_denied"`: checked `qubes/api/admin.py:1751,1778` (`vm_device_denied_add`/`remove`, ultimately validated by `_setter_denied_list`), `qubes/vm/qubesvm.py:138` (`_setter_denied_list`, strictly validates `^([bump*][0-9a-f*]{6})*$`), `qubes/ext/admin.py:203` (`on_device_attach`), and `qubesusbproxy/core3ext.py:244-261` (sibling flaw where `b":::"` yields `[]` bypassing `devices_denied`, and non-hex chars become `"_"` crashing `DeviceInterface` with `ProtocolError`). The shared `qubesadmin/device_protocol.py` copy in `qubes-core-admin-client` (lines 724-762) has the identical `DeviceInterface.__init__` bug.

- **Confidence:** `medium` — 100% reproduced in Python against `r43`/`r44` code, bypasses even catch-all `devices_denied = "*******"` / `"u******"` and breaks `DeviceCategory` classification, but depends on `devices_denied` being configured on a target VM (defaults to `""`) and is partially mitigated on the USB path once `qubes-app-linux-usb-proxy` PR #66 is deployed.

---

## LEAD Q43-D-0044-03 | qubes-core-admin/qubes/device_protocol.py:630 | VirtualDevice._parse unconditionally applies qarg decoding during from_str, downgrading devices with 7-underscore serials to UnknownDevice

- **Trust boundary & call chain:**
  - `USBVM (sys-usb) or malicious physical USB device -> dom0 / GuiVM`.
  - Call chain:
    1. A physical USB device presents a USB serial string containing 7 consecutive underscores (`_______`) or any 7 consecutive non-`DEVICE_ID_SAFE_CHARS` bytes (such as 7 spaces or non-ASCII characters), which `USBDevice._sanitize` (`qubes-app-linux-usb-proxy/qubesusbproxy/core3ext.py:319-321,355-359`) converts into `"_______"`; alternatively, a compromised `sys-usb` writes `"_______"` directly into `/qubes-usb-devices/<port>/desc`.
    2. `USBDevice.device_id` (`core3ext.py:393-407`) returns e.g. `"1234:5678:_______:u030101"`.
    3. `QubesAdminAPI.vm_device_available` (`qubes-core-admin/qubes/api/admin.py:1433,1437`) emits the plain (non-qarg) wire line `1-1:1234:5678:_______:u030101 device_id='1234:5678:_______:u030101' ... interfaces='u030101'`.
    4. Dom0 / GuiVM clients (`qvm-device`, `qui-devices`, `qubes-manager`, via shared `qubesadmin/device_protocol.py`) call `DeviceInfo.deserialize` (`device_protocol.py:1171-1185`) -> `VirtualDevice.from_str` (`609-628`) -> `VirtualDevice._parse(..., sep=":")` (`630-658`).
    5. `VirtualDevice._parse` (`654`) unconditionally calls `cls._decode_device_id(devid)` (`549-558`), which replaces `"_______"` with `"?******"`, producing `expected_device.device_id == "1234:5678:?******:u030101"`.
    6. `DeviceInfo._deserialize` (`1199`) then calls `DeviceSerializer.parse_basic_device_properties` (`206-214`), which compares `properties["device_id"]` (`"1234:5678:_______:u030101"`) against `expected_device.device_id` (`"1234:5678:?******:u030101"`), raising `UnexpectedDeviceProperty`.
    7. `DeviceInfo.deserialize` (`1181-1183`) catches `Exception` and silently replaces the device with `UnknownDevice.from_device(device)`.

- **Attacker-controlled input, vulnerable code, and failure mode:**
  - Attacker controls the USB device serial descriptor (even through an uncompromised `sys-usb`) or `/qubes-usb-devices/<port>/desc` in a compromised `sys-usb`.
  - Vulnerable code in `qubes-core-admin/qubes/device_protocol.py:630-658`:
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
  - `_decode_device_id` (`549-558`) is explicitly a qrexec-argument decoder (`from_qarg`, `sep="+"`), not a plain-string decoder (`from_str`, `sep=":"`). Running it unconditionally in `_parse` corrupts any literal 7-underscore substring in `device_id` (as well as `_` in `backend_name`/`port_id`) during `DeviceInfo.deserialize`, triggering an identity mismatch in `parse_basic_device_properties` and silently turning the device into `UnknownDevice`. As a result, dom0/GuiVM clients lose the device's real `interfaces` (e.g. HID keyboard `u030101`), `vendor`/`product` from `usb.ids`, `name`, and active `attachment` VM (appearing unattached and unknown even while attached to a VM).

- **Preconditions under Qubes OS defaults & unverified assumptions:**
  - Triggerable under Qubes OS defaults even with an uncompromised `sys-usb` by plugging in a physical USB device whose serial string contains 7 underscores or 7 consecutive non-safe characters (e.g. spaces/non-ASCII), or directly from a compromised `sys-usb`.
  - Verified against the shipped `qubesadmin/device_protocol.py` copy in `/srv/lanes/qubeswave/ref/tracker/work/EXP-U7/shipped/perf3bm-dom0/usr/lib/python3.13/site-packages/qubesadmin/device_protocol.py` (lines 604-634), which unconditionally runs the same `_` -> `*` and `_______` -> `?******` replacement inside `_parse`; live GUI widget rendering of the resulting `UnknownDevice` was not run in this source-only audit.

- **Decisive observation for verification:**
  - Construct a `DeviceInfo` for `sys-usb` port `1-1` (`devclass="usb"`) with `device_id="1234:5678:_______:u030101"`, `interfaces=[DeviceInterface("030101", "usb")]`, `vendor="Logitech"`, `product="Keyboard"`, `attachment=<work VM>`, serialize it with `f"{dev.port_id}:{dev.device_id} ".encode() + dev.serialize()`, and call `DeviceInfo.deserialize(...)`.
  - Observe that before a fix, `DeviceInfo.deserialize` logs `Unrecognized device identity '1234:5678:_______:u030101' expected '1234:5678:?******:u030101'` and returns `UnknownDevice` with `device_id="1234:5678:?******:u030101"`, `interfaces=[?******]`, and `attachment=None`. After restricting `_decode_device_id` (and `_` -> `*` rewriting) to `from_qarg` only, `DeviceInfo.deserialize` returns the intact `DeviceInfo` with `device_id="1234:5678:_______:u030101"`, `interfaces=[u030101]`, and `attachment=<work VM>`.

- **Duplicate check (`history.tsv` & `ref/tracker/`):**
  - New. No matches in `/srv/lanes/qubeswave/history.tsv` or `/srv/lanes/qubeswave/ref/tracker/`. Earlier tracker notes (`EXP-U2/covered-clean.md:46`, `ENTRY-ADMINAPI-20261217/logs/raw/cc2.out:47`) checked `check_device_id_for_qarg` on the `from_qarg` path but did not note that `VirtualDevice._parse:654` invokes `_decode_device_id` on `VirtualDevice.from_str`.

- **Status in `r44`:**
  - Same vulnerable code present identically in `/srv/lanes/qubeswave/trees/r44/qubes-core-admin/qubes/device_protocol.py:630-658`.

- **Cross-repo variant check (`qubesidx.py similar` & `qubesidx.py query`):**
  - `qubesidx.py similar r43:qubes-core-admin/qubes/device_protocol.py:VirtualDevice._parse:630`: checked `VirtualDevice.from_str` (609), `Port._parse` (344, does not call `_decode_device_id`), `VirtualDevice.from_qarg` (588), `Port.from_str` (331), `Port.from_qarg` (318), `DeviceInfo.deserialize` (1161), `DeviceInfo._deserialize` (1187).
  - `qubesidx.py query --tree r43 "decode device_id from_str qarg underscore wildcard parse"`: checked `VirtualDevice._decode_device_id` (549), `VirtualDevice.encode_device_id_for_qarg` (540), `VirtualDevice.check_device_id_for_qarg` (560), `MicDevice.device_id` (`qubesguidaemon/mic.py:48`, fixed `"dom0:mic::m000000"`), and `PCIDevice.device_id` (`qubes/ext/pci.py:286`, fixed hex vendor/product/interface, no untrusted serial). The identical `qubesadmin/device_protocol.py` copy in `qubes-core-admin-client` has the exact same `_parse` bug.

- **Confidence:** `medium` — 100% reproduced via Python unit check on `r43`/`r44` code and triggerable on default Qubes OS even via an uncompromised `sys-usb` from a physical USB serial string; impact is client-side `UnknownDevice` downgrade hiding active attachment, interfaces, and `usb.ids` vendor/product (not dom0 code execution).
