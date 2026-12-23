# Bug-Class Sweep Checklist — Chunk Q44-G-0096

Chunk: `Q44-G-0096` (`r44`, class `G`, 540 lines, 23 functions)  
Target file: `qubes-core-admin/qubes/devices.py:1-540`

## a. C memory & integer safety
- **Scope:** Pure Python module (`qubes-core-admin/qubes/devices.py:1-540`); no C extensions, `ctypes`, `struct`, raw buffer indexing, or integer-allocation arithmetic.
- **Result:** Clean (not applicable to pure Python code without FFI/buffer operations).

## b. Shared memory & double-fetch
- **Checked:**
  - `DeviceCollection.attach` (`qubes/devices.py:211-237`): resolves `device = assignment.device` (line 212) and then checks `device in [ass.device for ass in self.get_attached_devices()]` (line 230), where `DeviceAssignment.device` (`qubes/device_protocol.py:1402-1431`) and `device-list-attached:<bus>` re-read backend `untrusted_qdb` for `usb` (`qubesusbproxy/core3ext.py:660-668`) and `mic` (`qubesguidaemon/mic.py:102-120`), or dom0 libvirt XML + backend `untrusted_qdb` for `block` (`qubes/ext/block.py:446-475`).
  - `DeviceCollection.detach` (`qubes/devices.py:356-383`): checks `self.get_attached_devices()`, then calls `attached.device` twice (lines 373, 382). For `block`, `device-pre-detach:block` (`qubes/ext/block.py:686`) re-reads trusted dom0 libvirt XML by matching `port`. For `usb`, `qubes.USBDetach` runs inside the backend VM itself; for `mic`, untrusted AudioVM QubesDB state is already tracked in `qubesguidaemon/mic.py` (`ADV:23`).
  - `DeviceCollection.assign` (`qubes/devices.py:272-290`) and `DeviceCollection.update_assignment` (`qubes/devices.py:322-348`): async `await self._vm.fire_event_async("device-pre-assign:" + self._bus, ...)` yields to the `qubesd` event loop. In `update_assignment`, a concurrent `unassign()` during `await` causes `self._set.discard(assignment)` (`devices.py:346`, `521-522`) to raise `KeyError` cleanly without re-inserting `new_assignment`. In `assign()`, `self._set.add(assignment)` runs *before* the `await` (see Lead `Q44-G-0096-01`), and once moved after the `await`, a second check for duplicate assignment is needed so concurrent `assign()` coroutines do not hit `assert key not in self._dict` at `devices.py:508`.
- **Result:** No exploitable shared-memory double-fetch; async TOCTOU / pre-event ordering issue in `DeviceCollection.assign` recorded under Lead `Q44-G-0096-01`.

## c. Path, filename & filesystem safety
- **Checked:**
  - `qubes/devices.py:1-540` performs no filesystem opens, path joins, or temp-file operations directly.
  - Traced `port_id` flow through `DeviceCollection.__getitem__` (`qubes/devices.py:456-474`) into `device-get:<bus>` handlers:
    - `admin.vm.device.<bus>.*` callers (`qubes/api/admin.py:2014,2088`) receive `self.arg` filtered by qrexec (`[a-zA-Z0-9._+-]`, no `/`).
    - `BlockDevice.parent_device` (`qubes/ext/block.py:224-232`) sanitizes untrusted QubesDB `/parent` to `DEVICE_ID_SAFE_CHARS` minus `:` (`[a-zA-Z0-9._-]`, no `/`) before indexing `backend_domain.devices[devclass][parent_ident]`.
    - `DeviceCollection.__getitem__` itself does not validate `port_id` against the docstring's `[a-zA-Z0-9._-]` charset; any missing per-bus `port_id` check (e.g., `on_device_get_usb` at `qubesusbproxy/core3ext.py:644` or `on_device_get_block` at `qubes/ext/block.py:401`) is in those extension handlers, and `dom0` QubesDB has no attacker-controlled keys.
- **Result:** Clean in `qubes/devices.py`.

## d. Protocol framing & escaping
- **Checked:**
  - `qubes/devices.py:1-540` does not serialize/deserialize wire payloads directly (delegated to `qubes/device_protocol.py` and `qubes/api/admin.py`).
  - Verified `qubes/app.py:1386-1395` configures Jinja2 `autoescape=True` for `libvirt/devices/block.xml` and `libvirt/devices/pci.xml` rendering of `assignment.options`.
  - Noted non-security error-message bug in `DeviceCollection.attach` (`qubes/devices.py:211-228`): line 215 raises `ProtocolError("Cannot attach unknown ...")` inside the `try:` block, which is immediately caught by `except ProtocolError:` on line 218 and rewritten to `"Cannot attach ambiguous ..."`, leaving lines 224-228 unreachable dead code. `UnknownDevice` is still rejected with `ProtocolError`.
