# Findings for Chunk Q43-D-0050

## LEAD Q43-D-0050-01 | qubes-core-admin/qubes/utils.py:454 | path_to_sbdf omits PCI bridge parentage, subordinate_bus_number, root-bus, and canonicalization checks, allowing arbitrary cross-bridge PCI aliasing

### Trust Boundary and Call Chain
- **Trust boundary:**
  1. `delegated management/GUI qube (e.g., sys-gui or policy-scoped mgmt VM) -> dom0` via `qubesd` Admin API (`admin.vm.device.pci.Attach` / `admin.vm.device.pci.Assign`).
  2. `untrusted PCI-attached qube (e.g., sys-net, sys-usb, HVM) <- dom0` wrong-device passthrough across bridges after PCIe hotplug / bus renumbering when a VM holds a persistent multi-hop PCI assignment.
- **Exact call chain:**
  1. `qubes-core-admin/qubes/api/admin.py:1653` (`QubesAdminAPI.vm_device_attach`) / `1562` (`vm_device_assign`) -> `admin.py:1595` (`VirtualDevice.from_qarg`) -> `admin.py:1600` (`self.app.domains["dom0"].devices["pci"][_dev.port_id]`)
  2. `qubes-core-admin/qubes/devices.py:438` (`DeviceCollection.__getitem__`) fires `device-get:pci` -> `qubes-core-admin/qubes/ext/pci.py:394` (`on_device_get_pci`) -> `pci.py:581` (`_cache_get` -> `PCIDevice.__init__`)
  3. `qubes-core-admin/qubes/ext/pci.py:172-175`: calls `is_pci_path(port.port_id)` (`qubes/utils.py:513`) and, if true, `path_to_sbdf(port.port_id)` (`qubes/utils.py:454`); if false, falls back directly to `sbdf = port.port_id` (raw BDF).
  4. `qubes-core-admin/qubes/devices.py:213` (`DeviceCollection.attach`): checks `device in [ass.device for ass in self.get_attached_devices()]` using `VirtualDevice.__eq__` -> `Port.__eq__` (`qubes/device_protocol.py:284-290`, exact string equality on `port_id`), where `get_attached_devices()` (`pci.py:420`) builds canonical `port_id` via `sbdf_to_path(libvirt_name)`.
  5. `qubes-core-admin/qubes/ext/pci.py:436-467` (`PCIDeviceExtension.on_device_pre_attached_pci`): calls `path_to_sbdf(device.port_id)` (`qubes/utils.py:454`), then `bind_pci_to_pciback(vm.app, device)` (`pci.py:457`) and `vm.libvirt_domain.attachDevice(...)` (`pci.py:458`).
  6. For persistent assignments on VM start: `qubes-core-admin/qubes/ext/pci.py:531-539` (`on_domain_pre_start`) resolves `assignment.devices` via `PCIDevice.__init__` -> `is_pci_path` -> `path_to_sbdf`, then calls `bind_pci_to_pciback`.

