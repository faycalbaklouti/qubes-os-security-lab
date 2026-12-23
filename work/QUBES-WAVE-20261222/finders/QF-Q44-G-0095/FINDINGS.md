# Security Findings — Chunk Q44-G-0095

Target: `qubes-core-admin/qubes/device_protocol.py:873-1573` (tree `r44`, class `G`, 47 functions).

## LEAD Q44-G-0095-01 | qubes-core-admin/qubes/device_protocol.py:918 | DeviceInterface.matches length and case checks allow USBVM to bypass devices_denied catch-all and hex-letter rules

- **Trust boundary and call chain:**
  - Boundary: `USBVM (sys-usb) -> dom0 (qubesd) / frontend qube protected by devices_denied`.
  - Call chain:
    1. Compromised `sys-usb` writes `/qubes-usb-devices/<port>/interfaces` in its `untrusted_qdb` (for example, a 7-hex-digit string such as `:0301010:`, a 13-hex-digit string such as `:080650b000000:`, or uppercase hex such as `:0B0000:`).
    2. Dom0 user (or UI/CLI) triggers manual attachment via `admin.vm.device.usb.Attach` (`qubes-core-admin/qubes/api/admin.py:2146` `QubesAdminAPI.vm_device_attach`) -> `load_device_info` (`admin.py:2089`) -> `USBDevice` (`qubes-app-linux-usb-proxy/qubesusbproxy/core3ext.py:118`).
    3. `admin.py:2152` calls `self.fire_event_for_permission(device=dev, mode=assignment.mode.value, options=assignment.options)` with `mode="manual"`.
    4. `qubes-core-admin/qubes/ext/admin.py:242-265` (`AdminExtension.on_device_attach`) parses `dest.devices_denied` via `DeviceInterface.from_str_bulk(dest.devices_denied)` (whose entries are forced to strictly 7-char lowercase hex/`*` by `_setter_denied_list` at `qubes-core-admin/qubes/vm/qubesvm.py:165`), iterates `devint in device.interfaces`, and checks `pattern.matches(devint)` (`qubes/ext/admin.py:262`).
    5. `device.interfaces` calls `USBDevice._load_interfaces_from_qubesdb` (`qubesusbproxy/core3ext.py:245-261`), which runs `self._sanitize(ifc, safe_chars=string.hexdigits)` (permitting arbitrary length and uppercase `A-F`) and passes the result to `DeviceInterface(..., devclass="usb")` (`qubes-core-admin/qubes/device_protocol.py:748-763`, which logs a warning to stderr when `len(ifc_padded) > 6` without rejecting or truncating, and preserves uppercase hex).
    6. `DeviceInterface.matches` (`qubes-core-admin/qubes/device_protocol.py:918-937`) compares `pattern` and `candidate`.

- **Attacker control, vulnerable code, and failure mode:**
  - Attacker controls the raw bytes of `/qubes-usb-devices/<port>/interfaces` in `sys-usb`'s QubesDB.
  - Vulnerable code (`qubes-core-admin/qubes/device_protocol.py:918-937`):
    ```python
    def matches(self, other: "DeviceInterface") -> bool:
        """
        Check if this `DeviceInterface` (pattern) matches given one.

        The matching is done character by character using the string
        representation (`repr`) of both objects. A wildcard character (`'*'`)
        in the pattern (i.e., `self`) can match any character in the candidate
        (i.e., `other`).
        The two representations must be of the same length.
        """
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
  - What goes wrong:
    1. **Length-mismatch fail-open (`line 930`):** Any `devices_denied` pattern validated by `_setter_denied_list` (`qubes/vm/qubesvm.py:165`) has length 7, including the USB catch-all `u******` and the all-devices catch-all `*******` (`DeviceCategory.Other`, commented at `device_protocol.py:694` as `# also matches all devices, if used to block`). When `sys-usb` supplies a >6-hex-digit interface (e.g., `0301010`), `repr(other)` is `u0301010` (length 8). `len(pattern) != len(candidate)` evaluates to `True` and `matches()` returns `False`, bypassing every 7-character deny pattern including `u******` and `*******`. Unlike class-specific spoofing (where a compromised `sys-usb` could report a valid 6-hex-digit code like `ff0000`), a backend cannot evade `u******` or `*******` with any well-formed 6-hex-digit interface because `devclass="usb"` is fixed by `USBDevice` in dom0.
    2. **Case-sensitive comparison (`line 934`):** `_setter_denied_list` rejects uppercase hex (`[0123456789abcdef\*]{6}`), whereas `DeviceInterface.__init__` accepts `string.hexdigits` (`0-9a-fA-F`) without lowercasing. Supplying uppercase hex digits (e.g., `0B0000` -> `u0B0000`, `0E0100` -> `u0E0100`, `E00101` -> `uE00101`) causes `patt != cand` to return `False` against lowercase deny rules such as `u0b****` (Smart Card Readers), `u0e****` (Camera), and `ue0****` (Network/Bluetooth).
    3. Related out-of-chunk factor in `qubesusbproxy/core3ext.py:255-260`: writing `b":"` produces an empty list `[]`, also skipping the `for devint in device.interfaces:` loop in `on_device_attach`.