- **Result:** Clean for security; cosmetic error-masking/dead-code bug noted at `qubes/devices.py:213-228`.

## e. Command & option injection (Shell/C/Python)
- **Checked:**
  - `qubes/devices.py:1-540` invokes no shell, subprocess, `eval`/`exec`, or dynamic import other than `qubes.utils.get_entry_point_one("qubes.devices", self._bus)` (`devices.py:177-179`).
  - `get_entry_point_one` (`qubes/utils.py:163-174`) resolves only installed `importlib.metadata` entry points in group `"qubes.devices"` (`pci`, `block`, `usb`, `mic`) and raises `KeyError` for unknown bus names before `DeviceManager.__missing__` (`devices.py:488-490`) stores anything in the dict.
  - `assignment.options` passed through `DeviceCollection.assign` (`devices.py:283-296`) are not validated in `devices.py` itself; bus extensions validate options in `device-pre-assign:<bus>` (which `assign` bypasses on error — see Lead `Q44-G-0096-01`) and `device-pre-attach:<bus>`.
- **Result:** Clean for command injection; option-validation veto bypass in `DeviceCollection.assign` recorded under Lead `Q44-G-0096-01`.

## f. Policy, authorization & state machine
- **Checked:**
  - Default qrexec policy (`qubes-core-admin/qubes-rpc-policy/90-admin-default.policy.header:23-38`, `generate-admin-policy:45-64`, `include/admin-local-rwx`, `include/admin-local-ro`, `85-admin-backup-restore.policy`): all `admin.vm.device.<bus>.{Assign,Unassign,Attach,Detach,Set.assignment}` methods are `scope="local"` `write=True`/`execute=True` -> `include/admin-local-rwx`, which grants no access to untrusted qubes by default (only `dom0` or explicitly configured GuiVM/MgmtVM).
  - `DeviceCollection.attach` (`qubes/devices.py:199-202`) checks `AssignmentMode.MANUAL not in self.supported_assignment_modes` (blocking manual attach of `pci`), but does not check `assignment.mode == AssignmentMode.MANUAL`, while `AdminExtension.on_device_attach` (`qubes/ext/admin.py:243-246`) skips `devices_denied` when `mode != "manual"`. Verified against `history.tsv` line 620 and `ref/tracker/reproducers/README.md:330`: this was previously reported as `QubesOS/qubes-issues#11323` (`H05A-03`) and closed upstream as an intentional UI guard (and `qubes/tests/devices.py:130` intentionally passes `mode="required"` to `collection.attach()`).
  - `DeviceCollection.assign` (`qubes/devices.py:283-290`): mutates `self._set.add(assignment)` *before* `await self._vm.fire_event_async("device-pre-assign:" + self._bus, pre_event=True, ...)`. Any exception in a `device-pre-assign` handler leaves the rejected assignment in `self._set` in live `qubesd` memory, breaks future valid assignments with `DeviceAlreadyAssigned`, persists into `qubes.xml` on the next `app.save()`, and participates in auto-attach matching. **Recorded as Lead `Q44-G-0096-01`.**
  - `DeviceCollection.update_assignment` (`qubes/devices.py:308-350`): correctly checks `mode != MANUAL`, `_validate_mode_supported`, clones existing stored assignment to avoid option clobbering, and fires `device-pre-assign:<bus>` *before* mutating `self._set`.
  - `DeviceCollection.detach` (`qubes/devices.py:352-387`): enforces attachment check and blocks detaching a `required` device while `not self._vm.is_halted()`.
  - `DeviceCollection.unassign` (`qubes/devices.py:389-407`): resolves the stored assignment from `self.get_assigned_devices()` before calling `self._set.discard(assignment)` and firing `device-unassign:<bus>`.
  - `DeviceCollection.get_attached_devices` (`qubes/devices.py:417-433`): minor display quirk — when an attached device matches a stored assignment in `self._set` (`dev == assignment`, line 424), it yields the stored `assignment` (discarding live `options` from `device-list-attached:<bus>`). Does not affect `detach` (which re-reads libvirt XML in `block.py:686`) and has no cross-boundary security impact.
- **Result:** 1 lead (`Q44-G-0096-01` in `DeviceCollection.assign`).

## g. Network & firewall
- **Scope:** `qubes/devices.py` manages device collections and assignments; no network interface, nftables/iptables, DNS, or proxy logic.
- **Result:** Clean (not applicable).

