# Bug-Class Audit Checklist: Q43-D-0045 (`qubes-core-admin/qubes/device_protocol.py:873-1563`)

Tree audited: `r43` (`/srv/lanes/qubeswave/trees/r43/qubes-core-admin/qubes/device_protocol.py`, lines 873-1563, 47 functions).
Comparison tree checked: `r44` (`/srv/lanes/qubeswave/trees/r44/qubes-core-admin/qubes/device_protocol.py`).

## a. C memory and integer safety
- **Checked:** Full line range `qubes/device_protocol.py:873-1563`.
- **Result:** Clean. Pure Python module with no C code, FFI, `ctypes`, `struct`, or raw pointer/buffer math.
- **Python bounds checked:**
  - `DeviceInterface._load_classes` (`device_protocol.py:874-913`): parses trusted local dom0 `/usr/share/hwdata/{usb,pci}.ids` once per bus and caches on the class.
  - `DeviceInfo.serialize` (`device_protocol.py:1119-1159`) and `DeviceAssignment._deserialize` (`device_protocol.py:1523-1549`): inputs are bounded by QubesDB value limits and `qubesd` Admin API payload handling.

## b. Shared memory and double-fetch (TOCTOU)
- **Checked:** All property accesses in `DeviceInfo.description` (`1033-1072`), `DeviceInfo.serialize` (`1119-1159`), `DeviceAssignment.devices` (`1387-1404`), and `DeviceAssignment.attached` (`1446-1456`) against concrete QubesDB-backed subclasses (`USBDevice` in `qubes-app-linux-usb-proxy/qubesusbproxy/core3ext.py`, `BlockDevice` in `qubes-core-admin/qubes/ext/block.py`).
- **Findings:**
  - **LEAD Q43-D-0045-02 (`device_protocol.py:1137-1139`):** `DeviceInfo.serialize` evaluates `self.attachment` twice (`if self.attachment:` at line 1137, then `self.attachment.name` at line 1139). `USBDevice.attachment` (`core3ext.py:354-386`) performs an uncached `untrusted_qdb.read(self._qdb_path + "/connected-to")` on every access (and `BlockDevice.attachment` in `block.py:235-248` queries libvirt XML on every access). If `sys-usb` clears `/qubes-usb-devices/<id>/connected-to` between line 1137 and line 1139, `self.attachment.name` dereferences `None.name` and raises an unhandled `AttributeError` in dom0 `qubesd` during `admin.vm.device.usb.Available`.
  - `DeviceInfo.serialize` (`1127-1135`) and `DeviceInfo.description` (`1043-1059`) also read `vendor`/`product`/`manufacturer`/`name`/`serial` twice per check; `USBDevice` caches these on first read, and `BlockDevice` falls back to `"unknown"` strings (no `None` dereference).
  - `DeviceAssignment.attached` (`1454`) reads `device.attachment` twice, but is unreachable in `r43` and `None == self.frontend_domain` does not crash.

## c. Path, filename and filesystem safety
- **Checked:** All file/path operations in `device_protocol.py:873-1563`.
- **Result:** Clean. The sole filesystem call is `open(f"/usr/share/hwdata/{bus}.ids", ...)` in `DeviceInterface._load_classes` (`device_protocol.py:887-889`). Cross-repo grep across all of `r43` confirms its only caller is `DeviceInterface.__str__` (`device_protocol.py:839,850,859`), which gates on `if self.devclass in ("usb", "pci"):` (`device_protocol.py:837`). No untrusted path component reaches `open()`. (Defense-in-depth note: `_load_classes` itself does not re-validate `bus in ("usb", "pci")`, relying solely on its caller.)