- **Preconditions under Qubes OS defaults and unverified assumptions:**
  - `devices_denied` defaults to `""` on both `AdminVM` (`qubes/vm/adminvm.py:113`) and `QubesVM` (`qubes/vm/qubesvm.py:1060`), so the user/administrator must have configured `devices_denied` on the destination qube (an explicit opt-in hardening control).
  - Requires a compromised `sys-usb` (or another backend VM supplying untrusted QubesDB interface codes) and a manual attach action (`mode="manual"`) initiated from dom0/UI.
  - Note: if the unmerged PR `qubes-app-linux-usb-proxy#66` is later applied in `core3ext.py`, `USBDevice._load_interfaces_from_qubesdb` would convert non-6-lowercase-hex strings to `DeviceInterface.unknown()` (`?******`), which would block `*******` bypasses on USB but would still convert malformed USB entries to `?******` (bypassing `u******`!) unless `DeviceInterface.__init__`/`DeviceInterface.matches` in `qubes-core-admin` itself enforces the 7-char lowercase invariant and/or fails closed on invalid lengths.

- **Decisive verification observation:**
  - Configure a target qube with `devices_denied` set to `u******` (and separately `*******`, and `u0b****`).
  - Expose a USB device from a backend qube whose `/qubes-usb-devices/<port>/interfaces` contains `:0301010:` (7 hex chars) and `:0B0000:` (uppercase hex).
  - Verify that manual `admin.vm.device.usb.Attach` (`mode="manual"`) passes `AdminExtension.on_device_attach` without raising `PermissionDenied` before the fix, and raises `PermissionDenied` after enforcing lowercase 6-hex-digit normalization/rejection in `DeviceInterface` and fail-closed/case-normalized matching in `DeviceInterface.matches`.

- **Duplicate check (`history.tsv` and `ref/tracker/`):**
  - **Partially related, distinct / unfixed in `qubes-core-admin`:**
    - `QubesOS/qubes-issues#11323` (`RETRACTED-19`) concerned `mode="auto-attach"` skipping `on_device_attach` and `sys-gui` `backend_domain` authorization; closed as intended behavior and distinct from this manual-attach `DeviceInterface.matches` flaw.
    - `U2-01` (`QubesOS/qubes-issues#11339` / unmerged PR `qubes-app-linux-usb-proxy#66`) addressed non-hex characters causing `ProtocolError` DoS in `qubesusbproxy/core3ext.py` and retracted a generic "`devices_denied` bypass" claim on the ground that the backend chooses what interface class it reports. Neither `#11339` nor `qubes-app-linux-usb-proxy#66` patched `qubes-core-admin/qubes/device_protocol.py`, nor did they account for bypassing catch-all `u******`/`*******` rules (which a valid 6-hex interface cannot evade) or case-sensitive matching in `DeviceInterface.matches`.

- **Comparison with `r43`:**
  - **Same vulnerable code in `r43`:** `qubes-core-admin/qubes/device_protocol.py:915-934` (`DeviceInterface.matches`) and `qubes-core-admin/qubes/ext/admin.py:209-232` (`AdminExtension.on_device_attach`) are byte-for-byte identical in `r43`.

