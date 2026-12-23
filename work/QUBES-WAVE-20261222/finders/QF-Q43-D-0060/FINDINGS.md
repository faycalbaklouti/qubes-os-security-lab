# Security Audit Findings — Q43-D-0060 (`qubes-core-admin/qubes/ext/pci.py:1-584`)

## LEAD Q43-D-0060-01 | qubes-core-admin/qubes/ext/pci.py:507 | Compromised PCI-holding guest can OOM dom0 qubesd, hang live PCI detach indefinitely, or veto hardware revocation via `qubes.DetachPciDevice`

- **Trust boundary & call chain**:
  - Boundary: `guest -> dom0` (specifically a compromised PCI-holding qube — such as a PV `sys-net`, PV `sys-usb`, or PV qube with a passed-through PCI device, and any running HVM PCI qube if HVM live detach is later enabled — attacking dom0 `qubesd`).
  - Call chain:
    1. `QubesAdminAPI.vm_device_detach` (`qubes-core-admin/qubes/api/admin.py:1680-1689`)
    2. `DeviceCollection.detach` (`qubes-core-admin/qubes/devices.py:323-348`) fires `device-pre-detach:pci` (`pre_event=True`)
    3. `PCIDeviceExtension.on_device_pre_detached_pci` (`qubes-core-admin/qubes/ext/pci.py:477-528`)
    4. `QubesVM.run_service_for_stdio` (`qubes-core-admin/qubes/vm/qubesvm.py:1912-1941`) -> `QubesVM.run_service` (`qubes-core-admin/qubes/vm/qubesvm.py:1835-1910`) spawns `qrexec-client -d <vm> root:QUBESRPC qubes.DetachPciDevice dom0` with `stdout=subprocess.PIPE, stderr=subprocess.PIPE` and awaits unbounded `p.communicate(input=...)`.