## h. Error paths & resource exhaustion
- **Checked:**
  - `DeviceCollection.assign` (`qubes/devices.py:283-290`): partial state update on `device-pre-assign:<bus>` exception — `self._set` retains the rejected assignment (`Lead Q44-G-0096-01`). Also raises built-in `ValueError` (lines 266, 279) rather than `QubesValueError`, which `qubes/api/__init__.py:518-527` catches and logs without crashing `qubesd`.
  - `DeviceCollection.load_assignment` (`qubes/devices.py:304-306`): asserts `not self._vm.events_enabled`, `device_assignment.attach_automatically`, and `key not in self._dict` (via `AssignedCollection.add:508`); only reachable from trusted dom0 `qubes.xml` at startup (`qubes/vm/__init__.py:558`).
  - `DeviceCollection.__getitem__` (`qubes/devices.py:469-472`): `assert len(dev) == 1` if `dev` is non-empty; every built-in `device-get:<bus>` handler (`block`, `pci`, `usb`, `mic`) yields at most one item. (Block parent-cycle `RecursionError` via `BlockDevice.device_id` -> `backend_domain.devices[devclass][parent_ident]` lives in `qubes/ext/block.py:230,278`, already tracked in `ADV:11`.)
  - `DeviceManager.__missing__` (`qubes/devices.py:488-490`): `DeviceCollection(self._vm, key)` raises `KeyError` before dict insertion on invalid `key`, preventing unbounded dict growth.
  - `AssignedCollection.__iter__` (`qubes/devices.py:536-537`): all callers iterate synchronously with no `await` inside the loop, avoiding `RuntimeError: dictionary changed size during iteration`.
  - `DeviceCollection.get_attached_devices` (`qubes/devices.py:422-425`): O(N*M) linear scan over `self._set` rather than O(1) dict lookup; `M` is bounded by admin-configured device assignments per VM, so not an untrusted resource exhaustion vector.
- **Result:** Partial-state-on-exception lead in `DeviceCollection.assign` (`Q44-G-0096-01`); all other error/resource paths clean.

## i. Historical QSB & duplicate check
- **Checked `/srv/lanes/qubeswave/history.tsv` and `/srv/lanes/qubeswave/ref/tracker/`:**
  - `QubesOS/qubes-issues#11323` (`history.tsv:620`, `ref/tracker/reproducers/README.md:24,329-330`): `admin.vm.device.*` missing `backend_domain` authorization check and `devices_denied` bypass via `mode='auto-attach'` — closed upstream as working as intended / intentional UI guard (`H05A-03`/`H05A-04` retracted).
  - `ADV:05-HIGH-pacat-simple-vchan-mic-detach-eavesdropping` (`history.tsv:138`, `ref/tracker/advisories/01-in-qubes-threat-model-qsb/05-HIGH-pacat-simple-vchan-mic-detach-eavesdropping.md:53`): cites `qubes/devices.py:352-388` as part of the call path, but the root cause is in `qubes-gui-daemon/pulse/pacat-simple-vchan.c`, not `devices.py`.
  - `ADV:23-MEDIUM-gui-daemon-frame-extents-mapnotify-mic` (`history.tsv:164`): untrusted AudioVM QubesDB mic attachment state resides in `qubes-gui-daemon/qubesguidaemon/mic.py`, not `devices.py`.
  - `ADV:11-LOW-dom0-qubesd-startup-and-save-failures` (`history.tsv:153`): block `parent` cycle `RecursionError` resides in `qubes/ext/block.py`, not `devices.py`.
  - `ADV:42-MEDIUM-pci-permissive-truthiness-backup-device-modes-remote-support-salt-ansible-and-aem` (`history.tsv:183`, `ref/tracker/advisories/02-outside-threat-model-worth-fixing/42-MEDIUM-pci-permissive-truthiness-backup-device-modes-remote-support-salt-ansible-and-aem.md:22`, and `ref/tracker/patches/verified/saturation/s5-admin-salt-ansible-aem/qubes-core-admin-s5b-main.patch` PATCH 2/7 & 6/7): **already recorded and patched in the tracker** for the `DeviceCollection.assign` pre-event ordering bug (and post-await duplicate re-check), noting that only the PCI fix went upstream and the `devices.py` hunk was not sent/merged upstream — confirmed still unfixed in both `r44` and `r43`.
  - No historical QSB fixes in `qubes/devices.py` have incomplete sibling variants in this chunk.
- **Result:** Duplicate status verified for every prior finding touching `qubes/devices.py`.
