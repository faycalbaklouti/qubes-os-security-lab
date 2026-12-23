# Whole-Chunk Security Sweep Checklist — Q44-G-0095

Chunk: `Q44-G-0095` (`r44`, class `G`, 701 lines, 47 functions)
File: `qubes-core-admin/qubes/device_protocol.py:873-1573`

## (a) C memory & integer safety
- **Checked:** `qubes-core-admin/qubes/device_protocol.py:873-1573` (entire chunk).
- **Result:** Clean / not applicable. Pure Python implementation with no C extensions, `ctypes`, `struct`, `memoryview`, or fixed-width integer arithmetic. Integer operations in the chunk are limited to Python `len()` comparisons at `device_protocol.py:930`, `1426`, and `1428`.

## (b) Shared memory & double-fetch / TOCTOU
- **Checked:** `DeviceInfo.description` (`1052-1091`), `DeviceInfo.serialize` (`1138-1178`), `DeviceAssignment.devices` (`1395-1412`), `DeviceAssignment.device` (`1414-1430`), `DeviceAssignment.attached` (`1456-1466`), and callers in `qubes/api/admin.py:2075-2160` and `qubes/devices.py:188-250`.
- **Result:** Clean for direct shared memory (no Xen grant/vchan/SHM access). Checked QubesDB TOCTOU across `vm_device_attach` (`qubes/api/admin.py:2146-2160`): `load_device_info` loads `USBDevice` instance #1 (used by `on_device_attach` for `devices_denied` checks), while `DeviceAssignment.__init__` (`device_protocol.py:1295`) unwraps `DeviceInfo` to `VirtualDevice(port, device_id)` and `DeviceCollection.attach` (`qubes/devices.py:212`) resolves `assignment.device` (`device_protocol.py:1402`) into `USBDevice` instance #2. Because `USBDevice.device_id` embeds the serialized interfaces string (`qubesusbproxy/core3ext.py:406-408`) and `DeviceAssignment.devices` (`device_protocol.py:1404`) requires `self.device_id in (dev.device_id, "*")` (while `on_device_attach` rejects non-`DeviceInfo` wildcard `VirtualDevice` when `devices_denied` is set), a backend cannot mutate interfaces between check and attach without breaking the `device_id` match.

## (c) Path, filename & filesystem safety
- **Checked:** `DeviceInterface._load_classes` (`device_protocol.py:874-916`) and all callers across `r44` (`device_protocol.py:839, 850, 859`).
- **Result:** Clean. The only filesystem access in the chunk is `open(f"/usr/share/hwdata/{bus}.ids", encoding="utf-8", errors="ignore")` at `device_protocol.py:887-889`. All callers are in `DeviceInterface.__str__`, gated by `if self.devclass in ("usb", "pci"):` at `device_protocol.py:837`. `bus` is therefore restricted to literal `"usb"` or `"pci"`, reading trusted root-owned dom0 `hwdata` files with no attacker-controlled path components.

## (d) Protocol framing & escaping
- **Checked:** `DeviceInfo.serialize` (`1138-1178`), `DeviceInfo.deserialize` (`1180-1204`), `DeviceInfo._deserialize` (`1206-1243`), `DeviceAssignment.serialize` (`1498-1516`), `DeviceAssignment.deserialize` (`1518-1531`), `DeviceAssignment._deserialize` (`1533-1559`), and `DeviceInfo.description` (`1052-1091`).
- **Result:**
  - **Lead found (`LEAD Q44-G-0095-02`):** `DeviceInfo.serialize` (`device_protocol.py:1163-1165`) concatenates `repr(ifc)` for every interface in `self.interfaces` into `interfaces='...'` with no delimiter and no 7-character length enforcement. A compromised USBVM writing a 7-hex-digit interface (e.g., `0301010` -> `u0301010`, len 8) causes `DeviceInfo.deserialize` -> `DeviceInterface.from_str_bulk` (`device_protocol.py:813`) to raise `QubesValueError` and degrade the device to `UnknownDevice`. A 13-hex-digit interface (e.g., `080650b000000` -> `u080650b000000`, len 14) splits across 7-char boundaries on the client into two spoofed interfaces (`[u080650, b000000]`) while dom0 treats it as one 14-char interface that evades `DeviceInterface.matches`.
  - **Prior-audit out-of-chunk note (`L5` in `tracker/audit/phase1/core-admin.md`):** `DeviceInfo.serialize` and `DeviceAssignment.serialize` rely on `DeviceSerializer.pack_property` / `serialize_str` (`device_protocol.py:146-163, 221-225`, in chunk Q44-G-0094), which fails to escape trailing `=` characters before closing `'`, causing `unpack_properties` (`device_protocol.py:114`) to split keys on `='` when a property value ends with `=`.
  - **Checked `DeviceInfo.description` (`1052-1091`):** formats plain text without Pango/HTML markup escaping; GUI widget markup escaping is already tracked in `qubes-issues#11384` / `ADV:61-MEDIUM`.

