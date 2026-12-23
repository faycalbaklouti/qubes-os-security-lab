# Security Audit Findings: Q43-D-0045 (`qubes-core-admin/qubes/device_protocol.py:873-1563`)

## LEAD Q43-D-0045-01 | qubes-core-admin/qubes/device_protocol.py:915 | `DeviceInterface.matches` fails open on >7-char, uppercase-hex, and unknown/wildcard candidate interfaces, bypassing `devices_denied` (including `u******` and `*******`)

- **Trust boundary:** `USBVM (sys-usb) -> dom0 (qubesd) / victim AppVM`
- **Call chain:**
  1. Untrusted `sys-usb` writes `/qubes-usb-devices/<port>/interfaces` in QubesDB.
  2. `QubesAdminAPI.vm_device_attach` (`qubes-core-admin/qubes/api/admin.py:1655`) calls `self.load_device_info("usb", check_qarg=True)` (`admin.py:1581-1610`), obtaining a `USBDevice`.
  3. `vm_device_attach` fires `admin-permission:admin.vm.device.usb.Attach` (`admin.py:1659`) -> `AdminExtension.on_device_attach` (`qubes-core-admin/qubes/ext/admin.py:210-232`).
  4. `on_device_attach` parses `dest.devices_denied` with `DeviceInterface.from_str_bulk` (`ext/admin.py:216`), iterates `device.interfaces` (`ext/admin.py:228`) -> `USBDevice._load_interfaces_from_qubesdb` (`qubes-app-linux-usb-proxy/qubesusbproxy/core3ext.py:244-262`) -> `DeviceInterface(self._sanitize(ifc, safe_chars=string.hexdigits), devclass="usb")` (`device_protocol.py:740-754`), and evaluates `if pattern.matches(devint):` (`ext/admin.py:229` -> `device_protocol.py:915-934`).
- **Attacker-controlled input:** The raw QubesDB value `/qubes-usb-devices/<port>/interfaces` in `sys-usb` (any colon-delimited hex sequences, arbitrary length, upper- or lowercase `0-9a-fA-F`, empty/missing value, or fewer than 6 hex digits).
- **Vulnerable code (`qubes-core-admin/qubes/device_protocol.py:915-934`):**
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
- **What goes wrong:** Every deny rule stored in `dest.devices_denied` is enforced by `_setter_denied_list` (`qubes-core-admin/qubes/vm/qubesvm.py:155`) to be strictly 7 characters and lowercase (`^([bump\*][0123456789abcdef\*]{6})*$`). By contrast, `USBDevice._load_interfaces_from_qubesdb` passes `string.hexdigits` (which allows uppercase `A-F` and any length) into `DeviceInterface.__init__` (`device_protocol.py:740-754`), which only prints a warning to stderr when `len > 6` and right-pads strings of length `< 6` with `*`, or returns `DeviceInterface.unknown()` (`?******`) when empty/missing. Consequently, `DeviceInterface.matches` fails open in three distinct ways:
  1. **Length mismatch (`line 927-928`):** Any interface with more than 6 hex digits produces `len(candidate) >= 8 != 7 == len(pattern)`, causing `matches()` to return `False` for **every** denied pattern, including `u******` (deny all USB devices) and `*******` (`DeviceCategory.Other`, intended to block all devices of any class). Using 13 hex digits (producing a 14-char `repr` whose length is a multiple of 7) also deserializes cleanly on admin clients via `from_str_bulk` (see LEAD Q43-D-0045-02).
  2. **Case sensitivity (`line 932`):** Uppercase hex digits (`A-F`, e.g. `0E0100`, `E00101`, `0B0000`) do not match lowercase deny patterns (`u0e****` Camera, `ue00101` Bluetooth, `u0b****` Smart Card Readers, `ue0****` Wireless/Network).
  3. **Unknown/wildcard candidate characters (`line 932`):** A candidate of `?******` (returned when `/interfaces` is absent/empty, and also returned for malformed entries after the `qubes-app-linux-usb-proxy#66` fix) does not match `u******` (because `'u' != '?'`), and a short candidate padded with `*` (e.g. `u0301**`) does not match `u03**01` (Keyboard).