## d. Protocol framing and escaping
- **Checked:** `DeviceInfo.serialize` (`1119-1159`), `DeviceInfo.deserialize` (`1161-1185`), `DeviceInfo._deserialize` (`1187-1224`), `DeviceAssignment.serialize` (`1488-1506`), `DeviceAssignment.deserialize` (`1508-1521`), and `DeviceAssignment._deserialize` (`1523-1549`), together with `DeviceSerializer.pack_property`/`unpack_properties`/`serialize_str` (`79-225`) and `AdminAPI.vm_device_available`/`vm_device_list` (`qubes/api/admin.py:1433,1481`).
- **Findings:**
  - **LEAD Q43-D-0045-02 (`device_protocol.py:1142-1144`):** `DeviceInfo.serialize` concatenates `"".join(repr(ifc) for ifc in self.interfaces)` without verifying 7-character framing per interface. Because `DeviceInterface.__init__` (`742-754`) only logs a stderr warning when `len(interface_encoding) > 6`, an untrusted `sys-usb` writing 7 hex digits (`0301010` -> `u0301010`, len 8) breaks `DeviceInterface.from_str_bulk` (`len % 7 != 0`) on admin-client deserializers (`DeviceInfo.deserialize`), demoting the device to `UnknownDevice`. Writing 13 hex digits (`080650b000000` -> `u080650b000000`, len 14) deserializes cleanly on clients as two normal 7-char interfaces (`u080650` + `b000000`) while dom0 `DeviceInterface.matches` sees length 14 != 7 and skips `devices_denied` (parser differential).
  - **LEAD Q43-D-0045-04 (`device_protocol.py:1542-1544`):** When `expected_device.device_id == "*"` (wildcard `_` in qrexec arg to `admin.vm.device.<devclass>.Assign`), `DeviceSerializer.parse_basic_device_properties` (`199-205`) accepts any `ALLOWED_CHARS_PARAM` string for `device_id`, and `DeviceAssignment._deserialize` clones `expected_device` with that unvalidated `device_id` without checking `DEVICE_ID_SAFE_CHARS` or calling `check_device_id_for_qarg()`. Storing a `device_id` containing spaces in `qubes.xml` breaks unquoted `<backend>+<port>:<device_id> <props>` line framing in `admin.vm.device.<devclass>.Assigned` (`admin.py:1481`) and breaks `repr_for_qarg` so clients cannot unassign it via normal qarg encoding.
  - **Previously tracked (`L5` in `ref/tracker/audit/phase1/core-admin.md:118-125`, chunk `Q43-D-0044`):** `DeviceInfo.serialize` (`1126-1135`) and `DeviceAssignment.serialize` (`1488-1506`) pass untrusted `=`-ending values (allowed by `USBDevice.safe_chars` and `BlockDevice._sanitize`) through `DeviceSerializer.pack_property`/`serialize_str` (`216-220`), which corrupts `unpack_properties` (`114-127`) because the value's trailing `=` combines with the closing `'` into `='`.
  - **Unreachable in `r43` dom0 (`DeviceInfo._deserialize:1196,1214-1222`):** `properties.update(options)` lets `_`-prefixed option keys overwrite core properties (`attachment`, `interfaces`, `parent_port_id`, etc.), missing `parent_devclass` raises `KeyError`, and `properties["parent"]` stores a `Port` instead of `DeviceInfo`. Client-side shared code only; no production callers in `r43`.

## e. Command and option injection (Shell/C/Python)
- **Checked:** Full line range `device_protocol.py:873-1563`.
- **Result:** Clean for OS command/code injection (no `subprocess`, `os.system`, `eval`, `exec`, or dynamic imports).
- **Kwargs injection checked:** `DeviceAssignment._deserialize` (`1549`) passes `cls(**properties)` to `DeviceAssignment.__init__`; `options` and `device` are overwritten first (`1536,1547`), and unknown keys raise `TypeError` (converted to `ProtocolError`), leaving `mode` and `frontend_domain` controllable from untrusted payload (see section `f`).

