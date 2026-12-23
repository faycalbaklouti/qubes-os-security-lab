# Security Audit Findings — Chunk Q44-G-0096

## LEAD Q44-G-0096-01 | qubes-core-admin/qubes/devices.py:283 | DeviceCollection.assign adds assignment to _set before awaiting vetoable device-pre-assign event

### Trust boundary and call chain
- **Trust boundary:** Delegated `GuiVM` / `MgmtVM` (any domain granted `admin.vm.device.<bus>.Assign` via `include/admin-local-rwx`) -> `dom0` (`qubesd`). In a default Qubes OS installation without a delegated GuiVM/MgmtVM, only `dom0` can call `admin.vm.device.<bus>.Assign`, making it a dom0 state-corruption / error-path bug; with a GuiVM (`sys-gui` / `sys-gui-gpu`) or delegated MgmtVM, it is a cross-boundary veto-bypass and persistent state-poisoning defect in `qubesd`.
- **Exact call chain:**
  1. Caller invokes `admin.vm.device.<bus>.Assign` (`qubes-core-admin/qubes-rpc-policy/90-admin-default.policy.header:23,31` and `qubes-core-admin/qubes-rpc-policy/generate-admin-policy:45-64` -> `include/admin-local-rwx`).
  2. `QubesAdminAPI.vm_device_assign` (`qubes-core-admin/qubes/api/admin.py:2049-2068`) parses `self.arg` via `self.load_device_info(devclass, check_qarg=True)` (`admin.py:2051`), deserializes `untrusted_payload` including arbitrary `_<key>='<val>'` options via `DeviceAssignment.deserialize(untrusted_payload, expected_device=dev)` (`admin.py:2053-2055`), fires `admin-permission:admin.vm.device.<bus>.Assign` (`admin.py:2057-2061`), and awaits `self.dest.devices[devclass].assign(assignment)` (`admin.py:2067`).
  3. `DeviceCollection.assign` (`qubes-core-admin/qubes/devices.py:261-296`) inserts `assignment` into `self._set` (`devices.py:283`) *before* awaiting `device-pre-assign:<bus>` (`devices.py:285-290`).
  4. A bus extension's `device-pre-assign:<bus>` handler rejects the assignment by raising an exception — e.g., `USBDeviceExtension.on_device_assign_usb` (`qubes-app-linux-usb-proxy/qubesusbproxy/core3ext.py:764-771`) or `MicDeviceExtension.on_device_assign_mic` (`qubes-gui-daemon/qubesguidaemon/mic.py:196-203`) whenever `options` is non-empty.
  5. The exception propagates out of `assign()` and `vm_device_assign()` (skipping `self.app.save()` at `admin.py:2068`), leaving `assignment` permanently inside `self._set` in live `qubesd` memory.
  6. Any subsequent unrelated `app.save()` serializes `self.devices[devclass].get_assigned_devices()` via `BaseVM.__xml__` (`qubes-core-admin/qubes/vm/__init__.py:596-612`), persisting the rejected assignment and its rejected options into `qubes.xml`. On VM start or device hotplug, auto-attach loops (`qubes-core-admin/qubes/ext/utils.py:89-108`, `qubes-app-linux-usb-proxy/qubesusbproxy/core3ext.py:530-550`, `qubes-gui-daemon/qubesguidaemon/mic.py:313-334`) read `get_assigned_devices()` and select the poisoned assignment.

