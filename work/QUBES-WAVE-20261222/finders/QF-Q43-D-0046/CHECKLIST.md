# Bug-Class Sweep Checklist — Chunk Q43-D-0046

- **Chunk:** `Q43-D-0046` (`r43`, class `R43D`)
- **File:** `qubes-core-admin/qubes/devices.py:1-509` (21 functions)
- **Comparison tree:** `r44` (`qubes-core-admin/qubes/devices.py:1-540`)

---

## (a) C memory & integer safety
- **Status:** Clean (not applicable to C memory; Python indexing/bounds checked).
- **Checked:**
  - Entire module `qubes-core-admin/qubes/devices.py:1-509` is pure Python with no C/ctypes/FFI calls or manual buffer management.
  - Indexing checks verified: `assignments[0]` at `devices.py:299` is guarded by `if not assignments: raise QubesValueError` (294-297) and `assert len(assignments) == 1` (298); `dev[0]` at `devices.py:441` is guarded by `if dev:` (439) and `assert len(dev) == 1` (440).
  - Key/length accounting in `AssignedCollection` (`devices.py:462-509`) uses standard Python `dict` operations with no fixed-width integer arithmetic.

## (b) Shared memory & double-fetch (TOCTOU)
- **Status:** **2 leads found** (`Q43-D-0046-01`, `Q43-D-0046-02`).
- **Checked:**
  - `DeviceCollection.detach` (`devices.py:325, 342, 351`): `get_attached_devices()` (`devices.py:386-402`) enumerates attached devices and instantiates `DeviceAssignment(dev, ...)` which triggers Read #1 of the untrusted backend VM's `untrusted_qdb` (`BlockDevice.device_id` at `qubes/ext/block.py:265-285` or `USBDevice.device_id` at `qubesusbproxy/core3ext.py:397-413`) and discards the `DeviceInfo` object (`qubes/device_protocol.py:1287-1288`). `detach()` then evaluates `attached.device` at lines 342 (`assign.matches(attached.device)`) and 351 (`port = attached.device.port`), triggering Read #2 (and Read #3 via `device-list:<bus>` fallback) against `self.backend_domain.devices[self.devclass][self.port_id]` (`qubes/device_protocol.py:1394-1421`). If a compromised `sys-usb` or block-backend AppVM mutates its QubesDB device identity between Read #1 and Read #2, `attached.device` raises `ProtocolError("No devices matches to assignment")` and aborts detach (`LEAD Q43-D-0046-01`).
  - `DeviceCollection.attach` (`devices.py:213`): evaluates `[ass.device for ass in self.get_attached_devices()]` outside the `try...except ProtocolError:` block (199-205). The exact same double-fetch against an already-attached untrusted backend's QubesDB lets a compromised `sys-usb` or block-backend AppVM raise an uncaught `ProtocolError` and block dom0 from attaching any other device of the same bus to that frontend VM (`LEAD Q43-D-0046-02`). Also noted: if the backend changes `device_id` between `assignment.device` (200) and `get_attached_devices()` (213), `VirtualDevice.__eq__` compares `device_id` in addition to `port`, so `devices.py:213` misses the duplicate port check (bus extensions `ext/block.py:579` and `core3ext.py:719` perform secondary checks, though `USBDevice.attachment` trusts `sys-usb`'s QubesDB).
  - `DeviceCollection.attach` (`devices.py:200`) vs `qubes/api/admin.py:1656-1667`: `vm_device_attach` loads `dev` for `admin-permission:*.Attach` (`devices_denied` check at `qubes/ext/admin.py:209-231`) and `attach()` re-fetches `assignment.device` at line 200. Per `RETRACTED-19` (`qubes-issues#11323`), `devices_denied` is an anti-accident guard for manual UI attachment, not a boundary against a compromised backend VM that controls USB descriptors; not filed as a separate lead.
  - `DeviceCollection.get_attached_devices` (`devices.py:386-402`) and `get_exposed_devices` (`devices.py:417-421`): single-pass synchronous generators without internal double-fetch.