- **Cross-repo variant check (`qubesidx.py`):**
  - `qubesidx.py similar r44:qubes-core-admin/qubes/device_protocol.py:DeviceInterface.matches`: checked hits:
    - `qubes-core-admin/qubes/device_protocol.py:DeviceInterface.__eq__` (`829-832`): also compares `repr(self) == repr(other)` case-sensitively, so uppercase/lowercase duplicates behave inconsistently with `_setter_denied_list`.
    - `qubes-core-admin/qubes/device_protocol.py:DeviceAssignment.matches` (`1561-1573`): checked clean (exact `devclass`/`backend_domain`, one-way `*` wildcard).
    - `qubes-core-qrexec/qrexec/policy/parser.py:match_strings` (`231-244`), `DispVM.match` (`606-613`), `Rule.is_match` (`1594-1605`), `VMToken.match` (`358-370`), `WildcardVM.match` (`474-481`): checked clean (exact VM name/UUID matching, no fixed-length pattern bypass).
  - `qubesidx.py query --tree r44 "wildcard pattern match device interface denied list length case sensitive"`: checked hits:
    - `qubes-core-admin/qubes/vm/qubesvm.py:_setter_denied_list` (`147-174`): strictly enforces `^([bump\*][0123456789abcdef\*]{6})*$`, confirming the invariant mismatch with `DeviceInterface.__init__` and `DeviceInterface.matches`.
    - `qubes-core-admin/qubes/api/admin.py:vm_device_denied_list` (`2232-2249`), `vm_device_denied_add` (`2251-2288`), `vm_device_denied_remove` (`2290-2332`): use `DeviceInterface.from_str_bulk` (enforcing multiple of 7) and `_setter_denied_list`.
    - `qubes-core-admin/qubes/ext/admin.py:AdminExtension.on_device_attach` (`236-265`): direct caller of `pattern.matches(devint)`.
    - `qubes-core-admin/qubes/ext/block.py:BlockDevice.interfaces` (`195-202`): returns constant `"******"` (length 6, clean).

- **Confidence:** `medium` — the length-mismatch bypass of `u******`/`*******` and case-sensitive bypass of `u0b****`/`u0e****`/`ue0****` are directly verified against the `r44` code, but exploitability requires the opt-in `devices_denied` property to be configured on the target qube plus a compromised `sys-usb` (or uppercase-hex backend) and a manual attach.

---

## LEAD Q44-G-0095-02 | qubes-core-admin/qubes/device_protocol.py:1163 | DeviceInfo.serialize concatenates unvalidated variable-length interfaces, breaking client deserialization and smuggling spoofed interfaces

- **Trust boundary and call chain:**
  - Boundary: `USBVM (sys-usb) -> dom0 (qubesd) -> dom0 CLI/GUI widget or GuiVM (qubes-core-admin-client)`.
  - Call chain:
    1. Compromised `sys-usb` writes `/qubes-usb-devices/<port>/interfaces` in its `untrusted_qdb` with an interface encoding longer than 6 hex digits (e.g., 7 hex digits `:0301010:` or 13 hex digits `:080650b000000:`).
    2. Dom0 CLI (`qvm-device usb list`), Qubes Devices tray widget, or GuiVM calls `admin.vm.device.usb.Available` (`qubes-core-admin/qubes/api/admin.py:1895-1926` `vm_device_available`).
    3. `admin.py:1922` calls `dev.serialize().decode()`, invoking `DeviceInfo.serialize` (`qubes-core-admin/qubes/device_protocol.py:1138-1178`).
    4. `DeviceInfo.serialize` (`device_protocol.py:1163-1165`) joins `repr(ifc)` for all `self.interfaces` into a single undelimited `interfaces='...'` wire field.
    5. The client (`qubes-core-admin-client` sharing `device_protocol.py`) parses the response via `DeviceInfo.deserialize` (`1180-1204`) -> `DeviceInfo._deserialize` (`1206-1243`) -> `DeviceInterface.from_str_bulk` (`804-821`), which splits the string into fixed 7-character chunks and raises `QubesValueError` if `len(interfaces) % 7 != 0`.