- **Preconditions under Qubes OS defaults & unverified assumptions:**
  - `devices_denied` defaults to `""` on newly created VMs (`qubes/vm/qubesvm.py:948`, `qubes/vm/adminvm.py:82`), so this only affects VMs where a user/admin configured `devices_denied` (such as `u******` or `*******` on `vault`).
  - Manual attachment via `admin.vm.device.usb.Attach` still requires an authorized caller (dom0 user / GuiVM) to initiate the manual attach.
  - Note on Qubes threat-model intent: in `QubesOS/qubes-issues#11323`, marmarek clarified that `devices_denied` is designed as a guardrail against accidentally attaching a device manually in the UI rather than a general security boundary against API callers, and `U2-01` noted that a compromised `sys-usb` can already lie about class-specific USB interfaces (e.g., declaring storage instead of keyboard). However, `u******` and `*******` cannot be bypassed by any valid 6-char USB class code; they are bypassed solely because `DeviceInterface.matches` fails open on length != 7 and `?******`.
- **Decisive verification observation:** Configure a target VM with `devices_denied` set to `*******` (and separately `u******` and `u0e****`). With a `USBDevice` whose QubesDB `/interfaces` entry is a 7- or 13-hex-digit string (against `*******`/`u******`), an empty string producing `?******` (against `u******`), or an uppercase hex string `0E0100` (against `u0e****`), verify that `AdminExtension.on_device_attach` permits `admin.vm.device.usb.Attach` without raising `PermissionDenied` before a fix and raises `PermissionDenied` after normalizing/failing closed in `DeviceInterface.matches` (and rejecting/normalizing invalid lengths/case in `DeviceInterface`).
- **Duplicate check (`history.tsv` and `ref/tracker/`):** **New** (partially adjacent to `U2-01` and `#11323`). `QubesOS/qubes-issues#11323` (`RETRACTED-19`) covered `mode='auto-attach'` bypassing `devices_denied` and missing `backend_domain` checks, not `DeviceInterface.matches`. `U2-01` (`qubes-issues#11339` / `qubes-app-linux-usb-proxy#66`) fixed non-hex crashes in `USBDevice._load_interfaces_from_qubesdb` by mapping malformed values to `?******`, and did not touch `DeviceInterface.matches` (which still fails open on `?******` against `u******`, and on stock `r43`/`r44` fails open on >6-hex-digit strings against `*******`, uppercase `A-F`, and `<6`-hex-digit strings).
- **`r44` status:** **Present identically in `r44`** (`qubes-core-admin/qubes/device_protocol.py:918-937`, `qubes-core-admin/qubes/ext/admin.py:242-265`, and `qubes-app-linux-usb-proxy/qubesusbproxy/core3ext.py:245-262`).
- **Cross-repo variant check:**
  - `qubesidx.py similar r43:qubes-core-admin/qubes/device_protocol.py:DeviceInterface.matches -k 10`: checked `DeviceInterface.__eq__` (`device_protocol.py:829-832`, exact repr equality), `DeviceAssignment.matches` (`device_protocol.py:1551-1563`, strict wildcard only on `self`, clean), and `qrexec/policy/parser.py:match_strings` (`223-236`, exact string/UUID equality, clean).
  - `qubesidx.py query "wildcard pattern matches device interface denied list length case sensitive" -k 8`: checked `_setter_denied_list` (`r44:qubes/vm/qubesvm.py:147-174`, confirms patterns are strictly 7-char lowercase), `AdminExtension.on_device_attach` (`r44:qubes/ext/admin.py:236-265`, sole caller of `DeviceInterface.matches`, fails open when `device.interfaces` is empty or `matches()` returns `False`), and `DeviceInterface.from_str_bulk` (`r44:device_protocol.py:803-821`, enforces multiple-of-7 chunks).
- **Confidence:** `medium` — the fail-open matching defects (bypassing even `*******` and `u******`) are deterministic and confirmed in both `r43` and `r44`, but exploitation requires non-default `devices_denied` configuration plus a user/caller manually attaching the USB device, and maintainers treat `devices_denied` primarily as a UI accident-prevention guardrail rather than a hard isolation boundary.

---

## LEAD Q43-D-0045-02 | qubes-core-admin/qubes/device_protocol.py:1137 | `DeviceInfo.serialize` double-fetches uncached `self.attachment` (QubesDB TOCTOU `AttributeError`) and emits unvalidated >7-char `interfaces` (client `UnknownDevice` DoS / parser differential)