## (e) Command & option injection (Shell/C/Python)
- **Checked:** All 47 functions (`device_protocol.py:873-1573`), especially `DeviceInfo.__init__` (`959-985`), `DeviceInfo._deserialize` (`1206-1243`), `DeviceAssignment.repr_for_qarg` (`1341-1344`), and `DeviceAssignment._deserialize` (`1533-1559`).
- **Result:** Clean for shell/command/eval execution (none present). `DeviceInfo.__init__` stores extra `**kwargs` into `self.data` dict (not `setattr`). `DeviceAssignment.repr_for_qarg` delegates to `VirtualDevice.repr_for_qarg` (`576-580`), which enforces `check_device_id_for_qarg()` allow-list and round-trip decodability. In `DeviceAssignment._deserialize` (`1559`), `cls(**properties)` rejects arbitrary unknown keys via `TypeError` -> `ProtocolError`, except the valid `frontend_domain` parameter is not stripped or validated (tracked under `LEAD Q44-G-0095-03` in section (f)).

## (f) Policy, authorization & state machine
- **Checked:** `DeviceInterface.matches` (`918-937`), `DeviceAssignment.__init__` (`1288-1303`), `DeviceAssignment.__eq__` (`1352-1358`), `DeviceAssignment.__lt__` (`1360-1368`), `DeviceAssignment.devices` (`1395-1412`), `DeviceAssignment.device` (`1414-1430`), `DeviceAssignment.frontend_domain` (`1439-1454`), `DeviceAssignment.required` (`1468-1474`), `DeviceAssignment.attach_automatically` (`1476-1486`), `DeviceAssignment.deserialize` / `_deserialize` (`1518-1559`), and `DeviceAssignment.matches` (`1561-1573`).
- **Result:**
  - **Lead found (`LEAD Q44-G-0095-01`):** `DeviceInterface.matches` (`device_protocol.py:918-937`), called by `AdminExtension.on_device_attach` (`qubes/ext/admin.py:262`) to enforce `dest.devices_denied`, returns `False` whenever `len(pattern) != len(candidate)` (line 930) and compares characters case-sensitively (`patt != cand`, line 934). Because `_setter_denied_list` (`qubes/vm/qubesvm.py:165`) restricts denied patterns to 7-character lowercase strings while `USBDevice._load_interfaces_from_qubesdb` (`qubesusbproxy/core3ext.py:256`) and `DeviceInterface.__init__` (`device_protocol.py:750-763`) accept >6-hex-char and uppercase `A-F` interface encodings without rejecting or normalizing them, a compromised USBVM can bypass even `u******` (deny all USB) and `*******` (`DeviceCategory.Other`, deny all devices) catch-all rules via a >6-hex-char interface, and bypass lowercase rules containing hex letters (`u0b****`, `u0e****`, `ue0****`) via uppercase hex.
  - **Lead found (`LEAD Q44-G-0095-03`):** `DeviceAssignment._deserialize` (`device_protocol.py:1533-1559`) does not strip or validate `frontend_domain` from `untrusted_serialization` before passing `**properties` to `DeviceAssignment.__init__` -> `DeviceAssignment.frontend_domain.setter` (`device_protocol.py:1444-1454`), which runs `self.backend_domain.app.domains[frontend_domain]` with no scope check before `self.fire_event_for_permission()` in `admin.vm.device.<devclass>.Assign` (`qubes/api/admin.py:2054`) and `Attach` (`admin.py:2149`). This creates a cross-scope VM-name existence oracle via `ProtocolError("'name'")` and lets a caller store a forged `frontend_domain` on `self.dest`'s device assignments.
  - **Checked clean:** `DeviceAssignment.matches` (`1561-1573`) enforces exact `devclass`/`backend_domain` and one-way wildcard semantics; `DeviceAssignment.devices` (`1395-1412`) blocks wildcard-port matching on the unknown sentinel `0000:0000::?******`; `DeviceAssignment.device` (`1414-1430`) fails closed on ambiguous matches (`ProtocolError`) and returns `UnknownDevice` on 0 matches (verified handled across all r44 callers). `mode != "manual"` skipping `devices_denied` in `qubes/ext/admin.py:245` was already adjudicated as intended behavior (`qubes-issues#11323` / `RETRACTED-19`).