- **Attacker control, vulnerable code, and failure mode:**
  - Attacker controls the length and hex content of each colon-delimited element of `/qubes-usb-devices/<port>/interfaces` in `sys-usb`'s QubesDB.
  - Vulnerable code (`qubes-core-admin/qubes/device_protocol.py:1163-1165`):
    ```python
        properties += b" " + DeviceSerializer.pack_property(
            "interfaces", "".join(repr(ifc) for ifc in self.interfaces)
        )
    ```
  - What goes wrong:
    1. **Client-side metadata DoS (`len(repr(ifc)) % 7 != 0`):** With a 7-hex-digit USB interface (`0301010`), `repr(ifc)` is `u0301010` (length 8). `DeviceInfo.serialize` transmits `interfaces='u0301010'`. When the client runs `DeviceInfo.deserialize`, `DeviceInterface.from_str_bulk("u0301010")` raises `QubesValueError` (`8 % 7 != 0`), and `DeviceInfo.deserialize` (`device_protocol.py:1200-1202`) catches the exception and degrades the entire device to `UnknownDevice`, wiping out vendor, product, name, serial, attachment, and interface information in the UI/CLI.
    2. **Dom0-vs-client interface parser differential and UI/category smuggling (`len(repr(ifc)) == 14`, i.e., 13 hex digits):** With a 13-hex-digit USB interface such as `080650b000000` (note `b` is a valid hex digit and is also the `DeviceInterface` prefix for `block`), `DeviceInfo.serialize` emits `interfaces='u080650b000000'` (length 14, divisible by 7). On the client side, `DeviceInterface.from_str_bulk` silently splits this single USB interface into **two** `DeviceInterface` objects: `u080650` (`DeviceCategory.USB_Storage`) and `b000000` (`DeviceCategory.Block_Storage`), causing the Qubes Devices widget and `DeviceInfo.description` to display the device as a benign `USB_Storage` device. Meanwhile, in dom0 `qubesd`, the device holds a single 14-character `DeviceInterface("u080650b000000")` that evaluates to `DeviceCategory.Other` and bypasses every 7-character `devices_denied` rule (`u08****`, `u******`, `*******`) in `DeviceInterface.matches` (`LEAD Q44-G-0095-01`).

- **Preconditions under Qubes OS defaults and unverified assumptions:**
  - Requires a compromised `sys-usb` writing crafted `/qubes-usb-devices/<port>/interfaces` entries in QubesDB.
  - Exploitable under default Qubes OS settings for client listing corruption (`UnknownDevice`) and client-side UI/category smuggling; combining with `devices_denied` bypass requires `devices_denied` to be configured on the target qube.
  - Note: `qubes-core-admin-client` is not in the `r44` tree directory, though `device_protocol.py:29-31` documents that the file is shared verbatim between `qubes-core-admin` and `qubes-core-admin-client` and the same `DeviceInfo.deserialize` / `DeviceInterface.from_str_bulk` code is present in `qubes-core-admin/qubes/device_protocol.py:804-821, 1180-1243`.

- **Decisive verification observation:**
  - Populate `/qubes-usb-devices/<port>/interfaces` with `:0301010:` (7 hex chars) and `:080650b000000:` (13 hex chars), invoke `admin.vm.device.usb.Available` (calling `DeviceInfo.serialize`), and pass the returned line into `DeviceInfo.deserialize`.
  - Before the fix: the 7-hex-char entry deserializes as `UnknownDevice` (losing all metadata), and the 13-hex-char entry deserializes into two interfaces (`[u080650, b000000]`) with description category `USB_Storage` while dom0's `DeviceInterface.matches` returns `False` for `u08****`, `u******`, and `*******`.
  - After the fix (rejecting/normalizing non-6-char interface encodings in `DeviceInterface.__init__` and validating 7-char `repr(ifc)` invariants in `DeviceInfo.serialize`): malformed entries never emit non-7-char wire elements and dom0 and client parse identical interface sets.

- **Duplicate check (`history.tsv` and `ref/tracker/`):**
  - **New in `qubes-core-admin/qubes/device_protocol.py`:**
    - `U2-01` (`qubes-issues#11339` / unmerged `qubes-app-linux-usb-proxy#66`) addressed non-hex characters causing `ProtocolError` in `qubesusbproxy/core3ext.py`, not the variable-length serialization/smuggling differential in `DeviceInfo.serialize:1164`.
    - `tracker/audit/phase1/core-admin.md` (`L5`) documented trailing-`=` ambiguity in `DeviceSerializer.serialize_str:224` (chunk Q44-G-0094), which is a different framing bug.