- **Attacker control, vulnerable code, and failure mode**:
  - An attacker with root in the target PCI-holding guest controls `/etc/qubes-rpc/qubes.DetachPciDevice` (and the guest `qrexec-agent`). They control the service's stdout and stderr byte volume, execution duration, and exit code.
  - Vulnerable code (`qubes-core-admin/qubes/ext/pci.py:506-528`):
    ```python
        try:
            await vm.run_service_for_stdio(
                "qubes.DetachPciDevice",
                user="root",
                input="00:{}".format(vmdev).encode(),
            )
            vm.libvirt_domain.detachDevice(
                vm.app.env.get_template("libvirt/devices/pci.xml").render(
                    device=device,
                    vm=vm,
                    power_mgmt=vm.app.domains[0].features.get(
                        "suspend-s0ix", False
                    ),
                )
            )
        except (subprocess.CalledProcessError, libvirt.libvirtError) as e:
            vm.log.exception(
                "Failed to detach PCI device {!r} on the fly,"
                " changes will be seen after VM restart.".format(
                    device.port_id
                ),
                e,
            )
            raise
    ```
  - What goes wrong:
    1. **Unbounded dom0 `qubesd` heap exhaustion (OOM DoS)**: `on_device_pre_detached_pci` discards the return value of `run_service_for_stdio`, yet `run_service_for_stdio` (`qubesvm.py:1926-1934`) defaults to `stdout=subprocess.PIPE, stderr=subprocess.PIPE` and runs `await p.communicate(input=input)` with no byte limit (unlike `qubes/ext/audio.py:107-113`, which explicitly passes `stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL`). Streaming arbitrary output from the guest causes `qubesd` to allocate memory without bound until OOM-killed in dom0, disrupting management of all qubes.
    2. **Indefinite hang**: Neither `on_device_pre_detached_pci` nor `QubesVM.run_service_for_stdio` nor `QubesDaemonProtocol` (`qubes/api/__init__.py`) enforces an execution timeout (`qrexec-client`'s `-w` only bounds initial vchan connection setup, `qubes-core-qrexec/daemon/qrexec-client.c:406`). Sleeping or holding stdout open stalls the detach handler indefinitely and leaks the `qrexec-client` subprocess without reaching `detachDevice`.
    3. **Hardware revocation veto**: Returning any non-zero exit code raises `subprocess.CalledProcessError`, which skips `vm.libvirt_domain.detachDevice(...)` and re-raises at `pci.py:528`. Because `device-pre-detach:pci` is a `pre_event`, the compromised guest vetoes dom0's explicit attempt to revoke live PCI hardware access.
  - Note: All three guest-controlled effects execute at `pci.py:507` **before** the unrelated functional bug at `pci.py:513` (missing `options={}` causing `jinja2.exceptions.UndefinedError` on live detach).

- **Preconditions under Qubes OS defaults & unverified assumptions**:
  - dom0 must initiate a live PCI detach (`qvm-pci detach` / `admin.vm.device.pci.Detach`) on a running PCI-holding qube whose device is not blocked by a `required` assignment (i.e., either attached manually or unassigned first via `qvm-pci unassign`, per `qubes/devices.py:333-342`).
  - On stock Qubes OS 4.3, `sys-net` and `sys-usb` default to HVM with stubdomains, where `xl pci-list <vm.xid>` (`pci.py:490`) returns empty output and hits the early return at `pci.py:502-504` before reaching line 507 (documented in tracker proof `QubesOS__qubes-core-admin__pci-live-detach`). Consequently, on stock R4.3 line 507 is reachable today only for **PV** PCI-holding qubes (supported by `pci.py:447`, which blocks only `pvh`), and will become reachable for HVM qubes if HVM live PCI detach is fixed later.
  - Unverified assumption: dom0 systemd `qubesd.service` memory limits (`MemoryMax=`) were not inspected in this source-only audit; either `qubesd` itself is OOM-killed (breaking all qube management) or dom0 memory pressure affects other dom0 services.

- **Decisive verification observation**:
  - With a running PV qube that has a PCI device attached and unassigned (or manually attached), replace its `qubes.DetachPciDevice` service with (a) a script that writes a bounded large stream (e.g., 256 MiB) to stdout/stderr, (b) a script that sleeps indefinitely, and (c) a script that exits with status 1. Trigger `qvm-pci detach` from dom0 and observe: (a) `qubesd` RSS grows linearly with guest output volume until EOF/OOM, (b) `qvm-pci detach` blocks indefinitely with `qrexec-client` remaining alive and the PCI device remaining attached, and (c) `qvm-pci detach` aborts before `libvirt_domain.detachDevice()` is called while the guest retains the PCI device.

- **Duplicate check**:
  - Checked `/srv/lanes/qubeswave/history.tsv` and `/srv/lanes/qubeswave/ref/tracker/`.
  - **New.** Tracker proof `QubesOS__qubes-core-admin__pci-live-detach` and `ADV:86-LOW-xen-msix-stale-entry-after-forced-pci-detach` covered functional live-detach bugs (`xl pci-list` empty on HVM, `vdevfn` `00.0` on PV, missing `options={}` in `pci.xml`, missing `<driver name="xen"/>`), and none reported guest-controlled unbounded `run_service_for_stdio` memory growth, missing timeout hang, or detach veto.

- **`r44` parity**:
  - **Yes — identical vulnerable code in `r44`** (`qubes-core-admin/qubes/ext/pci.py:515-538`).

- **Cross-repo variant check**:
  - Ran `qubesidx.py similar r43:qubes-core-admin/qubes/ext/pci.py:PCIDeviceExtension.on_device_pre_detached_pci` and `qubesidx.py query --tree r43 "run_service_for_stdio guest detach unbounded stdout no timeout"`, plus `rg` across `r43`.
  - Checked hits:
    - **Vulnerable variant**: `qubes-core-admin/qubes/storage/__init__.py:709` (`Storage.resize` -> `await self.vm.run_service_for_stdio("qubes.ResizeDisk", input=volume.name.encode(), user="root")`) — discards stdout, buffers unbounded stdout/stderr with no timeout in dom0 `qubesd`.
    - **Vulnerable variant**: `qubes-app-linux-usb-proxy/qubesusbproxy/core3ext.py:744` (`on_device_attach_usb` -> `await vm.run_service_for_stdio("qubes.USBAttach", ...)`) and `core3ext.py:786` (`on_device_detach_usb` -> `await backend.run_service_for_stdio("qubes.USBDetach", ...)`) — `sys-usb` / target guest controls unbounded stdout/stderr, hang duration, and detach exit status in dom0 `qubesd`.
    - **Vulnerable variant**: `qubes-desktop-linux-common/qubesappmenusext/__init__.py:74,81,100,107` (`update_appmenus` / `remove_appmenus` -> `await guivm.run_service_for_stdio(...)` / `run_for_stdio(...)`) — non-dom0 GuiVM controls unbounded stdout/stderr and duration.
    - **Safe contrast**: `qubes-core-admin/qubes/ext/audio.py:107-113` (`set_stubdom_audiovm_domid`) explicitly passes `stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL` to `run_service_for_stdio` (still lacks a timeout).
    - **Safe contrast**: `qubes-core-admin/qubes/ext/block.py:697-715` (`on_device_pre_detached_block`) detaches via libvirt directly without invoking any guest RPC.

- **Confidence**: **high** — The unbounded `PIPE` buffering (`qubesvm.py:1926-1934`), missing timeout, and `CalledProcessError` re-raise aborting `detachDevice` are directly verified in source; impact under defaults is constrained by the PV-vs-HVM `xl pci-list` precondition noted above.

---

## LEAD Q43-D-0060-02 | qubes-core-admin/qubes/ext/pci.py:390 | Missing `vm.qid == 0` / `backend_domain.qid == 0` checks let non-dom0 backend names resolve, bind, and attach dom0 physical PCI devices

- **Trust boundary & call chain**:
  - Boundary: `delegated Admin API / GUI domain (e.g., sys-gui* or management VM) -> dom0` (policy/authorization bypass on PCI backend domain and device state invariants).
  - Call chain (live attach in `r43`, persistent assignment + start in both `r43` and `r44`):
    1. `QubesAdminAPI.vm_device_attach` (`qubes-core-admin/qubes/api/admin.py:1659-1671`) or `QubesAdminAPI.vm_device_assign` (`qubes-core-admin/qubes/api/admin.py:1572-1580`)
    2. `QubesAdminAPI.load_device_info` (`qubes-core-admin/qubes/api/admin.py:1600-1616`) -> `DeviceCollection.__getitem__` (`qubes-core-admin/qubes/devices.py:438`) -> `PCIDeviceExtension.on_device_get_pci` (`qubes-core-admin/qubes/ext/pci.py:390-394`) -> `_cache_get(vm, port_id)` (`pci.py:577-584`)
    3. On live attach (`r43`): `DeviceCollection.attach` (`qubes/devices.py:181-230`) -> `DeviceAssignment.devices` (`qubes/device_protocol.py:1395-1402`) -> `on_device_get_pci` -> `PCIDeviceExtension.on_device_pre_attached_pci` (`qubes/ext/pci.py:435-475`) -> `bind_pci_to_pciback` + `vm.libvirt_domain.attachDevice(...)`.
    4. On persistent assign + boot (`r43` and `r44`): `DeviceCollection.assign` (`qubes/devices.py:232-266`) saves `<device backend-domain="<non_dom0_vm>" port-id="<dom0_pci_port>">` in `qubes.xml`; on VM start, `PCIDeviceExtension.on_domain_pre_start` (`qubes/ext/pci.py:530-539`) resolves `assignment.devices` via `on_device_get_pci` and calls `bind_pci_to_pciback(vm.app, device)`, then `templates/libvirt/xen.xml:176-181` renders `libvirt/devices/pci.xml` with `device.{segment,bus,device,function}` (ignoring `device.backend_domain`).

- **Attacker control, vulnerable code, and failure mode**:
  - An attacker controlling a qube permitted `admin.vm.device.pci.Attach` or `admin.vm.device.pci.Assign` controls the qrexec argument `<backend_vm>+<port_id>[+<device_id>]` and payload.
  - While `on_device_list_pci` (`pci.py:366`) explicitly enforces `# only dom0 expose PCI devices; if vm.qid != 0: return`, three sibling handlers omit this check:
    - `qubes-core-admin/qubes/ext/pci.py:390-394`:
      ```python
      @qubes.ext.handler("device-get:pci")
      def on_device_get_pci(self, vm, event, port_id):
          # pylint: disable=unused-argument
          if not vm.app.vmm.offline_mode:
              yield _cache_get(vm, port_id)
      ```
    - `qubes-core-admin/qubes/ext/pci.py:435-465` (`on_device_pre_attached_pci`): validates `path_to_sbdf(device.port_id)` and `/sys/bus/pci/devices/{sbdf}` in dom0, checks `vm` is not `AdminVM` or `pvh`, and directly binds and attaches `device` via dom0 libvirt without verifying `device.backend_domain.qid == 0`.
    - `qubes-core-admin/qubes/ext/pci.py:530-539` (`on_domain_pre_start`): iterates `assignment.devices` and calls `self.bind_pci_to_pciback(vm.app, device)` without verifying `device.backend_domain.qid == 0`.
  - What goes wrong:
    1. **Bypass of `+dom0+*` qrexec policy restrictions**: If an administrator or policy denies `dom0` as PCI backend (e.g., `admin.vm.device.pci.Assign +dom0+* sys-gui @anyvm deny` as a mitigation against `QubesOS/qubes-issues#11423`, or policy rules scoping a management VM away from `dom0` arguments), supplying any non-dom0 VM name (`+work+00_14.0` or `+sys-gui+00_14.0`) bypasses the `+dom0+*` policy check, resolves dom0's real `/sys/bus/pci/devices/...` and dom0's libvirt node device, binds dom0's physical PCI hardware to `pciback`, and passes it through to the target VM.
    2. **Bypass of `DeviceAlreadyAttached` and `required`-device detach invariants**: `on_device_list_attached` (`pci.py:422`) always constructs attached `PCIDevice` objects with `backend_domain=vm.app.domains[0]`. A forged `PCIDevice` with `backend_domain=work` has `Port(work, port_id, "pci") != Port(dom0, port_id, "pci")`, bypassing the duplicate-attach check (`qubes/devices.py:213`) and preventing `DeviceCollection.detach` (`qubes/devices.py:338`) from matching a `required` assignment against the live attached device.

- **Preconditions under Qubes OS defaults & unverified assumptions**:
  - Under Qubes OS 4.3 defaults (no `sys-gui`, empty `/etc/qubes/policy.d/include/admin-local-rwx`), ordinary AppVMs cannot invoke `admin.vm.device.pci.{Attach,Assign}`.
  - Exploiting this requires an opt-in delegated Admin API / GUI domain setup where a non-dom0 qube is granted `admin.vm.device.pci.Attach` or `admin.vm.device.pci.Assign` (for example `sys-gui*` or a management VM whose policy attempts to block `+dom0+*` PCI backend access).
  - Unverified assumption: in `r44`, `PCIDevice.SUPPORTED_ASSIGNMENT_MODES = frozenset({AssignmentMode.REQUIRED})` disables manual `Attach`, so in `r44` only the `Assign` + `on_domain_pre_start` + `xen.xml` path applies (verified by reading `r44` `devices.py:201` and `pci.py:161`).

- **Decisive verification observation**:
  - In a setup with a policy denying `admin.vm.device.pci.Assign +dom0+* <caller> @anyvm deny` while allowing `admin.vm.device.pci.Assign * <caller> <target> allow target=dom0`, invoke `admin.vm.device.pci.Assign +<non_dom0_vm>+<dom0_pci_port>` against `<target>` (with `mode=required`). Verify that dom0 accepts the assignment into `qubes.xml` with `backend-domain="<non_dom0_vm>"`, and that starting `<target>` calls `bind_pci_to_pciback` on dom0's physical PCI device and generates a `<hostdev type="pci">` entry for it in libvirt XML (and in `r43`, `admin.vm.device.pci.Attach +<non_dom0_vm>+<dom0_pci_port>` binds and attaches it immediately).

- **Duplicate check**:
  - Checked `/srv/lanes/qubeswave/history.tsv` and `/srv/lanes/qubeswave/ref/tracker/`.
  - **New.** Prior items `ADV:92-LOW-OPTIN-limited-gui-domain-can-assign-dom0-pci-devices` (`QubesOS/qubes-issues#11423`) and closed `QubesOS/qubes-issues#11323` addressed `sys-gui` Salt policy granting `admin-local-rwx` (allowing `+dom0+<pci>` directly). Neither identified that `qubes/ext/pci.py` itself (`on_device_get_pci`, `on_device_pre_attached_pci`, `on_domain_pre_start`) accepts arbitrary non-dom0 `backend_domain` names to bind and attach dom0 physical PCI hardware, defeating `+dom0+*` backend-filtering policies and breaking `Port` equality invariants.

- **`r44` parity**:
  - **Yes — same missing `qid == 0` checks in `r44`** (`qubes-core-admin/qubes/ext/pci.py:394-398,445-485,540-549`); `r44` disables manual `Attach` via `SUPPORTED_ASSIGNMENT_MODES`, leaving the `Assign` + `on_domain_pre_start` + `xen.xml` path intact.

- **Cross-repo variant check**:
  - Ran `qubesidx.py similar r43:qubes-core-admin/qubes/ext/pci.py:PCIDeviceExtension.on_device_get_pci` and `qubesidx.py query --tree r43 "device-get handler missing vm.qid check backend_domain"`.
  - Checked hits:
    - `qubes-gui-daemon/qubesguidaemon/mic.py:86-92` (`MicDeviceExtension.on_device_get_mic`): **safe** — explicitly checks `if not isinstance(vm, qubes.vm.adminvm.AdminVM): return` and `on_device_pre_attach_mic` (`mic.py:119`) asserts `device == self.get_device(vm.app)`.
    - `qubes-core-admin/qubes/ext/block.py:435-443` (`on_device_get_block`): **safe** — block devices are legitimately exposed by non-dom0 VMs and scoped to `vm.untrusted_qdb`.
    - `qubes-app-linux-usb-proxy/qubesusbproxy/core3ext.py:666-675` (`on_device_get_usb`): **safe** — USB devices are legitimately exposed by non-dom0 VMs (`sys-usb`) and scoped to `vm.untrusted_qdb`.

- **Confidence**: **medium** (high confidence in the exact defect and call chain across both `r43` and `r44`; medium overall severity/confidence under Qubes OS defaults because reaching `admin.vm.device.pci.{Attach,Assign}` requires an opt-in delegated Admin API / GUI domain policy).

---

## LEAD Q43-D-0060-03 | qubes-core-admin/qubes/ext/pci.py:577 | Unbounded `_cache_get` (`lru_cache(maxsize=None)`) caches arbitrary nonexistent PCI paths and pins deleted VMs in dom0 `qubesd` memory

- **Trust boundary & call chain**:
  - Boundary: `delegated Admin API / GUI domain -> dom0` (persistent dom0 `qubesd` memory exhaustion DoS).
  - Call chain:
    1. `QubesAdminAPI.vm_device_detach` (`qubes-core-admin/qubes/api/admin.py:1680-1682`), `vm_device_attach` (`admin.py:1659`), or `vm_device_assign` (`admin.py:1572`)
    2. `QubesAdminAPI.load_device_info` (`qubes-core-admin/qubes/api/admin.py:1600-1610`) — executes **before** `self.fire_event_for_permission(...)` whenever `self.arg` includes any non-`*` `device_id` suffix (e.g., `<vm>+<port_id>+x`)
    3. `DeviceCollection.__getitem__` (`qubes-core-admin/qubes/devices.py:438`) -> `PCIDeviceExtension.on_device_get_pci` (`qubes-core-admin/qubes/ext/pci.py:390-394`) -> `_cache_get(vm, port_id)` (`qubes-core-admin/qubes/ext/pci.py:577-584`).

- **Attacker control, vulnerable code, and failure mode**:
  - Any caller permitted to invoke `admin.vm.device.pci.Detach` (or `Attach` / `Assign`) controls `self.arg` (up to qrexec's argument length limit), choosing arbitrary `port_id` strings that match `is_pci_path` (`qubes/utils.py:527`) — an unbounded family of strings such as `00_1f.7-00_00.0-00_00.0-...` with varying hex octets/lengths — and any existing VM object as `backend_domain` (due to `LEAD Q43-D-0060-02`).
  - Vulnerable code (`qubes-core-admin/qubes/ext/pci.py:576-584`):
    ```python
    # FIXME: needs to be smarter when pci-hotplug arrives
    @functools.lru_cache(maxsize=None)
    def _cache_get(vm, port_id):
        """Caching wrapper around `PCIDevice(vm, port_id)`."""
        try:
            dev = PCIDevice(Port(vm, port_id, "pci"))
        except DeviceNotFound:
            dev = UnknownDevice(Port(vm, port_id, "pci"))
        return dev
    ```
  - What goes wrong:
    1. For every nonexistent `port_id` matching `is_pci_path`, `path_to_sbdf(port_id)` returns `None`, `PCIDevice.__init__` (`pci.py:175-176`) raises `DeviceNotFound`, `_cache_get` catches `DeviceNotFound`, constructs an `UnknownDevice(Port(vm, port_id, "pci"))`, and inserts `(vm, port_id) -> UnknownDevice` **permanently** into `_cache_get`'s unbounded `lru_cache(maxsize=None)` dict (cleared only on `qubes-close` at `pci.py:573`). Repeated calls grow dom0 `qubesd` RSS without bound until OOM.
    2. Because `vm` is stored directly as a strong reference in the cache key (and `on_device_get_pci` allows any non-dom0 `vm`), querying transient/disposable VMs pins deleted `QubesVM` instances in memory for the lifetime of `qubesd`.
    3. Negative-caching `UnknownDevice` permanently also breaks hotplugged PCI devices: once the device later appears in sysfs, `on_device_pre_attached_pci` (`pci.py:438-457`) passes `os.path.exists(...)` and then retrieves the stale cached `UnknownDevice`, raising `AttributeError` in `bind_pci_to_pciback` (`device.libvirt_name`).

- **Preconditions under Qubes OS defaults & unverified assumptions**:
  - Under Qubes OS 4.3 defaults, `admin.vm.device.pci.{Detach,Attach,Assign}` are restricted via empty `include/admin-local-rwx`, so ordinary AppVMs cannot reach `_cache_get`.
  - Reachable by any non-dom0 qube granted `admin.vm.device.pci.{Detach,Attach,Assign}` (opt-in `sys-gui*` or delegated management qube). Notably, `Detach` alone suffices and inserts into `_cache_get` even for non-attached devices and before `fire_event_for_permission`.
  - Unverified assumption: exact bytes retained per `UnknownDevice` + multi-KB `port_id` key and qrexec call rate limit in dom0 were not benchmarked live.

- **Decisive verification observation**:
  - From a caller permitted `admin.vm.device.pci.Detach` on any target qube, invoke `admin.vm.device.pci.Detach +dom0+<unique_valid_pci_path>+x` N times with distinct nonexistent paths matching dom0's root PCI bus (e.g., `00_1f.7-<hh>_<dd>.<f>`). Inspect `_cache_get.cache_info().currsize` and dom0 `qubesd` RSS: `currsize` increases by exactly N with zero evictions, and `qubesd` memory grows monotonically without bound until `qubesd` restarts.

- **Duplicate check**:
  - Checked `/srv/lanes/qubeswave/history.tsv` and `/srv/lanes/qubeswave/ref/tracker/`.
  - **New.** No prior QSB, advisory, or issue reported unbounded `lru_cache(maxsize=None)` memory exhaustion or negative `UnknownDevice` caching in `qubes/ext/pci.py:_cache_get`.

- **`r44` parity**:
  - **Yes — identical vulnerable code in `r44`** (`qubes-core-admin/qubes/ext/pci.py:586-594`).

- **Cross-repo variant check**:
  - Ran `qubesidx.py similar r43:qubes-core-admin/qubes/ext/pci.py:_cache_get`, `qubesidx.py query --tree r43 "unbounded lru_cache maxsize None memory exhaustion"`, and `rg '(lru_cache|functools\.cache)'` across `r43/qubes-core-admin/qubes`.
  - Checked hits: `_cache_get` (`qubes/ext/pci.py:577`) is the **only** `@functools.lru_cache` / `@functools.cache` in `qubes-core-admin/qubes/`. Sibling device extensions (`qubes/ext/block.py:390-407` `device_get`, `qubes-app-linux-usb-proxy/qubesusbproxy/core3ext.py:666-675` `on_device_get_usb`) do not use unbounded negative caches keyed by caller-supplied `port_id`. `qubes/storage/lvm.py` (`refresh_cache`/`reset_cache`) and `qubes/api/internal.py` (`SystemInfoCache`) cache only bounded dom0-internal LVM/system state.

- **Confidence**: **medium** (high confidence in the unbounded negative cache and VM pinning mechanism in both `r43` and `r44`; medium overall priority under defaults because reaching `admin.vm.device.pci.{Detach,Attach,Assign}` requires opt-in delegated Admin API permissions).