## (g) Network & firewall
- **Checked:** `qubes-core-admin/qubes/device_protocol.py:873-1573`.
- **Result:** Clean / not applicable. Module implements device metadata and assignment protocol objects with no firewall, routing, netfilter, DNS, or proxy logic.

## (h) Error paths & resource exhaustion
- **Checked:** `DeviceInterface._load_classes` (`874-916`), `DeviceInfo.subdevices` (`1114-1129`), `DeviceInfo.deserialize` (`1180-1204`), `DeviceAssignment.deserialize` (`1518-1531`), and linear matching loops (`932-936`, `1409-1411`, `1463-1465`).
- **Result:**
  - `DeviceInterface._load_classes` caches once per bus (`usb`/`pci`) from local dom0 `hwdata`.
  - `DeviceInfo.subdevices` (`1114-1129`) has a functional defect (`dev.parent_device.port.port_id` at line 1128 raises `AttributeError` when `dev.parent_device` is `None`), but has zero callers in `r44` (`unreachable`).
  - `DeviceAssignment.deserialize` (`1527-1530`) wraps exceptions cleanly without partial state mutation, though forwarding `str(exc)` from `KeyError` exposes the VM-existence oracle in `LEAD Q44-G-0095-03`.
  - Admin API request size is bounded at 64 KiB (`qubes/api/__init__.py:381`), and all string/matching operations in the chunk are linear with no catastrophic regex backtracking.

## (i) Historical QSB & duplicate check
- **Checked:** `/srv/lanes/qubeswave/history.tsv` (635 rows) and `/srv/lanes/qubeswave/ref/tracker/` (`advisories/`, `audit/`, `docs/`, `proofs/`).
- **Result:**
  - `QubesOS/qubes-issues#11323` (`RETRACTED-19`): covered `sys-gui` missing `backend_domain` check and `mode='auto-attach'` bypassing `devices_denied` (closed as intended behavior). Distinct from `LEAD Q44-G-0095-01` (manual-attach `devices_denied` bypass by USBVM via `DeviceInterface.matches` length/case mismatch).
  - `U2-01` / `QubesOS/qubes-issues#11339` / `qubes-app-linux-usb-proxy#66` (unmerged PR): fixed non-hex `interfaces` DoS in `qubesusbproxy/core3ext.py` and retracted a broad `devices_denied` claim on the basis that the backend chooses reported interfaces. `LEAD Q44-G-0095-01` and `LEAD Q44-G-0095-02` target `qubes-core-admin/qubes/device_protocol.py` directly, remain unpatched in both `r43` and `r44`, and specifically bypass catch-all rules (`u******`, `*******`) that a backend cannot evade with valid 6-hex-digit encodings, plus create a dom0-vs-client interface smuggling differential.
  - `ADV:61-MEDIUM` (`qubes-issues#11384` / `qubes-desktop-linux-manager#366`): covered Pango markup in device widget descriptions.
  - `ADV:89` / `ADV:92` (`qubes-issues#11423`): covered `admin.pool.volume.List`, `admin.vm.Stats`, and Salt local device permissions for limited GUI domains; neither covers `DeviceAssignment._deserialize` / `frontend_domain.setter` (`LEAD Q44-G-0095-03`, new).
  - `tracker/audit/phase1/core-admin.md` (`L5`): covered trailing-`=` ambiguity in `DeviceSerializer.serialize_str:224` (chunk Q44-G-0094), distinct from `LEAD Q44-G-0095-02`.