- **Comparison with `r43`:**
  - **Same vulnerable code in `r43`:** `qubes-core-admin/qubes/device_protocol.py:1142-1144` (`DeviceInfo.serialize`) is identical in `r43`.

- **Cross-repo variant check (`qubesidx.py`):**
  - `qubesidx.py similar r44:qubes-core-admin/qubes/device_protocol.py:DeviceInfo.serialize`: checked hits:
    - `qubes-core-admin/qubes/device_protocol.py:VirtualDevice.serialize` (`660-674`) and `DeviceAssignment.serialize` (`1498-1516`): pack individual fields via `pack_property`, do not concatenate fixed-width interface arrays.
    - `qubes-core-admin/qubes/ext/block.py:BlockDevice.serialize` (`173-188`): calls `super().serialize()` and appends `_size` (integer string); `BlockDevice.interfaces` (`195-202`) is constant `******`.
    - `qubes-core-admin/qubes/device_protocol.py:DeviceInfo._deserialize` (`1206-1243`): client-side counterpart calling `DeviceInterface.from_str_bulk`.
  - `qubesidx.py query --tree r44 "serialize device interfaces concatenate fixed width chunk parse bulk"`: checked hits:
    - `qubes-core-admin/qubes/device_protocol.py:DeviceInterface.from_str_bulk` (`803-821`) and `DeviceInterface.__init__` (`748-786`): root invariant mismatch (`__init__` allows >6 chars while `from_str_bulk` splits strictly by 7).
    - `qubes-app-linux-usb-proxy/qubesusbproxy/core3ext.py:USBDevice.interfaces` (`223-234`) and `_load_interfaces_from_qubesdb` (`245-261`): feeds unbounded hex strings into `DeviceInterface`, and also concatenates `repr(ifc)` into `USBDevice.device_id` (`core3ext.py:406`).

- **Confidence:** `medium` — directly reproduced in Python against `r44` `DeviceInfo.serialize` -> `DeviceInfo.deserialize`, showing both `UnknownDevice` degradation and 13-hex-char dual-interface smuggling; security severity is bounded because the attacker must already control `sys-usb` (impact is UI/client spoofing, client listing DoS, and pairing with `LEAD Q44-G-0095-01` to evade `devices_denied`).

---

## LEAD Q44-G-0095-03 | qubes-core-admin/qubes/device_protocol.py:1533 | DeviceAssignment._deserialize passes untrusted frontend_domain to unscoped app.domains lookup before permission checks

- **Trust boundary and call chain:**
  - Boundary: `scoped Admin API caller (e.g., limited GuiVM or management qube) -> dom0 (qubesd)`.
  - Call chain:
    1. Caller invokes `admin.vm.device.<devclass>.Assign` (`qubes-core-admin/qubes/api/admin.py:2050-2068`) or `admin.vm.device.<devclass>.Attach` (`qubes-core-admin/qubes/api/admin.py:2146-2160`) on a permitted destination VM `self.dest` with `untrusted_payload` containing `frontend_domain='<target_vm_name>'` (for example, `frontend_domain='vault'`).
    2. **Before** calling `self.fire_event_for_permission(...)` (`admin.py:2058` / `2152`), both handlers call `DeviceAssignment.deserialize(untrusted_payload, expected_device=dev)` (`admin.py:2054` / `2149`).
    3. `DeviceAssignment.deserialize` (`qubes-core-admin/qubes/device_protocol.py:1518-1531`) calls `DeviceAssignment._deserialize` (`device_protocol.py:1533-1559`) and converts any raised exception into `ProtocolError(str(exc))` (`device_protocol.py:1529-1530`), which `QubesDaemonProtocol.respond` (`qubes/api/__init__.py:482-494`) returns verbatim over the wire to the caller.
    4. `DeviceAssignment._deserialize` (`device_protocol.py:1559`) passes `**properties` directly to `DeviceAssignment.__init__` (`device_protocol.py:1288-1303`), which sets `self.frontend_domain = frontend_domain` (`device_protocol.py:1303`).
    5. `DeviceAssignment.frontend_domain.setter` (`device_protocol.py:1444-1454`) directly executes `self.backend_domain.app.domains[frontend_domain]` (`device_protocol.py:1451`) with no scope or authorization check.