### Attacker control, vulnerable code, and impact
- **What the attacker controls:** A caller permitted to invoke `admin.vm.device.<bus>.Assign` controls the target `(backend_domain, port_id, device_id)` in `self.arg` and the `mode` and `_<option>` dictionary in `untrusted_payload`.
- **Vulnerable code (`qubes-core-admin/qubes/devices.py:261-296`):**
```python
    async def assign(self, assignment: DeviceAssignment):
        """
        Assign device to domain.
        """
        if assignment.devclass != self._bus:
            raise ValueError(
                f"Trying to assign {assignment.devclass} device "
                f"when {self._bus} device expected."
            )

        device = assignment.virtual_device
        if assignment in self.get_assigned_devices():
            raise DeviceAlreadyAssigned(
                f"{self._bus} device {device!s} "
                f"already assigned to {self._vm!s}"
            )

        # avoid putting MANUAL assigment to qubes.xml
        if not assignment.attach_automatically:
            raise ValueError("Only auto-attachable devices can be assigned.")

        self._validate_mode_supported(assignment.mode)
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
- **What goes wrong:**
  1. **Veto bypass and persistent state corruption:** `self._set.add(assignment)` executes at line 283 before the vetoable `pre_event=True` event `device-pre-assign:<bus>` at lines 285-290. When a `device-pre-assign:<bus>` handler raises an exception (such as `USBDeviceExtension.on_device_assign_usb` or `MicDeviceExtension.on_device_assign_mic` rejecting non-empty `options`, or any third-party/future `device-pre-assign` validator), `assign()` fails and returns an error to the caller, yet `self._set` retains the rejected `DeviceAssignment` with its rejected options.
  2. **Poisoning of `qubes.xml`, subsequent assignments, and auto-attach:**
     - `admin.vm.device.<bus>.Assigned` immediately reports the rejected assignment as assigned.
     - Subsequent legitimate `assign()` calls for the same `(backend_domain, port_id, device_id)` fail with `DeviceAlreadyAssigned` (line 272).
     - The next unrelated `self.app.save()` writes the rejected assignment and its rejected options to `qubes.xml` (`qubes/vm/__init__.py:599-609`).
     - On VM start or device hotplug, auto-attach selects the most specific assignment from `get_assigned_devices()` (`ext/utils.py:90-108`, `core3ext.py:531-550`, `mic.py:314-334`), causing `attach_and_notify` to invoke `device-pre-attach` with the rejected options (failing attachment and shadowing any lower-specificity valid assignment for that device).
  3. **Secondary async race if fixed naively:** Moving `self._set.add(assignment)` after `await self._vm.fire_event_async("device-pre-assign:" + self._bus, ...)` introduces an `await` yield between the duplicate check at line 272 and `self._set.add(assignment)`, allowing two concurrent `assign()` coroutines for the same device key to pass line 272 and trigger `AssertionError` at `AssignedCollection.add` (`devices.py:508`, `assert key not in self._dict`) unless duplicate membership is re-checked after the `await`.
  4. Compare with `DeviceCollection.update_assignment` (`devices.py:339-347`), which already awaits `device-pre-assign:<bus>` *before* mutating `self._set`.

### Preconditions and unverified assumptions
- **Preconditions under Qubes OS defaults:**
  - Under default Qubes OS policy (`90-admin-default.policy.header:23,31` and `include/admin-local-rwx`), no untrusted AppVM can call `admin.vm.device.<bus>.Assign`.
  - Crossing a trust boundary requires an opt-in GuiVM (`sys-gui` / `sys-gui-gpu`) or delegated MgmtVM granted `admin.vm.device.<bus>.Assign` on target qubes.
  - Without a delegated Admin API caller, the bug is still triggerable in dom0 whenever an admin passes an unsupported option to a bus with a `device-pre-assign` handler (`usb` or `mic`), leaving phantom rejected state in `qubesd` and `qubes.xml`.
- **Assumptions not verified live:** Review is source-only; live `qubesd` / `sys-gui` policy configuration on a running system was not executed.

### Decisive verification observation
- Call `DeviceCollection.assign(assignment)` (or `admin.vm.device.usb.Assign` / `admin.vm.device.mic.Assign`) with a valid `auto-attach` assignment carrying a non-empty option (e.g., `options={"foo": "bar"}`) while a `device-pre-assign:<bus>` handler raises `QubesException` (as in `qubesusbproxy/core3ext.py:764-771` and `qubesguidaemon/mic.py:196-203`).
- **Pre-fix observation:** `assign()` raises `QubesException`, yet `list(collection.get_assigned_devices())` contains `assignment` (with `options={"foo": "bar"}`), a subsequent valid `assign()` for the same device with `options={}` raises `DeviceAlreadyAssigned`, and `vm.__xml__()` serializes the rejected `<device>` and `<option name="foo">bar</option>` elements.
- **Post-fix observation:** After moving `self._set.add(assignment)` after `await self._vm.fire_event_async("device-pre-assign:" + self._bus, ...)` and re-checking duplicate assignment after the `await`, a rejected `assign()` leaves `list(collection.get_assigned_devices())` empty, a subsequent valid `assign()` succeeds, and two concurrent `assign()` coroutines for the same key raise `DeviceAlreadyAssigned` instead of `AssertionError`.

### Duplicate check against history.tsv and ref/tracker/
- **Already reported in internal tracker, NOT yet fixed upstream in `r44` or `r43`:**
  - `history.tsv:183` (`ADV:42-MEDIUM-pci-permissive-truthiness-backup-device-modes-remote-support-salt-ansible-and-aem`) and `ref/tracker/advisories/02-outside-threat-model-worth-fixing/42-MEDIUM-pci-permissive-truthiness-backup-device-modes-remote-support-salt-ansible-and-aem.md:22` document this exact issue (`"It also runs device-pre-assign before changing self._set and checks DeviceAlreadyAssigned again afterwards"`), noting `"The rest not sent"` upstream.
  - Matching tracker patches exist in `ref/tracker/patches/verified/saturation/s5-admin-salt-ansible-aem/qubes-core-admin-s5b-main.patch` (PATCH 2/7 lines 107-130 and PATCH 6/7 lines 327-348) and `qubes-core-admin-s5b-r43.patch`.

### r43 tree comparison
- **Affected in `r43`:** Yes. `/srv/lanes/qubeswave/trees/r43/qubes-core-admin/qubes/devices.py:253-260` contains the exact same bug (`self._set.add(assignment)` on line 253 before `await self._vm.fire_event_async("device-pre-assign:" + self._bus, pre_event=True, ...)` on lines 255-260).

### Cross-repo variant check
- **`qubesidx.py similar -k 10 r44:qubes-core-admin/qubes/devices.py:DeviceCollection.assign`:**
  - Checked all returned neighbors:
    - `DeviceCollection.attach` (`qubes/devices.py:188-248`): fires `device-pre-attach` before `device-attach`, does not mutate `self._set`. Clean.
    - `DeviceCollection.update_assignment` (`qubes/devices.py:308-350`): awaits `device-pre-assign:<bus>` (lines 339-344) *before* `self._set.discard` / `self._set.add` (lines 346-347). Clean.
    - `DeviceCollection.unassign` (`qubes/devices.py:389-407`): no `device-pre-unassign` event exists; discards from `self._set` before post-event `device-unassign`. Clean.
    - `QubesAdminAPI.vm_device_assign`, `vm_device_set_required`, `vm_device_unassign` (`qubes/api/admin.py:2038-2230`): all call `fire_event_for_permission` before delegating to `DeviceCollection` and call `self.app.save()` only after success. Clean.
- **`qubesidx.py query --tree r44 -k 10 "mutate state add before fire_event_async pre_event validation"` plus grep for all `pre_event=True` sites across `r44`:**
  - Checked `qubes/features.py:69-84` (`domain-feature-pre-set:` fired before `super().__setitem__`), `qubes/__init__.py:252-265,293-333` (`property-pre-set:`/`property-pre-reset:` fired before mutation), `qubes/app.py:841-845` (`domain-pre-delete` fired before `del self._dict[vm.qid]`), `qubes/app.py:1828-1832` (`pool-pre-delete` fired before `del self.pools[name]`), and `qubes/vm/mix/net.py:374-388,573-580` (`property-pre-set:netvm` fired before post-event/feature deletion). None of those exhibit the premature-mutation pattern; `DeviceCollection.assign` is the sole instance found in `qubes-core-admin`.

### Confidence
- **Confidence:** `medium` (high certainty that the pre-event state-corruption / veto-bypass bug exists verbatim in both `r44` and `r43`, tempered to `medium` as a security lead because reaching it across a trust boundary requires a non-default GuiVM/MgmtVM with `admin.vm.device.<bus>.Assign` permission, and it is already cataloged as a non-QSB tracker item under `ADV:42`).