- **Trust boundary:** `USBVM (sys-usb) -> dom0 (qubesd) / admin clients (qvm-device, qvm-usb, GUI Devices widget)` (and `AppVM -> dom0` for block device attachment race)
- **Call chain:**
  1. Untrusted `sys-usb` controls `/qubes-usb-devices/<port>/connected-to` and `/qubes-usb-devices/<port>/interfaces` in QubesDB.
  2. Any caller invokes `admin.vm.device.usb.Available` (`qubes-core-admin/qubes/api/admin.py:1414-1438`) -> `dev.serialize()` (`admin.py:1433` -> `DeviceInfo.serialize` at `device_protocol.py:1119-1159`).
  3. Line 1137 evaluates `if self.attachment:` -> `USBDevice.attachment` (`qubes-app-linux-usb-proxy/qubesusbproxy/core3ext.py:354-386`) -> `untrusted_qdb.read(self._qdb_path + "/connected-to")`; line 1139 evaluates `self.attachment.name`, invoking `USBDevice.attachment` a second time.
  4. Line 1143 concatenates `"".join(repr(ifc) for ifc in self.interfaces)` without enforcing 7-character framing; admin clients deserialize the line via `DeviceInfo.deserialize` (`device_protocol.py:1161-1185`) -> `DeviceInfo._deserialize` (`1210-1212`) -> `DeviceInterface.from_str_bulk` (`796-814`).
- **Attacker-controlled input:** QubesDB keys `/qubes-usb-devices/<port>/connected-to` (toggled concurrently by `sys-usb`) and `/qubes-usb-devices/<port>/interfaces` (hex strings with length != 6).
- **Vulnerable code (`qubes-core-admin/qubes/device_protocol.py:1137-1144`):**
```python
        if self.attachment:
            properties += b" " + DeviceSerializer.pack_property(
                "attachment", self.attachment.name
            )

        properties += b" " + DeviceSerializer.pack_property(
            "interfaces", "".join(repr(ifc) for ifc in self.interfaces)
        )
```
- **What goes wrong:**
  1. **Uncached double-fetch TOCTOU (`lines 1137-1139`):** Neither `USBDevice.attachment` (`core3ext.py:354-386`) nor `BlockDevice.attachment` (`qubes/ext/block.py:235-248`) caches its lookup result. `DeviceInfo.serialize` reads `self.attachment` once in the `if` condition and a second time to access `.name`. If `sys-usb` clears or deletes `/qubes-usb-devices/<port>/connected-to` between the two QubesDB reads, the first read returns a `QubesVM` (truthy) and the second returns `None`, raising an unhandled `AttributeError: 'NoneType' object has no attribute 'name'` inside dom0 `qubesd` and aborting the `admin.vm.device.usb.Available` response. (On `BlockDevice`, it also doubles expensive per-VM libvirt XML parsing and can similarly crash if a block device detaches mid-call.)
  2. **Unvalidated `interfaces` concatenation framing (`lines 1142-1144`):** `DeviceInfo.serialize` joins `repr(ifc)` without verifying that each `DeviceInterface` is 7 characters. When `sys-usb` supplies a 7-hex-digit interface (e.g. `0301010` -> `u0301010`, len 8), `DeviceInfo.serialize` emits `interfaces='u0301010'`, causing `DeviceInterface.from_str_bulk` (`len % 7 != 0`) to raise `QubesValueError` in every admin client (`DeviceInfo.deserialize`), silently demoting the device to `UnknownDevice`. Conversely, when `sys-usb` supplies a 13-hex-digit interface (e.g. `080650b000000` -> `u080650b000000`, len 14), `DeviceInfo.serialize` emits a 14-char string that `from_str_bulk` on clients splits into two normal-looking 7-char interfaces (`u080650` USB Storage and `b000000` Block), while dom0 `DeviceInterface.matches` sees a single 14-char object and skips every `devices_denied` rule (parser differential with LEAD Q43-D-0045-01).
- **Preconditions under Qubes OS defaults & unverified assumptions:**
  - Reachable under stock Qubes OS 4.3 defaults from a compromised `sys-usb` whenever dom0 (`qvm-usb`, `qvm-device`, GUI Devices widget) or an authorized caller queries `admin.vm.device.usb.Available`.
  - The TOCTOU `AttributeError` is race-dependent (requires `sys-usb` clearing `connected-to` in the window between the two QubesDB reads) and causes a transient failure of that `Available` call rather than a persistent `qubesd` crash.
  - Note: `DeviceInfo.serialize` (`1126-1135`) also exposes the already-tracked `L5` trailing-`=` framing bug from `DeviceSerializer.serialize_str`/`unpack_properties` (chunk `Q43-D-0044`).