- **Attacker control, vulnerable code, and failure mode:**
  - Attacker controls the entire `untrusted_payload` bytes passed to `admin.vm.device.<devclass>.Assign` or `Attach` (which qrexec policy does not inspect, even when qrexec policy pins `self.arg` and `dest`).
  - Vulnerable code (`qubes-core-admin/qubes/device_protocol.py:1533-1559` and `1444-1454`):
    ```python
    @classmethod
    def _deserialize(
        cls,
        untrusted_serialization: bytes,
        expected_device: VirtualDevice,
    ) -> "DeviceAssignment":
        """
        Actually deserializes the object.
        """
        properties, options = DeviceSerializer.unpack_properties(
            untrusted_serialization
        )
        properties["options"] = options

        DeviceSerializer.parse_basic_device_properties(
            expected_device, properties
        )

        expected_device = expected_device.clone(
            device_id=properties["device_id"]
        )
        # we do not need port, we need device
        del properties["port"]
        del properties["device_id"]
        properties["device"] = expected_device

        return cls(**properties)
    ```
    ```python
    @frontend_domain.setter
    def frontend_domain(self, frontend_domain: Optional[Union[str, QubesVM]]):
        """Which domain the device is attached/assigned to."""
        if isinstance(frontend_domain, str):
            if not self.backend_domain:
                raise ProtocolError("Cannot determine backend domain")
            self.__frontend_domain: Optional[QubesVM] = (
                self.backend_domain.app.domains[frontend_domain]
            )
        else:
            self.__frontend_domain = frontend_domain
    ```
  - What goes wrong:
    1. **Cross-scope VM-name existence oracle:** Even if qrexec policy strictly pins both `dest` and `self.arg` (so the caller cannot probe arbitrary VM names via `dest` or `backend_domain` in `self.arg`), and even if `dest` is halted or `fire_event_for_permission` denies the call, supplying `frontend_domain='<candidate>'` in `untrusted_payload` tests whether `<candidate>` exists in dom0's `app.domains`:
       - If `<candidate>` does not exist, `app.domains[frontend_domain]` raises `KeyError('<candidate>')`, which `DeviceAssignment.deserialize` wraps into `ProtocolError("'<candidate>'")` and sends back to the caller.
       - If `<candidate>` exists, `deserialize` succeeds and execution reaches downstream checks (such as `QubesVMNotRunningError` on a halted `dest`, `PermissionDenied` from `on_device_attach`, or `ValueError` for `mode='manual'` on `Assign`), yielding a distinct response with zero state mutation.
    2. **Forged `frontend_domain` persisted in memory on `self.dest`:** On a permitted `admin.vm.device.<devclass>.Assign` call, neither `DeviceAssignment._deserialize` nor `vm_device_assign` (`admin.py:2050-2068`) checks or resets `assignment.frontend_domain = self.dest`. A caller passing `frontend_domain='dom0'` (or any other existing VM) stores a `DeviceAssignment` in `self.dest.devices[devclass]` whose `frontend_domain` is `dom0` (until `qubesd` restarts). Subsequent `admin.vm.device.<devclass>.Assigned` calls (`DeviceAssignment.serialize`, `device_protocol.py:1506-1509`) then emit `frontend_domain='dom0'` for `self.dest`'s assignment, and `DeviceAssignment.attached` (`1464`) evaluates attachment against the forged domain instead of `self.dest`.

- **Preconditions under Qubes OS defaults and unverified assumptions:**
  - Ordinary unprivileged AppVMs do not have qrexec permission to call `admin.vm.device.*.Assign` or `Attach` under Qubes OS defaults.
  - Requires an opt-in scoped Admin API caller (such as a limited GUI domain or management qube granted `admin.vm.device.<devclass>.Assign` or `Attach` for at least one qube in its scope, with `self.arg` resolving to a non-wildcard `backend_domain`).

