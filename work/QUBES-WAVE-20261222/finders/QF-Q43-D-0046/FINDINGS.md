# Security Audit Findings — Chunk Q43-D-0046

- **Chunk:** `Q43-D-0046` | `r43` | `R43D` | `qubes-core-admin/qubes/devices.py:1-509` (21 functions)
- **Leads:** 3 (`Q43-D-0046-01`, `Q43-D-0046-02`, `Q43-D-0046-03`)

---

## LEAD Q43-D-0046-01 | qubes-core-admin/qubes/devices.py:351 | Untrusted backend QubesDB TOCTOU double-fetch in `DeviceCollection.detach` blocks device detachment

### Trust boundary and call chain
- **Boundary:** `USBVM -> dom0` (compromised `sys-usb` attacking dom0 `qubesd`) or `guest -> dom0` (compromised block-backend AppVM attacking dom0 `qubesd`).
- **Call chain:**
  1. Dom0 CLI/GUI (`qvm-device usb|block detach`, `qui-devices`) calls `QubesAdminAPI.vm_device_detach` (`qubes-core-admin/qubes/api/admin.py:1680-1691`), invoking `await self.dest.devices[devclass].detach(assignment)` (`api/admin.py:1691`).
  2. `DeviceCollection.detach` (`qubes/devices.py:325`) iterates `self.get_attached_devices()` (`devices.py:386-402`).
  3. `get_attached_devices()` invokes `device-list-attached:<bus>` (`qubes/ext/block.py:445-503` for block; `qubes-app-linux-usb-proxy/qubesusbproxy/core3ext.py:688-696` for USB), then constructs `DeviceAssignment(dev, ...)` (`devices.py:397-402`), which calls `DeviceAssignment.__init__` (`qubes/device_protocol.py:1287-1288`).
  4. `DeviceAssignment.__init__` discards the `DeviceInfo` object and evaluates `dev.device_id` (**Read #1** from `backend_domain.untrusted_qdb`: `/qubes-block-devices/<port>/parent` via `BlockDevice.device_id` at `qubes/ext/block.py:265-285`, or `/qubes-usb-devices/<port>/desc` and `/interfaces` via `USBDevice.device_id` at `qubesusbproxy/core3ext.py:397-413`).
  5. After breaking out of the loop on `(port_id, backend_domain)` match (`devices.py:326-331`), `DeviceCollection.detach` evaluates `attached.device` at line **342** (if any `required` assignment exists) and unconditionally at line **351** (`port = attached.device.port`).
  6. `DeviceAssignment.device` -> `DeviceAssignment.devices` (`qubes/device_protocol.py:1388-1421`) calls `self.backend_domain.devices[self.devclass][self.port_id]` (`device_protocol.py:1394`) -> `DeviceCollection.__getitem__` (`devices.py:438`), creating a fresh `BlockDevice`/`USBDevice` instance and reading `dev.device_id` from `untrusted_qdb` a **second time (Read #2)** at `device_protocol.py:1396` (`self.device_id in (dev.device_id, "*")`). On mismatch, it iterates `self.backend_domain.devices[self.devclass]` (**Read #3**, `device_protocol.py:1401-1404`) and then raises `ProtocolError("No devices matches to assignment")` (`device_protocol.py:1421`), aborting before `device-pre-detach:<bus>` (`devices.py:352`) and `device-detach:<bus>` (`devices.py:356`).

### Attacker-controlled input, vulnerable code, and failure mode
- **Attacker controls:** All keys under `/qubes-usb-devices/<port>/*` in `sys-usb`'s QubesDB (notably `desc` and `interfaces`) or `/qubes-block-devices/<port>/*` in an untrusted block-backend AppVM's QubesDB (notably `parent`, including chaining multiple synthetic parent entries to multiply QubesDB IPC round-trips and widen the race window).
- **Vulnerable code (`qubes-core-admin/qubes/devices.py:338-356`):**
```python
        for assign in self.get_assigned_devices():
            if (
                assign.required
                and not self._vm.is_halted()
                and assign.matches(attached.device)
            ):
                raise qubes.exc.QubesVMNotHaltedError(
                    self._vm,
                    "Can not detach a required device from a non halted qube. "
                    "You need to unassign device first.",
                )

        # use the local object, only one device can match
        port = attached.device.port
        await self._vm.fire_event_async(
            "device-pre-detach:" + self._bus, pre_event=True, port=port
        )

        await self._vm.fire_event_async("device-detach:" + self._bus, port=port)
```
- **What goes wrong:** `attached` already carries `attached.virtual_device` and `attached.port` (`Port(attached.backend_domain, attached.port_id, attached.devclass)`). Re-resolving `attached.device` forces a second read of `backend_domain.untrusted_qdb` and requires the newly read `device_id` to equal the `device_id` snapshotted during `get_attached_devices()`. If the compromised backend continuously updates its QubesDB key with monotonic values so Read #1 != Read #2 != Read #3 while the key remains present (not `UnknownDevice`), `attached.device` raises `ProtocolError("No devices matches to assignment")` and prevents dom0 from detaching the untrusted backend's device from the victim VM.

### Preconditions under Qubes OS defaults and unverified assumptions
- **Preconditions:** A USB or block device from a compromised `sys-usb` (default Qubes OS 4.3 setup) or compromised block-backend AppVM is currently attached to a running victim VM, and the user/dom0 attempts to detach it via the Admin API (`qvm-device ... detach` or `qui-devices`).
- **Unverified assumptions:** Practical race hit-rate against live `qubesdb-daemon` IPC latency has not been measured on a live Qubes OS host (source review only); for `block` devices, the backend can artificially widen the window by creating a multi-hop `/qubes-block-devices/*/parent` chain that adds sequential QubesDB IPC round-trips inside `BlockDevice.device_id`.

### Decisive observation for verification
- With a running victim VM that has an attached block or USB device from a test backend VM, mutate the backend's QubesDB identity key (`/qubes-block-devices/<port>/parent` or `/qubes-usb-devices/<port>/desc`) between the `device-list-attached` read and the `device-get` read inside `DeviceCollection.detach` (while keeping the QubesDB key present). Observe that `detach()` raises `qubes.exc.ProtocolError: No devices matches to assignment` without invoking `device-pre-detach:<bus>` or `device-detach:<bus>`, leaving the device attached; after switching lines 342 and 351 to `attached.virtual_device` and `attached.port`, the same mutation completes detach cleanly.

### Duplicate check
- **Status:** New.
- Searched `/srv/lanes/qubeswave/history.tsv` and `/srv/lanes/qubeswave/ref/tracker/` (`advisories/`, `docs/submissions.md`, `patches/`) for `attached.device`, `No devices matches`, and `DeviceCollection.detach` TOCTOU: zero matches.

### Comparison with `r44`
- **Same vulnerable code present in `r44`:** Yes — `r44/qubes-core-admin/qubes/devices.py:373` (`and assign.matches(attached.device)`) and `382` (`port = attached.device.port`) are identical.

### Cross-repo variant check (`qubesidx.py`)
- Ran `qubesidx.py similar r43:qubes-core-admin/qubes/devices.py:DeviceCollection.detach` and `qubesidx.py query 'get_attached_devices assignment device detach untrusted qdb device_id'`, plus repo-wide `.device` inspection across `r43`:
  - `qubes-core-admin/qubes/devices.py:213` (`DeviceCollection.attach`): same pattern (`[ass.device for ass in self.get_attached_devices()]`) — tracked as `LEAD Q43-D-0046-02`.
  - `qubes-core-admin/qubes/ext/utils.py:158` (`resolve_conflicts_and_attach`) and `qubes-app-linux-usb-proxy/qubesusbproxy/utils.py:109`: `device = tuple(frontends.values())[0].device` after `device_list_change` built `ass` from Read #1 — sibling variant on hotplug auto-attach (outside chunk `Q43-D-0046`).
  - `qubes-core-admin/qubes/ext/block.py:644` (`attach_and_notify`) and `qubes-app-linux-usb-proxy/qubesusbproxy/core3ext.py:606` (`attach_and_notify`): `device = assignment.device` right after `on_domain_start`/`_auto_attach_devices` cloned `assignment` with `device` — sibling variant on domain-start auto-attach (outside chunk `Q43-D-0046`).
  - `qubes-core-admin/qubes/api/admin.py:1529` (`vm_device_attached`): uses `self.app.domains[a.backend_name].devices[devclass][a.port_id]` directly (no `device_id` equality check, so does not raise `ProtocolError` on `device_id` change — clean against this failure mode).
  - `qubes-gui-daemon/qubesguidaemon/mic.py:245`: backend is `dom0` with fixed mic identity — not untrusted-backend controlled.

### Confidence
- **Medium:** High certainty on the double-fetch bug and exact `ProtocolError` abort path in source across both `r43` and `r44`; medium overall because reliable triggering requires winning a QubesDB write race between two dom0->`qubesdb-daemon` reads (not yet timed on a live host).

---

## LEAD Q43-D-0046-02 | qubes-core-admin/qubes/devices.py:213 | Untrusted backend QubesDB TOCTOU double-fetch in `DeviceCollection.attach` blocks attaching unrelated devices

### Trust boundary and call chain
- **Boundary:** `USBVM -> dom0` (compromised `sys-usb` attacking dom0 `qubesd`) or `guest -> dom0` (compromised block-backend AppVM attacking dom0 `qubesd`).
- **Call chain:**
  1. Dom0 CLI/GUI attaches any device `D_new` (including a trusted device from `dom0` or another backend VM) to a running victim VM `V` via `QubesAdminAPI.vm_device_attach` (`qubes/api/admin.py:1656-1667`) -> `await self.dest.devices[devclass].attach(assignment)` (`api/admin.py:1667`).
  2. `DeviceCollection.attach` (`qubes/devices.py:199-211`) resolves `device = assignment.device` for `D_new` inside a `try...except ProtocolError:` block and verifies it is not `UnknownDevice`.
  3. At `qubes/devices.py:213` (outside the `try...except` block), `attach()` evaluates `if device in [ass.device for ass in self.get_attached_devices()]:` to check whether `D_new` is already attached to `V`.
  4. For every device `D_old` currently attached to `V` (including one served by an untrusted backend VM `B` such as `sys-usb` or an untrusted block-backend AppVM), `get_attached_devices()` (`devices.py:390-402`) wraps `dev` in `DeviceAssignment(dev, ...)` (Read #1 of `B.untrusted_qdb` for `dev.device_id`), and `ass.device` (`device_protocol.py:1388-1421`) immediately calls `B.devices[bus][port_id]` and re-reads `B.untrusted_qdb` (Read #2, plus Read #3 fallback over `B.devices[bus]`).
  5. On mismatch between Read #1 and Read #2/#3, `ass.device` raises an uncaught `ProtocolError("No devices matches to assignment")`, aborting the attachment of the unrelated trusted device `D_new`.

### Attacker-controlled input, vulnerable code, and failure mode
- **Attacker controls:** QubesDB keys of an untrusted backend VM (`sys-usb` `/qubes-usb-devices/<port>/desc` or `/interfaces`, or block-backend AppVM `/qubes-block-devices/<port>/parent`) for a device already attached to victim VM `V`.
- **Vulnerable code (`qubes-core-admin/qubes/devices.py:213-218`):**
```python
        if device in [ass.device for ass in self.get_attached_devices()]:
            raise DeviceAlreadyAttached(
                "device {!s} of class {} already attached to {!s}".format(
                    device, self._bus, self._vm
                )
            )
```
- **What goes wrong:** Evaluating `ass.device` for every already-attached device unnecessarily re-fetches every attached device's metadata from its backend VM's `untrusted_qdb` and asserts `device_id` stability across the two reads. A compromised backend with one device attached to `V` can continuously update its QubesDB identity key so `[ass.device for ass in self.get_attached_devices()]` raises `ProtocolError`, preventing dom0 from attaching any other device of the same bus (`block` or `usb`) to `V` (even a completely unrelated trusted `dom0` block device). Combined with `LEAD Q43-D-0046-01`, the compromised backend simultaneously resists detachment while blocking new attachments on `V`. Additionally, if `B` changes `device_id` between line 200 and line 213 during a duplicate-attach attempt of its own port, `device == ass.device` evaluates `False` because `VirtualDevice.__eq__` checks `device_id` as well as `port` (though bus extensions perform secondary checks).

### Preconditions under Qubes OS defaults and unverified assumptions
- **Preconditions:** A victim VM already has at least one block or USB device attached from a compromised backend (`sys-usb` or untrusted AppVM), and dom0 attempts to attach another device of the same class to that victim VM.
- **Unverified assumptions:** Same timing-window caveat as `LEAD Q43-D-0046-01` (not yet benchmarked on live `qubesdb-daemon`).

### Decisive observation for verification
- Attach a block (or USB) device from an untrusted test backend VM to a running victim VM, then mutate the backend's QubesDB identity key (`/qubes-block-devices/<port>/parent` or `/qubes-usb-devices/<port>/desc`) between the `get_attached_devices()` read and the `ass.device` lookup during a `DeviceCollection.attach()` call for a *different* trusted device (e.g., from `dom0`). Observe `attach()` aborting with `ProtocolError: No devices matches to assignment` before `device-pre-attach:<bus>` runs; replacing `[ass.device for ass in self.get_attached_devices()]` with port/virtual-device comparison (`any(device.port == ass.port for ass in self.get_attached_devices())` or `device in self.get_attached_devices()`) eliminates the second QubesDB lookup and allows the unrelated attach to succeed.

### Duplicate check
- **Status:** New.
- Zero matches in `/srv/lanes/qubeswave/history.tsv` and `/srv/lanes/qubeswave/ref/tracker/`.

### Comparison with `r44`
- **Same vulnerable code present in `r44`:** Yes — `r44/qubes-core-admin/qubes/devices.py:230` (`if device in [ass.device for ass in self.get_attached_devices()]:`) is identical.

### Cross-repo variant check (`qubesidx.py`)
- Ran `qubesidx.py similar r43:qubes-core-admin/qubes/devices.py:DeviceCollection.attach` and `qubesidx.py query 'get_attached_devices assignment device detach untrusted qdb device_id'`:
  - `qubes-core-admin/qubes/devices.py:342, 351` (`DeviceCollection.detach`): same double-fetch (`LEAD Q43-D-0046-01`).
  - `qubes-core-admin/qubes/ext/utils.py:158`, `qubes-core-admin/qubes/ext/block.py:644`, `qubes-app-linux-usb-proxy/qubesusbproxy/utils.py:109`, `qubes-app-linux-usb-proxy/qubesusbproxy/core3ext.py:606`: same `assignment.device` double-fetch pattern on auto-attach paths (outside chunk `Q43-D-0046`).

### Confidence
- **Medium:** Code defect and cross-device DoS path are confirmed in both `r43` and `r44`; practical reliability depends on the QubesDB race window between `get_attached_devices()` and `ass.device`.

---

## LEAD Q43-D-0046-03 | qubes-core-admin/qubes/devices.py:253 | `DeviceCollection.assign` commits assignment to `self._set` before `device-pre-assign:<bus>` veto event with no rollback

### Trust boundary and call chain
- **Boundary:** `delegated admin/GuiVM -> dom0` (opt-in `sys-gui*` or management VM granted `admin.vm.device.<bus>.Assign` via `admin-local-rwx` or custom policy attacking dom0 `qubesd` device-assignment invariants; also a dom0 error-path state-corruption bug on default installs).
- **Call chain:**
  1. Caller invokes `admin.vm.device.{endpoint}.Assign` -> `QubesAdminAPI.vm_device_assign` (`qubes-core-admin/qubes/api/admin.py:1554-1580`).
  2. `vm_device_assign` deserializes `untrusted_payload` (`api/admin.py:1563-1565`), runs `fire_event_for_permission` (`api/admin.py:1567-1571`), and awaits `self.dest.devices[devclass].assign(assignment)` (`api/admin.py:1579`) followed by `self.app.save()` (`api/admin.py:1580`).
  3. `DeviceCollection.assign` (`qubes/devices.py:253`) inserts `assignment` into `self._set` **before** awaiting `device-pre-assign:<bus>` (`pre_event=True`, `devices.py:255-260`).
  4. When a `device-pre-assign:<bus>` handler vetoes the assignment by raising an exception (e.g., `USBDeviceExtension.on_device_assign_usb` at `qubes-app-linux-usb-proxy/qubesusbproxy/core3ext.py:798-805` or `MicDeviceExtension.on_device_assign_mic` at `qubes-gui-daemon/qubesguidaemon/mic.py:187-194` rejecting non-empty `options`, or any custom/future policy extension hooking `device-pre-assign:<bus>`), `assign()` aborts without removing `assignment` from `self._set`.

### Attacker-controlled input, vulnerable code, and failure mode
- **Attacker controls:** `untrusted_payload` (including disallowed `_<opt>=<val>` options, `mode`, and `frontend_domain`) and `self.arg` in `admin.vm.device.<bus>.Assign` when the caller has `Assign` permission.
- **Vulnerable code (`qubes-core-admin/qubes/devices.py:250-266`):**
```python
        if not assignment.attach_automatically:
            raise ValueError("Only auto-attachable devices can be assigned.")

        self._set.add(assignment)

        await self._vm.fire_event_async(
            "device-pre-assign:" + self._bus,
            pre_event=True,
            device=device,
            options=assignment.options,
        )

        await self._vm.fire_event_async(
            "device-assign:" + self._bus,
            device=device,
            options=assignment.options,
        )
```
- **What goes wrong:** Every `device-pre-assign:<bus>` veto is bypassed in `qubesd` memory. Although `vm_device_assign` returns an error and skips `self.app.save()`, the rejected `DeviceAssignment` (complete with its vetoed `options`) remains in `self._vm.devices[bus]._set`. Immediately: (1) `get_assigned_devices()` / `admin.vm.device.<bus>.Assigned` expose the rejected assignment and `domain-start`/`domain-qdb-change` auto-attach handlers act on it; (2) retrying a valid assignment of the same device fails with `DeviceAlreadyAssigned` (`devices.py:244-248`); (3) the very next unrelated `self.app.save()` writes the vetoed assignment into `/var/lib/qubes/qubes.xml`, permanently persisting it across `qubesd` restarts and reboots. Contrast with `DeviceCollection.update_assignment` (`devices.py:308-316`) right below in the same file, which properly awaits `device-pre-assign:<bus>` *before* mutating `self._set`. (Note: when moving `self._set.add(assignment)` after `await fire_event_async("device-pre-assign:...")`, the duplicate check `if assignment in self.get_assigned_devices():` must also be re-checked after the `await` to avoid `AssertionError` in `AssignedCollection.add` at `devices.py:477` on concurrent `assign` calls. Separately, `assign()` also never normalizes or validates `assignment.frontend_domain == self._vm`.)

### Preconditions under Qubes OS defaults and unverified assumptions
- **Preconditions:**
  - Cross-boundary trigger requires a non-dom0 caller (such as an opt-in GUI domain `sys-gui*` or delegated management VM) granted `admin.vm.device.<bus>.Assign` (`include/admin-local-rwx` is empty under default Qubes OS 4.3 policy).
  - Even without an untrusted caller, any dom0 invocation rejected by `device-pre-assign:usb` or `device-pre-assign:mic` (e.g., passing `-o foo=bar`) leaves poisoned in-memory state that persists on the next `app.save()`.
- **Unverified assumptions:** None for the state-corruption mechanism itself (pure deterministic Python control flow); security severity depends on whether a deployment grants `admin.vm.device.*.Assign` to a less-trusted domain or relies on a `device-pre-assign:<bus>` extension for policy enforcement.

### Decisive observation for verification
- Invoke `vm.devices["usb"].assign(assignment)` (or `admin.vm.device.usb.Assign`) with a non-empty option dict (e.g., `options={"foo": "bar"}`) so `on_device_assign_usb` raises `QubesException`. Observe that despite the raised exception, `assignment in vm.devices["usb"].get_assigned_devices()` is `True`, a subsequent valid `assign()` raises `DeviceAlreadyAssigned`, and calling `app.save()` writes the rejected `<device>` and `<option name="foo">bar</option>` into `qubes.xml`. After moving `self._set.add(assignment)` after `device-pre-assign:<bus>` (with post-await duplicate re-check), `get_assigned_devices()` remains empty after a veto.

### Duplicate check
- **Status:** Already patched locally in `/srv/lanes/qubeswave/ref/tracker/`, **not yet sent upstream** and **unfixed in both `r43` and `r44`**.
- Specifically mentioned in `/srv/lanes/qubeswave/ref/tracker/advisories/02-outside-threat-model-worth-fixing/42-MEDIUM-pci-permissive-truthiness-backup-device-modes-remote-support-salt-ansible-and-aem.md:22` (`"It also runs device-pre-assign before changing self._set and checks DeviceAlreadyAssigned again afterwards... The rest not sent."`) and patched in `ref/tracker/patches/verified/saturation/s5-admin-salt-ansible-aem/qubes-core-admin-s5b-r43.patch` and `qubes-core-admin-s5b-main.patch`. No separate entry in `/srv/lanes/qubeswave/history.tsv` or `docs/submissions.md`.

### Comparison with `r44`
- **Same vulnerable code present in `r44`:** Yes — `r44/qubes-core-admin/qubes/devices.py:283-290` still executes `self._set.add(assignment)` before `await self._vm.fire_event_async("device-pre-assign:" + self._bus, pre_event=True, ...)`.

### Cross-repo variant check (`qubesidx.py`)
- Ran `qubesidx.py similar r43:qubes-core-admin/qubes/devices.py:DeviceCollection.assign` and `qubesidx.py query 'fire_event_async pre_event add discard assign device state before pre event'`:
  - `qubes-core-admin/qubes/devices.py:278-319` (`DeviceCollection.update_assignment`): checked — fires `device-pre-assign:` *before* `self._set.discard`/`self._set.add` (clean).
  - `qubes-core-admin/qubes/devices.py:181-231` (`DeviceCollection.attach`): checked — fires `device-pre-attach:` before `device-attach:` without mutating `self._set` (clean).
  - `qubes-core-admin/qubes/devices.py:358-376` (`DeviceCollection.unassign`): checked — no `device-pre-unassign` pre-event exists; `device-unassign` is post-event (clean).
  - `qubes-core-admin/qubes/ext/block.py:642-657`, `qubes-app-linux-usb-proxy/qubesusbproxy/core3ext.py:604-619`, `qubes-gui-daemon/qubesguidaemon/mic.py:243-258`: `attach_and_notify` invokes pre-attach before `device-attach` (clean against pre-event ordering, though note `block.py:591` and `core3ext.py:738` update `self.devices_cache` before attach/qrexec without rollback on failure — separate extension-cache behavior outside chunk `Q43-D-0046`).

### Confidence
- **Medium:** High confidence in the deterministic bug (100% verified in `r43` and `r44`, previously patched in tracker `42-MEDIUM` but never upstreamed); medium security confidence because default Qubes OS policy restricts `admin.vm.device.*.Assign` to dom0 unless an opt-in GUI/management qube is configured with `admin-local-rwx`.