## (c) Path, filename & filesystem safety
- **Status:** Clean.
- **Checked:**
  - `qubes/devices.py` performs no direct filesystem opens, joins, or temp-file operations.
  - `port_id` flows through `DeviceCollection.__getitem__` (`devices.py:438`) into `device-get:<bus>` handlers:
    - `pci` (`qubes/ext/pci.py:177-184`): validates `sbdf` strictly with anchored `PCIDevice.regex`.
    - `block` (`qubes/ext/block.py:399-406`): passes `port_id` only to `vm.untrusted_qdb.list("/qubes-block-devices/{}/".format(port_id))` (flat QubesDB key prefix, not filesystem path; `parent_device` at `ext/block.py:213` sanitizes to `DEVICE_ID_SAFE_CHARS` with no `/`).
    - `usb` (`qubesusbproxy/core3ext.py:671-674`): passes `port_id.replace(".", "_")` only to `vm.untrusted_qdb.list(...)`.
    - `mic` (`qubesguidaemon/mic.py:88`): checks exact equality `port_id != "mic"`.
  - `DeviceCollection.__init__` (`devices.py:177`) validates `self._bus` against installed `qubes.devices` entry points via `qubes.utils.get_entry_point_one` (`qubes/utils.py:180-194`).

## (d) Protocol framing & escaping
- **Status:** Clean.
- **Checked:**
  - `devices.py` performs no wire serialization/deserialization (delegated to `qubes/device_protocol.py` and `qubes/api/admin.py`).
  - Exception messages (`devices.py:187, 203, 208, 214, 238, 245, 295, 333, 368`) interpolate `devclass`, `port_id`, `device`, and `self._vm`; `qubesd` frames exception replies using NUL-delimited binary fields, and inputs arriving from qrexec/QubesDB are ASCII/sanitized without NUL bytes.

## (e) Command & option injection (Shell/C/Python)
- **Status:** Clean in `devices.py` (option validation bypass via pre-assign error path tracked under (f)/(h)).
- **Checked:**
  - `devices.py` invokes no `subprocess`, `os.system`, `eval`, or `exec`.
  - `assignment.options` is forwarded verbatim to `device-pre-attach:<bus>`, `device-attach:<bus>`, `device-pre-assign:<bus>`, and `device-assign:<bus>` (`devices.py:224, 230, 259, 265, 312`).
  - `DeviceCollection.update_assignment` (`devices.py:306`) explicitly clones the stored assignment (`assignment.clone(mode=mode)`) rather than caller-supplied options so options cannot be smuggled during mode updates.
  - Note: in `DeviceCollection.assign` (`devices.py:253-260`), rejected `options` from `device-pre-assign:usb` / `device-pre-assign:mic` still leak into `self._set` due to the ordering bug (see `LEAD Q43-D-0046-03`).

## (f) Policy, authorization & state machine
- **Status:** **1 lead found** (`Q43-D-0046-03`) + secondary observations noted.
- **Checked:**
  - `DeviceCollection.assign` (`devices.py:253-260`): mutates `self._set.add(assignment)` at line 253 **before** firing `device-pre-assign:<bus>` (`pre_event=True`) at lines 255-260 with no rollback on exception. Any handler vetoing the assignment (`qubesusbproxy/core3ext.py:798`, `qubesguidaemon/mic.py:187`, or any custom policy extension) fails to stop the assignment from entering `self._set` and being persisted to `qubes.xml` on the next `app.save()` (`LEAD Q43-D-0046-03`). Secondary note: `assign()` also does not validate or set `assignment.frontend_domain == self._vm`, allowing an `admin.vm.device.*.Assign` caller to store a mismatched `frontend_domain` in memory until `qubesd` restarts (though `vm/__init__.py:563` and auto-attach loops key on the owning VM, not `assignment.frontend_domain`).
  - `DeviceCollection.update_assignment` (`devices.py:278-319`): correctly fires `device-pre-assign:<bus>` (308-313) *before* `self._set.discard(assignment)` / `self._set.add(new_assignment)` (315-316). If a concurrent `unassign` removes the entry while `await`ing `device-pre-assign`, `AssignedCollection.discard` (`devices.py:490-491`) raises `KeyError`, preventing resurrection of an unassigned entry.
  - `DeviceCollection.unassign` (`devices.py:358-376`): matches exact stored assignment by equality before `self._set.discard` and post-event `device-unassign:<bus>`.
  - `DeviceCollection.detach` (`devices.py:338-348`): blocks detaching a `required` assigned device from a non-halted VM. Secondary observation: if a VM has a `REQUIRED` wildcard-port (`port_id="*"`) assignment targeting an untrusted backend VM, that backend controls `device_id` and can spoof the required `device_id` on another attached port so `assign.matches(...)` returns `True` and `detach` raises `QubesVMNotHaltedError` (workaround: unassign first or halt VM; minor given the backend already holds a required assignment on that VM).
  - `DeviceCollection.load_assignment` (`devices.py:268-276`): guarded by `assert not self._vm.events_enabled` and `assert device_assignment.attach_automatically`; called only from dom0 `qubes.xml` loading (`qubes/vm/__init__.py:522`).
  - `r43` vs `r44` delta (`SUPPORTED_ASSIGNMENT_MODES`): `r43` lacks `supported_assignment_modes` / `_validate_mode_supported` added in `r44` (`devices.py:181-202, 250-282, 321`), which restricts PCI to `REQUIRED` mode and USB/mic to non-`REQUIRED` modes. Checked for cross-boundary impact under `r43` defaults: `admin.vm.device.*` write/execute endpoints require `admin-local-rwx` (empty by default), so missing mode-restriction checks in `r43` are a feature/usability delta rather than a cross-boundary vulnerability under defaults.
  - Default qrexec policy verified (`qubes-core-admin/qubes-rpc-policy/90-admin-default.policy.header`, `admin-local-rwx`, `admin-local-ro`, `85-admin-backup-restore.policy`): under Qubes OS defaults, no untrusted qube (including paranoid backup-restore DispVMs) is granted `admin.vm.device.*`; opt-in GUI/management domains (`sys-gui*`) may receive `admin-local-rwx`.