- **Decisive verification observation:**
  - From a qube with qrexec permission for `admin.vm.device.usb.Attach` or `Assign` against a single halted VM in its scope (and no permission to list out-of-scope VMs), send `untrusted_payload` containing `frontend_domain='<existing-out-of-scope-vm>'` versus `frontend_domain='<nonexistent-vm>'`.
  - Before the fix: the nonexistent name returns `ProtocolError` containing the missing VM name, while the existing out-of-scope VM passes deserialization and returns a different error (`QubesVMNotRunningError` / `PermissionDenied` / transport abort on `ValueError`); and a successful `Assign` with `frontend_domain='dom0'` causes `admin.vm.device.<devclass>.Assigned` to report `frontend_domain='dom0'`.
  - After the fix (`DeviceAssignment._deserialize` rejecting or stripping untrusted `frontend_domain`, or `vm_device_assign`/`vm_device_attach` validating `frontend_domain` against `self.dest` only): both existing and nonexistent out-of-scope names produce identical `ProtocolError` responses without touching `app.domains`, and stored assignments always carry `self.dest` as `frontend_domain`.

- **Duplicate check (`history.tsv` and `ref/tracker/`):**
  - **New:** Searched `history.tsv` and `/srv/lanes/qubeswave/ref/tracker/` (`advisories/`, `audit/`, `docs/`). Zero prior references to `frontend_domain` in `DeviceAssignment._deserialize` or `DeviceAssignment.frontend_domain.setter`. Prior limited-GuiVM advisories `ADV:89` (`admin.pool.volume.List` / `admin.vm.Stats`), `ADV:92` (`qubes-issues#11423`, Salt local device policy), and `RETRACTED-19` (`qubes-issues#11323`) all targeted different endpoints and mechanisms.

- **Comparison with `r43`:**
  - **Same vulnerable code in `r43`:** `qubes-core-admin/qubes/device_protocol.py:1434-1444` (`DeviceAssignment.frontend_domain.setter`), `qubes-core-admin/qubes/device_protocol.py:1523-1549` (`DeviceAssignment._deserialize`), and `qubes-core-admin/qubes/api/admin.py:1562-1580, 1653-1667` (`vm_device_assign`, `vm_device_attach`) have the exact same vulnerable code in `r43`.

- **Cross-repo variant check (`qubesidx.py`):**
  - `qubesidx.py similar r44:qubes-core-admin/qubes/device_protocol.py:DeviceAssignment._deserialize` and `DeviceAssignment.frontend_domain:1444`: checked hits:
    - `qubes-core-admin/qubes/device_protocol.py:DeviceInfo._deserialize` (`1206-1243`): uses `app.domains.get_blind(...)` (does not raise `KeyError` on nonexistent VMs) and is not called by `qubesd` Admin API endpoints.
    - `qubes-core-admin/qubes/device_protocol.py:DeviceSerializer.parse_basic_device_properties` (`165-217`): validates `backend_domain`, `port_id`, `devclass`, `device_id` against `expected_device`, does not inspect `frontend_domain`.
    - `qubes-core-admin/qubes/ext/pci.py:PCIDevice.frontend_domain` (`358-362`): read-only property querying libvirt attached devices, clean.
    - `qubes-app-linux-usb-proxy/qubesusbproxy/core3ext.py:DeviceInfo.frontend_domain` (`76-78`): read-only legacy compatibility shim, clean.
  - `qubesidx.py query --tree r44 "deserialize untrusted payload domain lookup before permission check frontend_domain"`: checked hits:
    - `qubes-core-admin/qubes/device_protocol.py:DeviceAssignment.frontend_domain` (`1439-1454`), `Port.backend_domain` (`366-369`), `VirtualDevice.backend_domain` (`462-465`): only `DeviceAssignment.frontend_domain.setter` resolves an unvalidated string from `untrusted_payload` against `app.domains`.
    - Note related Admin API behavior outside this chunk: `qubes/api/admin.py:2084` (`load_device_info`) calls `VirtualDevice.from_qarg(self.arg, devclass, self.app.domains)` before `fire_event_for_permission`, which performs a similar `app.domains` lookup on `backend_domain` when `self.arg` is not restricted by qrexec policy, whereas `frontend_domain` bypasses even a strict argument-pinned qrexec policy because it travels inside `untrusted_payload`.

- **Confidence:** `medium` — directly verified in Python against `r44` `DeviceAssignment.deserialize`, and completely unpatched on both `r43` and `r44`; impact is bounded to an opt-in scoped Admin API caller (VM-name existence oracle + in-memory `frontend_domain` state corruption on `dest`'s assignments).