### Attacker-Controlled Input, Vulnerable Code, and Failure Mechanism
- **Attacker-controlled input:** The `port_id` field inside the qrexec argument of `admin.vm.device.pci.{Attach,Assign,Detach}` (`dom0+<port_id>+<device_id>`), or a previously saved multi-hop PCI path in `qubes.xml` evaluated after hardware hotplug / bus renumbering.
- **Vulnerable code verbatim (`qubes-core-admin/qubes/utils.py:454-532`):**
```python
def path_to_sbdf(path: str):
    """
    Convert device path as done by *sbdf_to_path* back to SBDF
    :param path:
    :return:
    """

    regex = re.compile(
        r"\A(?P<bus>[0-9a-f]+)[_:]"
        r"(?P<device>[0-9a-f]+)[._](?P<function>[0-9a-f]+)\Z"
    )
    segment_re = re.compile(r"\A(?P<segment>[0-9a-f]{4})[_:](?P<rest>.*)\Z")

    # default segment
    segment = "0000"
    bus_offset = 0
    current_dev = ""
    for path_part in path.split("-"):
        if bus_offset == -1:
            # no such bus
            return None
        # first part may include segment
        if bus_offset == 0:
            segment_match = segment_re.match(path_part)
            if segment_match:
                segment = segment_match["segment"]
                path_part = segment_match["rest"]
        part_match = regex.match(path_part)
        if not part_match:
            raise ValueError(
                "Invalid PCI device path at {!r}".format(path_part)
            )
        bus_num = int(part_match["bus"], 16) + bus_offset
        current_dev = (
            f"{segment}:{bus_num:02x}:{part_match['device']}."
            f"{part_match['function']}"
        )
        if not os.path.lexists(f"{SYSFS_BASE}/bus/pci/devices/{current_dev}"):
            # the bus exists, but the device is gone
            return None
        try:
            with open(
                f"{SYSFS_BASE}/bus/pci/devices/"
                f"{current_dev}/secondary_bus_number",
                encoding="ascii",
            ) as f_bus_num:
                # this one is in decimal
                # this can raise ValueError, propagate it
                bus_offset = int(f_bus_num.read())
            if bus_offset == 255:
                # Failed read of config space returns 0xff
                return None
        except FileNotFoundError:
            # last device in chain
            bus_offset = -1

    return current_dev


def is_pci_path(device_id: str):
    """Check if given device id is already a device path.

    :param device_id: device id to check
    :return:
    """

    root_buses = [
        dev[3:].replace(":", "_")
        for dev in os.listdir(f"{SYSFS_BASE}/devices")
        if dev.startswith("pci")
    ]
    # add segment prefix for easier matching
    if len(device_id) > 2 and device_id[2] == "_":
        device_id = "0000_" + device_id
    path_re = re.compile(
        r"\A(" + "|".join(root_buses) + r")_[0-9a-f]{2}\.[0-9a-f]"
        r"(-[0-9a-f]{2}_[0-9a-f]{2}\.[0-9a-f])*\Z"
    )
    return bool(path_re.match(device_id))
```
- **What goes wrong:**
  1. **No parent-child sysfs topology or `subordinate_bus_number` check (`utils.py:485-507`):** At each hop, `path_to_sbdf` computes `bus_num = int(part_match["bus"], 16) + bus_offset` and checks only `os.path.lexists(f"{SYSFS_BASE}/bus/pci/devices/{current_dev}")`. It never verifies that `current_dev` is actually a child of the previous bridge in sysfs (e.g. walking `/sys/devices/pci{segment}:{root_bus}/{bridge}/{child}` or checking `os.readlink` parent) and never checks `bus_num <= subordinate_bus_number` (even though Qubes' own `tests-data/sysfs/sys` fixture includes `subordinate_bus_number` for every bridge). Consequently, any bridge with `secondary_bus_number = S` can be paired with an arbitrary bus offset `T - S` to resolve any PCI device in the segment on any bus `T >= S`, even under a completely different root complex or behind a broken `0xff` bridge.
  2. **No root-bus check on the first hop (`utils.py:473-490`):** Because `bus_offset` starts at `0` and `root_buses` is never checked, raw SBDFs like `c6_00.0`, `0000_c6_00.0`, or `0000:c6:00.0` resolve directly in `path_to_sbdf` even when `0000:c6` is not a root bus.
  3. **Non-canonical alias acceptance in `is_pci_path` and `path_to_sbdf`:** `sbdf_to_path` omits `"0000_"` for segment `0000`, yet `is_pci_path` and `path_to_sbdf` accept both `c0_03.5-00_00.0-00_00.0` and `0000_c0_03.5-00_00.0-00_00.0`, and `path_to_sbdf` also accepts `:`/`_` variants, multi-digit hex (`[0-9a-f]+`), bridge-skipping paths, and cross-bridge paths.
  4. **Misused `bus_offset == 0` guard (`utils.py:474`):** `if bus_offset == 0:` is used to detect the first path segment; if an intermediate bridge has `secondary_bus_number == 0`, `segment_re` can re-trigger on a subsequent hop and switch PCI segments.
  5. **Security impact:**
     - **Qrexec per-device deny-rule bypass & `DeviceAlreadyAttached` bypass:** Because qrexec matches service arguments literally (`qubes-core-qrexec/qrexec/policy/parser.py:1594`) and `DeviceCollection.attach` (`qubes/devices.py:213`) checks `DeviceAlreadyAttached` via exact `port_id` string equality against canonical `sbdf_to_path` output, a caller with delegated `admin.vm.device.pci.{Attach,Assign}` permission where specific critical dom0 PCI devices (e.g., NVMe root storage controller, GPU, USB controller) are blocked by canonical-`port_id` `deny` rules ahead of an `allow` rule can supply any alias (`0000_<canonical>`, raw BDF, or forged cross-bridge path `00_08.1-<delta>_00.0`) to bypass the policy and seize the denied dom0 PCI device. (Note: `devices_denied` interface-class checks in `qubes/ext/admin.py:227-232` still evaluate against the resolved `libvirt_name`.)
     - **Wrong-device PCI passthrough after hotplug / bus renumbering:** On a system where a VM has a persistent multi-hop PCI assignment behind a hotplugged PCIe switch/dock (e.g., with `identity="*"` from R4.2->R4.3 `load_extras` migration at `qubes/vm/__init__.py:496`, or where two identical controllers exist on different bridges because `PCIDevice._serial` is never populated at `qubes/ext/pci.py:303-347`), unplugging or renumbering the bridge shrinks its `subordinate_bus_number`, yet `path_to_sbdf` resolves the non-zero relative bus offset onto an unrelated PCI device behind another bridge and passes that device to the untrusted VM.

### Preconditions and Unverified Assumptions
- **Under Qubes OS defaults:** `qubes-core-admin/qubes-rpc-policy/include/admin-local-rwx` is empty by default, so ordinary AppVMs cannot invoke `admin.vm.device.pci.*`.
- The Admin API policy-bypass vector requires a non-default delegated policy granting a non-dom0 qube (such as `sys-gui` or a custom management VM) `admin.vm.device.pci.{Attach,Assign}` with per-device `deny` rules for sensitive dom0 PCI devices before an `allow` rule.
- The hotplug/bus-renumbering wrong-device passthrough vector applies even in default dom0 setups, provided a VM has a persistent multi-hop PCI assignment with a non-zero relative bus offset behind a bridge whose subordinate bus range shrinks and overlaps another bridge's bus number, and either `identity="*"` or an identical `vendor:product::class` PCI device sits at the colliding bus/slot/function.
- Live libvirt attach behavior with a duplicate non-canonical `port_id` (after bypassing `DeviceAlreadyAttached`) has not been tested on real Xen hardware; libvirt may reject attaching an already-attached PCI device to the same domain, whereas the qrexec deny-rule bypass attaches an unattached dom0 device cleanly.

### Decisive Verification Observation
- Using Qubes' own `qubes-core-admin/tests-data/sysfs/sys` fixture (where `0000:00:08.1` has `secondary_bus_number=2, subordinate_bus_number=2`, `0000:c0:03.1` has `secondary_bus_number=255`, and `0000:c0:03.5/0000:c5:00.0/0000:c6:00.0` lives on root bus `pci0000:c0`), confirm that before fix:
  - `is_pci_path("00_08.1-c4_00.0") == True` and `path_to_sbdf("00_08.1-c4_00.0") == "0000:c6:00.0"` (cross-root-complex, exceeding `subordinate_bus_number=2`);
  - `is_pci_path("00_08.1-bf_00.0") == True` and `path_to_sbdf("00_08.1-bf_00.0") == "0000:c1:00.0"` (bypasses broken `0xff` bridge `0000:c0:03.1`);
  - `is_pci_path("c0_03.5-01_00.0") == True` and `path_to_sbdf("c0_03.5-01_00.0") == "0000:c6:00.0"` (skips intermediate bridge `0000:c5:00.0`);
  - `path_to_sbdf("c6_00.0") == "0000:c6:00.0"` and `path_to_sbdf("0000_c0_03.5-00_00.0-00_00.0") == "0000:c6:00.0"`.
- After fix (walking parent sysfs directories from `/sys/devices/pci{segment}:{root_bus}` and requiring exact round-trip canonicality `sbdf_to_path(sbdf) == path` or checking direct child parentage and `subordinate_bus_number`), all forged cross-bridge, skipped-bridge, and non-root-bus paths must return `None` (or raise `ValueError`), and only the true sysfs topology path should resolve.

### Duplicate Check
- Checked `/srv/lanes/qubeswave/history.tsv` (159 `qubes-core-admin` rows) and `/srv/lanes/qubeswave/ref/tracker/`: **New.** `ADV:42-MEDIUM` / `qubes-core-admin#1009` covers PCI option truthiness (`permissive=False`); `ADV:92-LOW-OPTIN` (`qubes-issues#11423`) covers `sys-gui` Salt policy adding `admin-local-rwx`; `RETRACTED-19` (`qubes-issues#11323`) covered backend-domain and `devices_denied` checks. None cover `path_to_sbdf` / `is_pci_path` topology validation or PCI path aliasing.

### Other Tree (`r44`) Check
- **Present identically in `r44`:** `qubes-core-admin/qubes/utils.py:475-553` (`path_to_sbdf` and `is_pci_path`) and `qubes-core-admin/qubes/ext/pci.py:181-184,448` in `r44` are byte-for-byte identical to `r43`.

### Cross-Repo Variant Check
- `qubesidx.py similar r43:qubes-core-admin/qubes/utils.py:path_to_sbdf` and `qubesidx.py query 'PCI device path to SBDF secondary_bus_number sysfs topology'` and `qubesidx.py query 'device port_id canonicalization alias bypass policy already attached'`:
  - Checked `qubes-core-admin/qubes/ext/pci.py:PCIDevice.__init__` (`154-196`) and `on_device_pre_attached_pci` (`435-475`): directly call `is_pci_path`/`path_to_sbdf` and also fall back to raw BDF when `is_pci_path` is `False`, amplifying the aliasing bug.
  - Checked `qubes-core-admin/qubes/ext/block.py:BlockDeviceExtension.device_get` (`390-407`): looks up `/qubes-block-devices/{port_id}/` directly in QubesDB; no multi-hop bus offset arithmetic.
  - Checked `qubes-app-linux-usb-proxy/src/usb-export:resolve_device` (`41-81`): resolves USB sysfs `$SYS_USB_DEVICES/$device` directly by USB port string (`*-*`) or unique `lsusb -d`, rejecting `:`; no bus-offset addition.
  - Checked `qubes-core-admin/linux/aux-tools/startup-misc.sh:bind_to_pciback` (`22-30`): dom0 boot script binding static SBDFs from kernel cmdline; no path-to-SBDF resolution.
  - Checked `qubes-core-admin/qubes/device_protocol.py:Port.__eq__` (`284-291`) and `DeviceCollection.detach` (`qubes/devices.py:321-356`): compare `port_id` by raw string equality, confirming that any non-canonical `port_id` alias breaks equality against canonical `sbdf_to_path` output.

### Confidence
- **Medium:** The missing topology/parentage/root-bus/canonicality checks in `path_to_sbdf` are deterministic and verified directly against Qubes' own `tests-data/sysfs/sys` fixture (and identical in `r44`), and defeat both exact-argument PCI deny policies and PCI hotplug isolation invariants; confidence is `medium` rather than `high` solely because the attacker-driven Admin API path requires non-default delegated `admin.vm.device.pci.*` policy (e.g., GuiVM/mgmt VM with per-port deny rules), and the default-config hotplug path requires a multi-hop PCI assignment plus hardware/bus renumbering.

---

## LEAD Q43-D-0050-02 | qubes-core-admin/qubes/utils.py:394 | Uncaught ValueError from sbdf_to_path via LocalVM.load_extras (and root-bus-dependent is_pci_path) persistently crashes qubesd on startup

### Trust Boundary and Call Chain
- **Trust boundary:** `delegated management/GUI qube (with admin.vm.device.pci.Assign) -> dom0` persistent DoS (`qubesd` fails to start after saving `qubes.xml`), plus a dom0 reliability crash on reboot when an assigned multi-hop PCI device's root bus is no longer present.
- **Exact call chain:**
  1. Attacker with `admin.vm.device.pci.Assign` permission calls `admin.vm.device.pci.Assign+dom0+<invalid_port_id>+_` with payload `b"mode='required'"` (`qubes-core-admin/qubes/api/admin.py:1562-1580`).
  2. `admin.py:1564` -> `load_device_info("pci", check_qarg=True)` (`admin.py:1582-1597`): `VirtualDevice.from_qarg` decodes `_` to `device_id="*"`; line 1596 checks `if _dev.port_id == "*" or _dev.device_id == "*": return _dev`, bypassing `PCIDevice.__init__` validation completely.
  3. `admin.py:1579` -> `DeviceCollection.assign` (`qubes/devices.py:233-266`) adds the assignment to `self._set` and fires `device-pre-assign:pci`, which has **no handler** in `qubes-core-admin/qubes/ext/pci.py`.
  4. `admin.py:1580` -> `self.app.save()` persists `<device backend-domain="dom0" id="<invalid_port_id>" mode="required"/>` into `/var/lib/qubes/qubes.xml`.
  5. On next `qubesd` restart (or any `qubes.Qubes()` load), `LocalVM.load_extras()` (`qubes-core-admin/qubes/vm/__init__.py:503-523`) sees `devclass == "pci" and port_id != "*" and not is_pci_path(port_id)` (`qubes/utils.py:513`) and calls `sbdf_to_path(port_id)` (`qubes/utils.py:373`).
  6. `sbdf_to_path` (`qubes/utils.py:393-395`) raises `ValueError("Invalid device identifier: ...")`. `LocalVM.load_extras()` only catches `KeyError` (`qubes/vm/__init__.py:523`), leaving `ValueError` uncaught and aborting `qubesd` initialization.
  7. Secondary non-adversarial trigger via `is_pci_path` (`qubes/utils.py:513-532`): if a VM has a legitimate saved multi-hop PCI path (e.g., `c0_03.5-00_00.0-00_00.0`) whose root bus (`pci0000:c0`) is absent on a subsequent boot (e.g., removed hardware/eGPU or restored config on another machine), `is_pci_path` checks only live `/sys/devices/pci*` and returns `False`; `LocalVM.load_extras()` then passes the multi-hop path into `sbdf_to_path`, which fails its single-SBDF regex and raises the same uncaught `ValueError`, crashing `qubesd`.

### Attacker-Controlled Input, Vulnerable Code, and Failure Mechanism
- **Attacker-controlled input:** `<invalid_port_id>` in the qrexec argument `dom0+<invalid_port_id>+_` of `admin.vm.device.pci.Assign` (any valid qrexec argument string that does not match `is_pci_path` or `sbdf_to_path`'s SBDF regex, e.g., `notapcipath`).
- **Vulnerable code verbatim (`qubes-core-admin/qubes/utils.py:381-396` and `513-532`, plus caller `qubes-core-admin/qubes/vm/__init__.py:501-524`):**
```python
# qubes-core-admin/qubes/utils.py:381-396
    regex = re.compile(
        r"\A(?:pci_)?((?P<segment>[0-9a-f]{4})[_:])?(?P<bus>[0-9a-f]{2})[_:]"
        r"(?P<device>[0-9a-f]{2})[._](?P<function>[0-9a-f])\Z"
    )
    sysfs_pci_devs_base = f"{SYSFS_BASE}/bus/pci/devices"

    root_buses = [
        dev[3:]
        for dev in os.listdir(f"{SYSFS_BASE}/devices")
        if dev.startswith("pci")
    ]

    dev_match = regex.match(device_id)
    if not dev_match:
        raise ValueError("Invalid device identifier: {!r}".format(device_id))

# qubes-core-admin/qubes/utils.py:513-532
def is_pci_path(device_id: str):
    root_buses = [
        dev[3:].replace(":", "_")
        for dev in os.listdir(f"{SYSFS_BASE}/devices")
        if dev.startswith("pci")
    ]
    # add segment prefix for easier matching
    if len(device_id) > 2 and device_id[2] == "_":
        device_id = "0000_" + device_id
    path_re = re.compile(
        r"\A(" + "|".join(root_buses) + r")_[0-9a-f]{2}\.[0-9a-f]"
        r"(-[0-9a-f]{2}_[0-9a-f]{2}\.[0-9a-f])*\Z"
    )
    return bool(path_re.match(device_id))
```
```python
# qubes-core-admin/qubes/vm/__init__.py:501-524
                    port_id = node.get("id", "*")
                    # migration from plain BDF to PCI path
                    if (
                        devclass == "pci"
                        and port_id != "*"
                        and not is_pci_path(port_id)
                    ):
                        port_id = sbdf_to_path(port_id) or port_id
                    ...
                    self.devices[devclass].load_assignment(device_assignment)
                except KeyError:
```
- **What goes wrong:** Neither `admin.vm.device.pci.Assign` (when `device_id='*'`) nor `PCIDeviceExtension` (missing `device-pre-assign:pci`) validates `port_id` before saving `qubes.xml`, while `is_pci_path` rejects valid multi-hop PCI paths whenever their root bus is absent from live `/sys/devices/pci*`, and `LocalVM.load_extras` calls `sbdf_to_path(port_id)` without catching `ValueError`. Any persisted non-BDF `port_id` (or multi-hop PCI path on a missing root bus) causes `qubes.Qubes()` / `qubesd` to abort with an unhandled `ValueError` on every startup until `/var/lib/qubes/qubes.xml` is manually edited.

### Preconditions and Unverified Assumptions
- **Under Qubes OS defaults:** `admin.vm.device.pci.Assign` is denied to ordinary AppVMs (`include/admin-local-rwx` is empty by default). Triggering the attacker-driven DoS requires a non-default delegated policy granting `admin.vm.device.pci.Assign` to a non-dom0 qube (such as `sys-gui` / `sys-gui-gpu` or a management VM; note `ADV:92` showed `sys-gui` receives `admin-local-rwx` even in limited configurations).
- The root-bus-absent crash requires no attacker and occurs on any Qubes system where a VM has a saved multi-hop PCI assignment under a secondary root bus (e.g., `pci0000:c0` on multi-root-complex AMD/server hardware) that is absent when `qubes.xml` is loaded.
- Note that the root cause spans both this chunk (`is_pci_path`'s live-sysfs coupling and `sbdf_to_path`'s `ValueError`) and outside callers (`qubes/vm/__init__.py:508` not catching `ValueError`, and `qubes/ext/pci.py` lacking a `device-pre-assign:pci` handler).

### Decisive Verification Observation
- Calling `admin.vm.device.pci.Assign` on a test VM with `arg="dom0+notapcipath+_"` and payload `b"mode='required'"` succeeds and writes `<device backend-domain="dom0" id="notapcipath" mode="required"/>` to `qubes.xml`; reloading `qubes.Qubes()` then raises an unhandled `ValueError: Invalid device identifier: 'notapcipath'` from `qubes/utils.py:394` via `qubes/vm/__init__.py:508`.
- Separately, loading a `qubes.xml` containing a valid multi-hop PCI path `<device backend-domain="dom0" id="c0_03.5-00_00.0-00_00.0" mode="required"/>` when `SYSFS_BASE/devices` lacks `pci0000:c0` yields `is_pci_path(...) == False` and triggers the same unhandled `ValueError` in `sbdf_to_path`.

### Duplicate Check
- Checked `/srv/lanes/qubeswave/history.tsv` and `/srv/lanes/qubeswave/ref/tracker/`: **New.** No QSB, prior advisory, or PR covers `sbdf_to_path` / `is_pci_path` `ValueError` crashing `LocalVM.load_extras` / `qubesd` startup.

### Other Tree (`r44`) Check
- **Present identically in `r44`:** `qubes-core-admin/qubes/utils.py:394-472,534-553`, `qubes-core-admin/qubes/vm/__init__.py:539-545`, `qubes-core-admin/qubes/api/admin.py` (`load_device_info` short-circuit on `device_id == "*"`), and `qubes-core-admin/qubes/ext/pci.py` (no `device-pre-assign:pci` handler) all retain the same behavior in `r44`.

### Cross-Repo Variant Check
- `qubesidx.py similar r43:qubes-core-admin/qubes/utils.py:sbdf_to_path` and `qubesidx.py query 'load_extras qubes.xml device assignment validation crash ValueError'`:
  - Checked `qubes-app-linux-usb-proxy/qubesusbproxy/core3ext.py:on_device_assign_usb` (`764-771` in `r44` / `798-805` in `r43`): implements `device-pre-assign:usb` (rejects options), and `LocalVM.load_extras` does not run a migration helper on `usb` or `block` `port_id`s, so USB/block assignments do not hit this `load_extras` `ValueError` crash.
  - Checked `qubes-core-admin/qubes/vm/__init__.py:BaseVM.load_extras` (`315-327`): only loads features and tags; no device migration call.
  - Checked `qubes-core-admin/qubes/ext/pci.py:PCIDevice.__init__` (`154-196`): the `libvirt_name` caller pre-validates with `_libvirt_regex`, so it cannot trigger `sbdf_to_path`'s `ValueError` on non-matching input.

### Confidence
- **Low:** The crash path is mechanically certain, deterministic, and verified against `r43` and `r44`, but confidence as a cross-boundary security vulnerability is `low` because (1) ordinary AppVMs cannot invoke `admin.vm.device.pci.Assign` under Qubes OS defaults (requires delegated GuiVM/mgmt policy, which is already a highly privileged domain), and (2) the missing input validation and uncaught exception live primarily in callers outside this chunk (`qubes/ext/pci.py` and `qubes/vm/__init__.py:508`), with `is_pci_path`/`sbdf_to_path` forming the crash mechanism.