## (g) Network & firewall
- **Status:** Clean (not applicable).
- **Checked:** `qubes-core-admin/qubes/devices.py` contains no network interfaces, nftables/iptables rules, routing, conntrack, or DNS/proxy logic.

## (h) Error paths & resource exhaustion
- **Status:** **1 lead found** (`Q43-D-0046-03`, shared with (f)); other paths clean.
- **Checked:**
  - `DeviceCollection.assign` (`devices.py:253-260`): partial state update on error (`self._set.add(assignment)` not rolled back when `device-pre-assign:<bus>` raises), causing persistent in-memory corruption, `DeviceAlreadyAssigned` lock-out on retry, and persistence into `qubes.xml` on subsequent `app.save()` (`LEAD Q43-D-0046-03`).
  - `DeviceManager.__missing__` (`devices.py:457-459`) -> `DeviceCollection.__init__` (`devices.py:177`): `get_entry_point_one` raises `KeyError` before `self[key] = ...` executes, so unknown bus names cannot grow `vm.devices` unboundedly.
  - `DeviceCollection.get_assigned_devices` (`devices.py:404-415`): synchronous generator; every mutating caller in `devices.py` (`assign:244`, `update_assignment:292`, `unassign:362`) either consumes/materializes or breaks before mutating `self._set`, preventing `RuntimeError: dictionary changed size during iteration`.
  - `AssignedCollection` (`devices.py:462-509`): `add`/`discard` enforce `attach_automatically` and key presence/uniqueness cleanly without leaking entries.

## (i) Historical QSB & duplicate check
- **Status:** Checked against `/srv/lanes/qubeswave/history.tsv` and `/srv/lanes/qubeswave/ref/tracker/`.
- **Checked:**
  - `QubesOS/qubes-issues#11323` (`ref/tracker/advisories/retracted/RETRACTED-19-HIGH-OPTIN-sys-gui-device-backend-domain-check.md`): retracted claims about missing `backend_domain` authorization and `mode='auto-attach'` bypassing `devices_denied` — confirmed as intended design per maintainer; not re-reported.
  - `ADV:92` (`QubesOS/qubes-issues#11423`): limited `sys-gui` policy granting `admin-local-rwx` — Salt/policy issue outside `devices.py`; noted for threat-model context.
  - `ADV:05` (`QubesOS/qubes-issues#11368`): `pacat-simple-vchan` mic detach eavesdropping — C audio daemon issue, distinct from `devices.py`.
  - `ADV:42` (`ref/tracker/advisories/02-outside-threat-model-worth-fixing/42-MEDIUM-pci-permissive-truthiness-backup-device-modes-remote-support-salt-ansible-and-aem.md:22`, `patches/verified/saturation/s5-admin-salt-ansible-aem/qubes-core-admin-s5b-r43.patch` and `-main.patch`): **already includes a local tracker patch** moving `self._set.add(assignment)` after `device-pre-assign:<bus>` (with post-await `DeviceAlreadyAssigned` re-check), marked `"The rest not sent"` (never upstreamed; still unfixed in both `r43` and `r44`). Recorded accurately in `LEAD Q43-D-0046-03`.
  - `LEAD Q43-D-0046-01` and `LEAD Q43-D-0046-02` (QubesDB TOCTOU double-fetch via `attached.device` / `ass.device` in `DeviceCollection.detach` and `DeviceCollection.attach`): **new** — zero hits in `history.tsv` and zero hits in `ref/tracker/`.