## f. Policy, authorization and state machine
- **Checked:** `DeviceInterface.matches` (`915-934`), `DeviceAssignment.devices` (`1387-1404`), `DeviceAssignment.device` (`1406-1420`), `DeviceAssignment.frontend_domain` (`1434-1444`), `DeviceAssignment._deserialize` (`1523-1549`), `DeviceAssignment.matches` (`1551-1563`), `DeviceAssignment.clone` (`1317-1328`), and all callers in `qubes/ext/admin.py`, `qubes/api/admin.py`, `qubes/devices.py`, `qubes/ext/utils.py`, `qubes/ext/block.py`, `qubes/ext/pci.py`, `qubesusbproxy/core3ext.py`, and `qubesguidaemon/mic.py`.
- **Findings:**
  - **LEAD Q43-D-0045-01 (`device_protocol.py:915-934`):** `DeviceInterface.matches`, used by `AdminExtension.on_device_attach` (`qubes/ext/admin.py:229`) to enforce `dest.devices_denied`, fails open in three ways against untrusted `sys-usb` QubesDB `/qubes-usb-devices/<id>/interfaces`:
    1. `len(pattern) != len(candidate)` returns `False` (`927-928`); because `_setter_denied_list` (`qubesvm.py:155`) enforces 7-char patterns while `DeviceInterface.__init__` (`742-754`) allows >6-hex-char encodings, any 7+-hex-digit entry bypasses **every** deny rule including `u******` (all USB) and `*******` (all devices).
    2. Exact case-sensitive comparison `patt != cand` (`932`) vs `_setter_denied_list` lowercase-only `[0-9a-f*]` and `USBDevice._load_interfaces_from_qubesdb` accepting uppercase `A-F` (`string.hexdigits`), bypassing `u0e****`, `ue00101`, `u0b****`, `ue0****`.
    3. Unknown/wildcard characters in `candidate` (`?******` when interfaces are empty/malformed, including after `qubes-app-linux-usb-proxy#66`, or `<6`-hex-char inputs padded with `*` like `u0301**`) fail to match non-wildcard characters in `pattern` (`u******`, `u03**01`).
  - **LEAD Q43-D-0045-03 (`device_protocol.py:1434-1444,1549`):** `DeviceAssignment._deserialize` forwards attacker-supplied `frontend_domain` into `DeviceAssignment.__init__` -> `frontend_domain` setter (`1441`), executing `self.backend_domain.app.domains[frontend_domain]` **before** `fire_event_for_permission` in `admin.vm.device.<devclass>.Attach` (`admin.py:1656`) and `.Assign` (`admin.py:1566`). This leaks the existence of hidden dom0 VMs via `ProtocolError("'<vm>'")` even when qrexec policy pins `+arg`, and lets `Assign` attach an arbitrary `frontend_domain` VM object on `self.dest` in memory.
  - **Closed upstream as intended (`qubes-issues#11323` / `RETRACTED-19`):** `DeviceAssignment._deserialize` accepting `mode='auto-attach'` on `admin.vm.device.*.Attach` (skipping `AdminExtension.on_device_attach`'s `if mode != "manual": return` check) was closed upstream as `R: not applicable` because `devices_denied` is intended as a UI guardrail against accidental manual attach rather than a general API deny policy. Not filed as a new lead.
  - **Functional/state-machine bugs (non-security):**
    - `DeviceAssignment.clone` (`1323`) shallow-copies `self.options` dict reference; `BlockDeviceExtension.pre_attachment_internal` (`qubes/ext/block.py:566,605`) mutates `options["read-only"]` and `options["frontend-dev"]` in place, leaking state back into persistent assignments and across sibling devices matching a wildcard block assignment (fails closed on `mode="r"` conflict, no privilege escalation).
    - `DeviceAssignment.matches` (`1551-1563`) and `DeviceAssignment.devices` (`1387-1404`) checked: wildcards are only honored on `self`, `backend_domain` is compared strictly (preventing `AnyPort` cross-domain matching), and `"0000:0000::?******"` is blocked from wildcard enumeration.

## g. Network and firewall
- **Checked:** Full line range `device_protocol.py:873-1563`.
- **Result:** Not applicable; this module implements device bus/assignment abstractions with no network, firewall, `vif`, routing, DNS, or conntrack logic.

## h. Error paths and resource exhaustion
- **Checked:** All exception paths, caches, and loops in `device_protocol.py:873-1563`.
- **Findings:**
  - `DeviceInfo.serialize` (`1137-1139`): unhandled `AttributeError` on `self.attachment.name` under QubesDB double-fetch race (covered in **LEAD Q43-D-0045-02**).
  - `DeviceInfo.description` (`1049-1050`): `f"sub-device of {self.parent_device}"` triggers `BlockDevice.device_id` (`qubes/ext/block.py:274`), which recurses infinitely on a self-parent block QubesDB cycle (root cause in `qubes/ext/block.py:197-282`; `confirm_device_attachment` in `qubes/ext/utils.py:216` catches `Exception`).
  - `DeviceAssignment.device` (`1416-1420`): in `r43`, raises `ProtocolError` when 0 devices match (fixed in `r44` to return `UnknownDevice`), which can fail `QubesVM.kernelopts` (`qubesvm.py:2723`) for a missing wildcard PCI assignment (dom0-only functional issue).
  - `DeviceInfo.subdevices` (`1109`): dereferences `dev.parent_device.port.port_id` without checking `dev.parent_device is not None` (unreachable in `r43`).
  - `DeviceAssignment.deserialize` (`1517-1520`): converts all exceptions to `ProtocolError(str(exc))`, preventing unhandled `qubesd` crashes on malformed payloads but exposing `KeyError` VM names from the `frontend_domain` lookup (see **LEAD Q43-D-0045-03**).

## i. Historical QSB and duplicate check
- **Checked:** `/srv/lanes/qubeswave/history.tsv` and `/srv/lanes/qubeswave/ref/tracker/`.
- **Matches found and reconciled:**
  - `QubesOS/qubes-issues#11323` (`ref/tracker/advisories/retracted/RETRACTED-19-HIGH-OPTIN-sys-gui-device-backend-domain-check.md`): `admin.vm.device.*` `mode='auto-attach'` bypassing `devices_denied` and missing `backend_domain` authorization check -> closed upstream as `R: not applicable`. Excluded as a lead.
  - `U2-01` (`QubesOS/qubes-issues#11339`, `QubesOS/qubes-app-linux-usb-proxy#66`, `ref/tracker/proofs/QubesOS__qubes-app-linux-usb-proxy__malformed-interfaces-11339/README.md`): non-hex chars in `/qubes-usb-devices/<port>/interfaces` causing `ProtocolError` crash; noted backend class-spoofing is not a boundary, and fixed malformed entries in `usb-proxy` by mapping them to `?******`. Did **not** fix `DeviceInterface.matches` (which still fails open on `?******` vs `u******`, and on stock `r43`/`r44` fails open on >6-hex-digit strings vs `*******`, uppercase `A-F`, and `<6`-hex-digit strings) or `DeviceInfo.serialize` 7-char framing.
  - `L5` (`ref/tracker/audit/phase1/core-admin.md:118-125`): `DeviceSerializer.serialize_str` / `unpack_properties` trailing-`=` framing bug (`device_protocol.py:224`, chunk `Q43-D-0044`). Already tracked; referenced in checklist only.
  - **New leads not in `history.tsv` or `ref/tracker/`:** **LEAD Q43-D-0045-01** (`DeviceInterface.matches` length/case/wildcard fail-open including `*******` and `?******` vs `u******`), **LEAD Q43-D-0045-02** (`DeviceInfo.serialize` 14-char parser differential + uncached `self.attachment` double-fetch TOCTOU), **LEAD Q43-D-0045-03** (`DeviceAssignment._deserialize` + `frontend_domain` setter pre-permission VM-existence oracle and `Assign` `frontend_domain` spoofing), and **LEAD Q43-D-0045-04** (`DeviceAssignment._deserialize` unvalidated wildcard `device_id` corrupting `qubes.xml` / `Assigned` framing / `Unassign`).