- **Decisive verification observation:** (a) With a `USBDevice` whose `attachment` property returns a `QubesVM` on the first read and `None` on the second read (modeling a concurrent QubesDB deletion of `/connected-to`), verify `DeviceInfo.serialize()` raises `AttributeError` before a fix and succeeds when `attachment = self.attachment` is bound once in a local variable. (b) With a `USBDevice` carrying a 13-hex-digit interface encoding (`080650b000000`), verify `DeviceInfo.serialize()` emits `interfaces='u080650b000000'`, which `DeviceInfo.deserialize()` parses as two 7-char interfaces while `DeviceInterface("*******").matches(...)` in dom0 returns `False`; and with a 7-hex-digit encoding (`0301010`), verify `DeviceInfo.deserialize()` falls back to `UnknownDevice`.
- **Duplicate check (`history.tsv` and `ref/tracker/`):** **New.** Neither the uncached `self.attachment` double-fetch TOCTOU nor the 14-char `interfaces` serialization parser differential appears in `history.tsv` or `ref/tracker/` (`U2-01` / `#11339` addressed non-hex characters crashing `DeviceInterface.__init__`; `L5` in `phase1/core-admin.md:118-125` addressed trailing-`=` in `DeviceSerializer.serialize_str`).
- **`r44` status:** **Present identically in `r44`** (`qubes-core-admin/qubes/device_protocol.py:1156-1163` and `qubes-app-linux-usb-proxy/qubesusbproxy/core3ext.py:245-262,363-391`).
- **Cross-repo variant check:**
  - `qubesidx.py similar r43:qubes-core-admin/qubes/device_protocol.py:DeviceInfo.serialize -k 10`: checked `BlockDevice.serialize` (`qubes/ext/block.py:165-180` — binds `size = self.size` once before checking `if size is not None:`, clean on `size` but inherits `super().serialize()`'s `self.attachment` double-fetch), `DeviceAssignment.serialize` (`device_protocol.py:1488-1506` — accesses cached `self.frontend_domain`, no double-fetch), and `VirtualDevice.serialize` (`660-674`, clean).
  - `qubesidx.py query "serialize device interfaces attachment double fetch untrusted qubesdb" -k 8`: checked `USBDevice.attachment` (`r44:core3ext.py:363-391`, confirms uncached `untrusted_qdb.read` on every access) and `USBDevice._load_interfaces_from_qubesdb` (`r44:core3ext.py:245-262`, confirms unvalidated length/case pass-through).
- **Confidence:** `medium` — directly reachable under Qubes OS defaults from `sys-usb` without custom policy, with deterministic client-deserialization disruption/parser differential and a confirmed double-fetch TOCTOU crash on `Available`, though impact is bounded to listing/UI disruption and transient RPC errors rather than code execution or persistent daemon failure.

---

## LEAD Q43-D-0045-03 | qubes-core-admin/qubes/device_protocol.py:1434 | `DeviceAssignment._deserialize` forwards untrusted `frontend_domain` to `frontend_domain` setter before permission checks (hidden-VM existence oracle and `Assign` `frontend_domain` spoofing)

- **Trust boundary:** `Restricted management/GuiVM qube (scoped admin.vm.device.*.Attach or .Assign caller) -> dom0 (qubesd)`
- **Call chain:**
  1. A VM permitted to invoke `admin.vm.device.<devclass>.Attach` (`qubes-core-admin/qubes/api/admin.py:1653-1667`) or `admin.vm.device.<devclass>.Assign` (`admin.py:1562-1579`) sends `untrusted_payload` containing `frontend_domain='<candidate_vm_name>'`.
  2. Before `self.fire_event_for_permission(...)` (`admin.py:1570` / `1659`), `vm_device_assign` and `vm_device_attach` call `DeviceAssignment.deserialize(untrusted_payload, expected_device=dev)` (`admin.py:1566` / `1656`) -> `DeviceAssignment._deserialize` (`device_protocol.py:1523-1549`).
  3. Line 1549 invokes `return cls(**properties)` -> `DeviceAssignment.__init__` (`device_protocol.py:1280-1295`), which assigns `self.frontend_domain = frontend_domain` (`line 1295`).
  4. `DeviceAssignment.frontend_domain` setter (`device_protocol.py:1434-1444`) executes `self.backend_domain.app.domains[frontend_domain]` (`line 1441`).
  5. If `<candidate_vm_name>` does not exist, `VMCollection.__getitem__` (`qubes/app.py:546`) raises `KeyError(frontend_domain)`, which `DeviceAssignment.deserialize` (`device_protocol.py:1519-1520`) catches and returns to the caller as `ProtocolError("'<candidate_vm_name>'")`.
- **Attacker-controlled input:** The `frontend_domain='...'` key-value pair inside `untrusted_payload` of `admin.vm.device.<devclass>.Attach` or `.Assign` (not inspected by qrexec policy).
- **Vulnerable code (`qubes-core-admin/qubes/device_protocol.py:1434-1444` and `1523-1549`):**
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
- **What goes wrong:**
  1. **Hidden-VM existence oracle:** Even when a qrexec policy strictly scopes a restricted caller to a single target VM (`dest`) and pins the qrexec argument (`+sys-usb+<port>+...`) while denying `admin.vm.List` on other qubes, sending `frontend_domain='<guess>'` in `untrusted_payload` causes `domains[frontend_domain]` to execute before `fire_event_for_permission`. Non-existent VMs immediately return `ProtocolError("'<guess>'")`, whereas existing VMs (including hidden qubes such as `vault` or `sys-whonix`) pass deserialization and reach permission/execution logic, returning a distinct error or succeeding. (Contrast `DeviceInfo._deserialize` at `device_protocol.py:1206`, which uses `domains.get_blind(...)` instead of `domains[...]`.)
  2. **Cross-VM `frontend_domain` state spoofing in `Assign`:** `vm_device_assign` (`admin.py:1566-1579`) and `DeviceCollection.assign` (`qubes/devices.py:229-266`) never validate or overwrite `assignment.frontend_domain` with `self.dest`. Passing `frontend_domain='dom0'` (or another VM name) stores a `DeviceAssignment` on `self.dest` whose in-memory `frontend_domain` points to the spoofed VM, causing `admin.vm.device.<devclass>.Assigned` (`admin.py:1483`) to serialize `frontend_domain='dom0'` until `qubesd` reloads `qubes.xml`.
- **Preconditions under Qubes OS defaults & unverified assumptions:**
  - Under default Qubes OS policies, `include/admin-local-rwx` is empty, so ordinary AppVMs cannot call `admin.vm.device.<devclass>.Attach` or `.Assign`. Triggering requires a policy granting a non-dom0 VM (e.g., a scoped management VM or restricted GuiVM) `Attach` or `Assign` permission on at least one VM while withholding global VM-listing visibility.
  - Note: if the policy also leaves `+arg` wildcarded (`*`), `load_device_info` -> `VirtualDevice.from_qarg` (`admin.py:1590`) already calls `self.app.domains[backend_name]`; this payload-based oracle bypasses even argument-pinned policies.
  - Note: `DeviceAssignment._deserialize` also allows `mode='auto-attach'` on `admin.vm.device.*.Attach`, which skips `AdminExtension.on_device_attach`; that behavior was previously reported in `QubesOS/qubes-issues#11323` and closed upstream as intended (`R: not applicable`), so it is excluded from this lead.
- **Decisive verification observation:** With a policy allowing a restricted caller `admin.vm.device.usb.Attach` (or `.Assign`) only for a pinned backend/port on target `work` (and no `admin.vm.List` access to `vault`), send `frontend_domain='vault'` vs `frontend_domain='no-such-vm'` in the payload and verify that before a fix `no-such-vm` returns `ProtocolError("'no-such-vm'")` while `vault` passes `DeviceAssignment.deserialize`; and on `Assign` with `mode='auto-attach' frontend_domain='dom0'`, verify `admin.vm.device.usb.Assigned` on `work` reports `frontend_domain='dom0'`. After a fix, `DeviceAssignment._deserialize` (or `vm_device_attach`/`vm_device_assign`) rejects or ignores untrusted `frontend_domain` (enforcing `self.dest`) without querying `app.domains` for arbitrary payload names.
- **Duplicate check (`history.tsv` and `ref/tracker/`):** **New.** Not reported in `history.tsv` or `ref/tracker/` (`#11323` covered `backend_domain` authorization and `mode='auto-attach'`, not `frontend_domain` oracle/spoofing).
- **`r44` status:** **Present identically in `r44`** (`qubes-core-admin/qubes/device_protocol.py:1444-1454,1534-1559`).
- **Cross-repo variant check:**
  - `qubesidx.py similar r43:qubes-core-admin/qubes/device_protocol.py:DeviceAssignment.frontend_domain:1434 -k 10`: checked `PCIDevice.frontend_domain` (`qubes/ext/pci.py:349-353`, read-only property querying libvirt attachments, clean) and `DeviceInfo.frontend_domain` (`qubesusbproxy/core3ext.py:77-79`, legacy read-only alias, clean).
  - `qubesidx.py query "deserialize untrusted payload app domains lookup frontend_domain permission check" -k 8`: checked `DeviceInfo._deserialize` (`device_protocol.py:1187-1224`, uses `domains.get_blind` at line 1206 rather than `domains[...]`), confirming `DeviceAssignment.frontend_domain` setter is the unique site performing an unchecked `domains[...]` lookup from deserialized payload.
- **Confidence:** `low` — the oracle and `frontend_domain` spoofing are 100% deterministic in code, but unreachable from ordinary AppVMs under stock Qubes OS defaults because `include/admin-local-rwx` is empty unless an administrator configures scoped Admin API permissions.

---

## LEAD Q43-D-0045-04 | qubes-core-admin/qubes/device_protocol.py:1542 | `DeviceAssignment._deserialize` accepts arbitrary unvalidated `device_id` (including spaces) on wildcard qarg, persistently corrupting `qubes.xml`, `Assigned` line framing, and `Unassign`

- **Trust boundary:** `Restricted management/GuiVM qube (scoped admin.vm.device.*.Assign caller) -> dom0 (qubesd) / admin clients`
- **Call chain:**
  1. A caller permitted to invoke `admin.vm.device.<devclass>.Assign` sends a wildcard device-id qrexec argument (`<backend>+<port>+_`, where `_` decodes to `device_id="*"` in `VirtualDevice._parse` at `device_protocol.py:648-657`) and an `untrusted_payload` specifying `device_id='<value with spaces or unsafe chars>' mode='auto-attach'`.
  2. `QubesAdminAPI.vm_device_assign` (`qubes-core-admin/qubes/api/admin.py:1564`) calls `self.load_device_info(devclass, check_qarg=True)` (`admin.py:1581-1610`), which returns `_dev` immediately at `admin.py:1591` because `_dev.device_id == "*"` (never calling `check_device_id_for_qarg()`).
  3. `vm_device_assign` calls `DeviceAssignment.deserialize(untrusted_payload, expected_device=dev)` (`admin.py:1566`) -> `DeviceAssignment._deserialize` (`device_protocol.py:1523-1549`).
  4. `DeviceSerializer.parse_basic_device_properties` (`device_protocol.py:198-205`) skips equality checks because `expected_devid == "*"` and retains any `ALLOWED_CHARS_PARAM` string (including spaces `' '`, quotes, `'='`, etc.) in `properties["device_id"]`.
  5. `DeviceAssignment._deserialize` (`line 1541-1543`) runs `expected_device = expected_device.clone(device_id=properties["device_id"])` with no validation against `VirtualDevice.DEVICE_ID_SAFE_CHARS` or `check_device_id_for_qarg()`.
  6. `vm_device_assign` stores the assignment (`self.dest.devices[devclass].assign(assignment)`) and persists it to `qubes.xml` (`self.app.save()`, `qubes/vm/__init__.py:568`).
- **Attacker-controlled input:** `device_id='...'` inside `untrusted_payload` of `admin.vm.device.<devclass>.Assign` when the qrexec argument uses `_` (`*`) for `device_id`.
- **Vulnerable code (`qubes-core-admin/qubes/device_protocol.py:1537-1549`):**
```python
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
- **What goes wrong:** Because `DeviceSerializer.ALLOWED_CHARS_PARAM` permits space (`' '`), quotes, `'='`, and all ASCII punctuation, `DeviceAssignment._deserialize` stores an arbitrary `device_id` (for example `"a b"` or `"a mode='required'"`) into `self.dest`'s persistent assignments and `qubes.xml`. Subsequently:
  1. `admin.vm.device.<devclass>.Assigned` (`qubes/api/admin.py:1480-1489`) emits an unquoted space-delimited prefix `<backend>+<port>:<device_id> <serialized>\n`. A space in `device_id` splits the prefix across the space boundary, corrupting `Assigned` response framing so admin clients (`qvm-device`, `qvm-usb`, GUI Devices widget) fail deserialization (`UnexpectedDeviceProperty`) persistently across `qubesd` restarts.
  2. `VirtualDevice.check_device_id_for_qarg()` (`device_protocol.py:560-576`) rejects spaces and unsafe characters, so standard clients calling `assignment.repr_for_qarg` cannot construct the qrexec argument needed to unassign the poisoned entry via `admin.vm.device.<devclass>.Unassign`.
- **Preconditions under Qubes OS defaults & unverified assumptions:**
  - Requires a caller authorized to call `admin.vm.device.<devclass>.Assign` with a wildcard `device_id` qarg (`+<backend>+<port>+_`). Under stock Qubes OS defaults, `include/admin-local-rwx` is empty, so ordinary AppVMs cannot invoke `Assign`; this affects setups granting scoped `Assign` permissions to a management VM or `sys-gui`.
  - Unverified live: exact client-side exception propagation in `qubes-core-admin-client` (not included in the `r43` source tree) when parsing the malformed `Assigned` line; verified from `qubes-core-admin/qubes/api/admin.py:1480-1489` and `DeviceAssignment.deserialize` / `VirtualDevice.check_device_id_for_qarg` in `qubes/device_protocol.py`.
- **Decisive verification observation:** Call `DeviceAssignment.deserialize` with `expected_device = VirtualDevice.from_qarg("sys-usb+1-1+_", "usb", domains)` and payload `b"device_id='foo bar' mode='auto-attach'"`, then serialize via `admin.vm.device.usb.Assigned` and invoke `assignment.repr_for_qarg`. Verify that before a fix `deserialize` succeeds with `device_id == "foo bar"`, `Assigned` emits a line with an embedded space inside the unquoted `<backend>+<port>:<device_id>` prefix, and `assignment.repr_for_qarg` raises `UnexpectedDeviceProperty`; after a fix, `DeviceAssignment._deserialize` validates `expected_device.check_device_id_for_qarg()` (or `DEVICE_ID_SAFE_CHARS` / `"*"`) and rejects the payload with `ProtocolError`.
- **Duplicate check (`history.tsv` and `ref/tracker/`):** **New.** Not present in `history.tsv` or `ref/tracker/` (`L5` in `phase1/core-admin.md` covered trailing-`=` in `DeviceSerializer.serialize_str`, and `historical-qsb-gap-components.md:83` noted `\x20` in `USBDevice.serial` for `Available`, not untrusted `device_id` injection via `DeviceAssignment._deserialize` into persistent `qubes.xml` / `Assigned`).
- **`r44` status:** **Present identically in `r44`** (`qubes-core-admin/qubes/device_protocol.py:1547-1559` and `qubes-core-admin/qubes/api/admin.py:2070-2102`).
- **Cross-repo variant check:**
  - `qubesidx.py similar r43:qubes-core-admin/qubes/device_protocol.py:DeviceAssignment._deserialize -k 10`: checked `DeviceInfo._deserialize` (`device_protocol.py:1187-1224`, unreachable in `r43` dom0; client-side only) and `DeviceSerializer.parse_basic_device_properties` (`165-217`, skips equality check whenever `expected_devid == "*"` without checking `DEVICE_ID_SAFE_CHARS`).
  - `qubesidx.py query "deserialize clone device_id wildcard space framing assigned qarg" -k 8`: checked `VirtualDevice.check_device_id_for_qarg` (`device_protocol.py:560-576`) and `QubesAdminAPI.load_device_info` (`r44:qubes/api/admin.py:2070-2102`), confirming `check_device_id_for_qarg` is never called when `_dev.device_id == "*"` or after `_deserialize` clones the payload's `device_id`.
- **Confidence:** `low` — deterministic persistent state/framing corruption in `DeviceAssignment._deserialize`, but requires `admin.vm.device.<devclass>.Assign` permission with wildcard `_`, which is denied to normal AppVMs under stock Qubes OS defaults.
