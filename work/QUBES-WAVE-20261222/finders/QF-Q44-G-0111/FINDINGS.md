# Security Findings — Chunk Q44-G-0111

Chunk: `Q44-G-0111` (`r44`, class `G`) — `qubes-core-admin/qubes/ext/pci.py:1-594` and `qubes-core-admin/qubes/ext/r3compatibility.py:1-96`.

---

## LEAD Q44-G-0111-01 | qubes-core-admin/qubes/ext/pci.py:516 | Compromised PCI-holding guest can OOM-kill dom0 qubesd, hang detach, or veto PCI detach via `qubes.DetachPciDevice`

### Trust boundary and call chain
- **Trust boundary:** `guest -> dom0` (compromised HVM qube holding a PCI device — such as `sys-net` or `sys-usb` under Qubes OS defaults — attacking `qubesd` running as `root` in `dom0`).
- **Call chain:**
  1. `admin.vm.device.pci.Detach` -> `QubesAdminAPI.vm_device_detach` (`qubes-core-admin/qubes/api/admin.py:2176`)
  2. `DeviceCollection.detach` (`qubes-core-admin/qubes/devices.py:352-387`) -> `self._vm.fire_event_async("device-pre-detach:pci", pre_event=True, port=port)` (`qubes-core-admin/qubes/devices.py:383`)
  3. `PCIDeviceExtension.on_device_pre_detached_pci` (`qubes-core-admin/qubes/ext/pci.py:487-538`)
  4. `await vm.run_service_for_stdio("qubes.DetachPciDevice", user="root", input="00:{}".format(vmdev).encode())` (`qubes-core-admin/qubes/ext/pci.py:516-520`)
  5. `QubesVM.run_service_for_stdio` (`qubes-core-admin/qubes/vm/qubesvm.py:2327-2356`) -> `QubesVM.run_service` (`qubes-core-admin/qubes/vm/qubesvm.py:2250-2325`) -> `qrexec-client -d <vm> root:QUBESRPC qubes.DetachPciDevice dom0` and `await p.communicate(input=input)` (`qubes-core-admin/qubes/vm/qubesvm.py:2350`).

### Attacker-controlled input, vulnerable code, and impact
Root inside any compromised qube that holds a PCI device (default installs assign PCI devices to `sys-net` and `sys-usb`) controls `/etc/qubes-rpc/qubes.DetachPciDevice`, including its stdout/stderr streams, execution duration, and exit status.

Vulnerable code (`qubes-core-admin/qubes/ext/pci.py:515-538`):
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

And `QubesVM.run_service_for_stdio` (`qubes-core-admin/qubes/vm/qubesvm.py:2342-2356`):
```python
        kwargs.setdefault("stdin", subprocess.PIPE)
        kwargs.setdefault("stdout", subprocess.PIPE)
        kwargs.setdefault("stderr", subprocess.PIPE)
        if kwargs["stdin"] == subprocess.PIPE and input is None:
            # workaround for https://bugs.python.org/issue39744
            input = b""
        p = await self.run_service(*args, **kwargs)

        # this one is actually a tuple, but there is no need to unpack it
        stdouterr = await p.communicate(input=input)

        if p.returncode:
            raise subprocess.CalledProcessError(
                p.returncode, args[0], *stdouterr
            )

        return stdouterr
```

What goes wrong:
1. **Unbounded dom0 `qubesd` memory exhaustion (OOM DoS):** `run_service_for_stdio` attaches `stdout=subprocess.PIPE` and `stderr=subprocess.PIPE` and buffers all guest output in memory via `await p.communicate(...)` with no size cap, even though `on_device_pre_detached_pci` discards the returned `(stdout, stderr)` tuple completely. `qrexec-client` (`qubes-core-qrexec/daemon/qrexec-client.c`) forwards stdout/stderr with no byte limit. A compromised `sys-net` or `sys-usb` writing continuous bytes to stdout or stderr grows `qubesd` RSS in dom0 until the Linux OOM killer kills `qubesd` (or other dom0 services), causing a persistent cross-boundary DoS in dom0.
2. **Indefinite hang and `qrexec-client` leak:** Unlike `qubes.SuspendPre` (`qubes/vm/qubesvm.py:2154-2170`) and `qubes.SuspendPost` (`qubes/vm/qubesvm.py:2212-2230`), `on_device_pre_detached_pci` does not wrap `run_service_for_stdio` in `asyncio.wait_for(..., timeout=...)` (`qrexec-client`'s `connection_timeout` at `qrexec-client.c:406` only bounds initial vchan connection setup, not command runtime). A compromised guest sleeping forever in `qubes.DetachPciDevice` hangs the `admin.vm.device.pci.Detach` coroutine and leaks the `qrexec-client` process indefinitely while keeping the PCI device attached.
3. **Guest veto of PCI hot-detach:** If `qubes.DetachPciDevice` returns a non-zero exit code, `run_service_for_stdio` raises `subprocess.CalledProcessError`, which is caught and re-raised at lines 531-538 before `vm.libvirt_domain.detachDevice(...)` runs, letting the untrusted guest block hot-detachment (contrast `SuspendPre`, which logs a warning and continues).

*(Non-security note on lines 521-529: `pci.xml.render(...)` omits `options={}`, which raises `jinja2.exceptions.UndefinedError` under `StrictUndefined` (`qubes/app.py:1393`) after `qubes.DetachPciDevice` finishes. Because `run_service_for_stdio` runs first at line 516, the guest-triggered OOM, hang, and non-zero exit veto all execute before line 521 is reached.)*

### Preconditions and unverified assumptions
- Default Qubes OS installation with a PCI device attached to a running qube (`sys-net` and `sys-usb` both have PCI devices by default), and an attacker with root inside that qube.
- Dom0 triggers hot-detach of the PCI device while the qube is running (`admin.vm.device.pci.Detach`). In `r44`, `DeviceCollection.detach` (`qubes/devices.py:368-379`) requires unassigning a `required` device first (explicitly instructing *"You need to unassign device first"*, which succeeds while running via `devices.py:389-407`), after which `detach` invokes `on_device_pre_detached_pci`. In `r43`, manual attach and hot-detach work without unassigning.
- Unverified assumption: exact dom0 OOM-killer target priority under memory pressure (whether `qubesd` itself or another dom0 daemon is killed first depends on `oom_score_adj` and dom0 memory headroom).

### Decisive observation for verification
- With a running HVM holding a PCI device whose `/etc/qubes-rpc/qubes.DetachPciDevice` emits a bounded test volume (e.g., 256 MiB) or sleeps for >60 s, observe `qubesd` RSS growing linearly by the full guest stdout size during `qvm-pci detach` (or the detach call blocking indefinitely with a live `qrexec-client` child process) before `detachDevice` is ever invoked; and when the guest script exits `1`, observe `CalledProcessError` aborting detach before `libvirt_domain.detachDevice` runs. After a fix (`stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL`, `asyncio.wait_for` timeout, and proceeding to `detachDevice` with `options={}` on guest failure/timeout), `qubesd` RSS must stay flat, detach must complete within the timeout, and `libvirt_domain.detachDevice` must run even when the guest script stalls or fails.

### Duplicate check
- **New.** Checked `/srv/lanes/qubeswave/history.tsv` and `/srv/lanes/qubeswave/ref/tracker/`:
  - `ADV:42` (`42-MEDIUM-pci-permissive-truthiness-...`) covered the `permissive`/`no-strict-reset` truthiness bug in `pci.xml` and mentioned missing `options={}` on live PCI detach, but did **not** report the guest-triggered `qubes.DetachPciDevice` unbounded stdout/stderr OOM, indefinite hang, or detach veto.
  - Tracker style dataset references upstream commit `7bf0bbf9` (2026-10-09, *"pci: await in-guest DetachPciDevice when detaching device"*), which introduced the `await vm.run_service_for_stdio("qubes.DetachPciDevice", ...)` call without timeout or output redirection.

### Status in comparison tree (`r43`)
- **Same vulnerable code in `r43`** at `qubes-core-admin/qubes/ext/pci.py:506-528` (identical `await vm.run_service_for_stdio("qubes.DetachPciDevice", ...)` without `DEVNULL` or `asyncio.wait_for`, plus missing `options={}` in `pci.xml.render`). In `r43`, `PCIDevice` does not restrict `SUPPORTED_ASSIGNMENT_MODES`, so manual attach/detach reaches this handler directly without a prior `unassign`.

### Cross-repo variant check
- Ran `qubesidx.py similar r44:qubes-core-admin/qubes/ext/pci.py:PCIDeviceExtension.on_device_pre_detached_pci` and `qubesidx.py query --tree r44 "run_service_for_stdio without timeout or output size cap in dom0 qubesd"`.
- Checked hits and callers of `QubesVM.run_service_for_stdio`:
  - `qubes-app-linux-usb-proxy/qubesusbproxy/core3ext.py:733-762` (`USBDeviceExtension.on_device_detach_usb`): **Sibling variant** — calls `await backend.run_service_for_stdio("qubes.USBDetach", ...)` with no timeout and unbounded `stdout`/`stderr` buffering against `sys-usb` (`USBVM -> dom0`).
  - `qubes-gui-daemon/qubesguidaemon/mic.py:143-146,183-185` (`on_device_pre_attach_mic`, `on_device_pre_detach_mic`): **Sibling variant** (for opt-in non-dom0 AudioVM) — calls `await audiovm.run_service_for_stdio("qubes.AudioInputEnable/Disable+...")` discarding output without `DEVNULL` or timeout.
  - `qubes-core-admin/qubes/storage/__init__.py:714-716` (`Storage.resize`): **Sibling variant** — calls `await self.vm.run_service_for_stdio("qubes.ResizeDisk", ...)` without timeout or output cap.
  - `qubes-core-admin/qubes/api/admin.py:2448-2450` (`admin.backup.Execute` passphrase VM): **Sibling variant** — calls `passphrase_vm.run_service_for_stdio("qubes.BackupPassphrase+...")` without timeout or output cap.
  - `qubes-core-admin/qubes/ext/audio.py:109-115` (`set_stubdom_audiovm_domid`): **Partial variant** — correctly passes `stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL` (confirming the fix pattern exists in `qubes-core-admin`), but still lacks `asyncio.wait_for` timeout (`stubdom -> dom0`).
  - `qubes-core-admin/qubes/vm/qubesvm.py:2154-2170,2212-2230` (`suspend`, `resume`): uses `asyncio.wait_for(..., qubes.config.suspend_timeout)` and proceeds on `CalledProcessError`/`TimeoutError`, though still buffers unbounded stdout/stderr inside `run_service_for_stdio`.
  - `qubes-core-admin/qubes/ext/block.py:679-697` (`on_device_pre_detached_block`): clean (does not call `run_service_for_stdio`; detaches directly via libvirt).

### Confidence
- **High.** The unbounded pipe buffering in `QubesVM.run_service_for_stdio` (`p.communicate`), lack of `asyncio.wait_for`, re-raise of `CalledProcessError` before `detachDevice`, and direct reachability from default PCI-holding qubes (`sys-net`, `sys-usb`) are directly verified in source.

---

## LEAD Q44-G-0111-02 | qubes-core-admin/qubes/ext/pci.py:394 | Missing `vm.qid != 0` check in `on_device_get_pci` and non-canonical BDF aliasing in `PCIDevice.__init__` bypass PCI assignment policies

### Trust boundary and call chain
- **Trust boundary:** `GuiVM / delegated mgmtvm -> dom0` (a policy-restricted management VM or limited GUI domain with `admin.vm.device.pci.Assign` — or `Attach` on `r43` — bypassing qrexec argument rules or admin-permission extensions that restrict backend domain `+dom0+*` or deny specific canonical PCI port paths).
- **Call chain:**
  1. `admin.vm.device.pci.Assign` (or `Attach` on `r43`) with qrexec argument `+<non_dom0_vm>+<port_id>:*` or `+dom0+<non_canonical_bdf>:*` -> `QubesAdminAPI.vm_device_assign` (`qubes-core-admin/qubes/api/admin.py:2050-2068`) or `vm_device_attach` (`admin.py:2146-2169`)
  2. `QubesAdminAPI.load_device_info` (`admin.py:2070-2102`) -> `self.app.domains[_dev.backend_domain].devices["pci"][_dev.port_id]` (`admin.py:2088`) -> `DeviceCollection.__getitem__` (`qubes/devices.py:456-474`)
  3. `PCIDeviceExtension.on_device_get_pci` (`qubes-core-admin/qubes/ext/pci.py:394-398`) -> `_cache_get(vm, port_id)` (`pci.py:587-594`) -> `PCIDevice.__init__` (`pci.py:163-205`)
  4. At VM start: `QubesVM.start` (`qubes/vm/qubesvm.py:1577`) -> `PCIDeviceExtension.on_domain_pre_start` (`pci.py:540-549`) -> `assignment.devices` (`qubes/device_protocol.py:1396-1412`) -> `self.backend_domain.devices["pci"][self.port_id]` -> `PCIDeviceExtension.bind_pci_to_pciback(vm.app, device)` (`pci.py:551-578`) -> `templates/libvirt/xen.xml:178-183` -> `templates/libvirt/devices/pci.xml:1-20` (passes dom0's physical PCI hardware to the VM).
  5. On `r43` live attach: `DeviceCollection.attach` (`qubes/devices.py:239`) -> `PCIDeviceExtension.on_device_pre_attached_pci` (`pci.py:445-485`) -> `bind_pci_to_pciback` + `vm.libvirt_domain.attachDevice(...)`.

### Attacker-controlled input, vulnerable code, and impact
A caller permitted to invoke `admin.vm.device.pci.Assign` (or `Attach` on `r43`) controls the qrexec argument `<backend_domain>+<port_id>:<device_id>` and payload (`mode`, `options`).

Vulnerable code:
- `qubes-core-admin/qubes/ext/pci.py:371-398` (`on_device_list_pci` enforces `vm.qid != 0`, `on_device_get_pci` does not):
```python
    @qubes.ext.handler("device-list:pci")
    def on_device_list_pci(self, vm, event):
        # pylint: disable=unused-argument
        # only dom0 exposes PCI devices
        if vm.qid != 0:
            return
...
    @qubes.ext.handler("device-get:pci")
    def on_device_get_pci(self, vm, event, port_id):
        # pylint: disable=unused-argument
        if not vm.app.vmm.offline_mode:
            yield _cache_get(vm, port_id)
```
- `qubes-core-admin/qubes/ext/pci.py:181-198` (`PCIDevice.__init__` accepts non-dom0 `port.backend_domain` and falls back to raw `port.port_id` when `is_pci_path` is `False`):
```python
        if is_pci_path(port.port_id):
            sbdf = path_to_sbdf(port.port_id)
        else:
            sbdf = port.port_id
        if sbdf is None:
            raise DeviceNotFound(port.port_id)
        dev_match = self.regex.match(sbdf)
        if not dev_match:
            raise ValueError(
                "Invalid device identifier: {!r} (sbdf: {!r})".format(
                    port.port_id, sbdf
                )
            )

        self.data["sbdf"] = sbdf

        for group in self.regex.groupindex:
            setattr(self, group, dev_match.group(group))
        if getattr(self, "segment") is None:
            self.segment = "0000"
```
- `qubes-core-admin/qubes/ext/pci.py:540-549` (`on_domain_pre_start` binds dom0's physical PCI device without checking `device.backend_domain.qid == 0`):
```python
    @qubes.ext.handler("domain-pre-start")
    def on_domain_pre_start(self, vm, _event, **_kwargs):
        # Bind pci devices to pciback driver
        for assignment in vm.devices["pci"].get_assigned_devices():
            for device in assignment.devices:
                if isinstance(device, UnknownDevice):
                    raise qubes.exc.QubesException(
                        "PCI device {!s} is not available".format(device.port)
                    )
                self.bind_pci_to_pciback(vm.app, device)
```
- `qubes-core-admin/qubes/ext/pci.py:445-477` (`on_device_pre_attached_pci` similarly omits `device.backend_domain.qid == 0`).

What goes wrong:
1. **Backend-domain policy bypass:** Any qrexec policy denying dom0 PCI devices via `+dom0+*` (for instance, `admin.vm.device.pci.Assign +dom0+* sys-gui @anyvm deny` as a mitigation for limited GUI domains) or any `admin-permission` extension inspecting `device.backend_domain` is bypassed by naming any non-dom0 qube as `<backend_domain>` (e.g., `+sys-gui+00_1f.0:*` or `+work+00_1f.0:*`). `on_device_get_pci` still resolves the port against dom0's `/sys/bus/pci/devices/` and dom0's `libvirt_conn`, `on_domain_pre_start` binds dom0's physical PCI hardware to `pciback`, and `templates/libvirt/xen.xml:178-183` renders `pci.xml` (which ignores `backend_domain`) and passes dom0's physical PCI device (e.g., NVMe/storage, USB, or GPU -> full dom0 compromise) to the VM.
2. **Canonical PCI path policy bypass:** Even when a qrexec policy denies specific sensitive PCI ports by their canonical Qubes PCI path (`sbdf_to_path`, e.g., `00_1f.0` or bridged `00_1c.0-00_00.0`), `PCIDevice.__init__` accepts non-canonical aliases for the exact same physical PCI device:
   - adding the explicit `0000_` segment prefix (`0000_00_1f.0` or `0000_00_1c.0-00_00.0`);
   - for any PCI device behind a bridge (non-root bus, such as NVMe or Wi-Fi at `0000:02:00.0`), passing the raw BDF `02_00.0` or `0000_02_00.0` makes `is_pci_path()` return `False` (`qubes/utils.py:534` matches root buses only), hitting `else: sbdf = port.port_id` (`pci.py:184`), matching `PCIDevice.regex`, producing the identical `libvirt_name` (`pci_0000_02_00_0`), binding the denied device in `on_domain_pre_start`, and passing it through via `xen.xml`.
3. **Broken assignment/attachment tracking:** Because `on_device_list_attached` (`pci.py:428-435`) always attributes live attached PCI devices to `dom0` with canonical `sbdf_to_path(libvirt_name)`, a device assigned via a spoofed non-dom0 backend or non-canonical alias fails to match `DeviceAssignment.matches(attached.device)` in `DeviceCollection.get_attached_devices` (`devices.py:424`) and `DeviceCollection.detach` (`devices.py:368`), bypassing the `required`-device detach guard.

### Preconditions and unverified assumptions
- Under a default Qubes OS installation without a GUI domain or delegated management VM, `include/admin-local-rwx` is empty, so ordinary AppVMs cannot invoke `admin.vm.device.pci.Assign` or `Attach`.
- Exploitation requires an opt-in GUI domain (`sys-gui`) or delegated management VM whose qrexec policy permits `admin.vm.device.pci.Assign` (or `Attach` on `r43`) while attempting to restrict PCI access using argument filters (`+dom0+*` deny rules or canonical port-path deny/allow rules).
- Unverified assumption: whether a downstream `qrexec` policy rule using `+dom0+*` or port-path deny rules is deployed in practice as a workaround for `ADV:92` (`QubesOS/qubes-issues#11423`).

### Decisive observation for verification
- Configure a qrexec policy denying `admin.vm.device.pci.Assign +dom0+*` (or denying a bridged PCI device's canonical path `+dom0+00_1c.0-00_00.0*`) while allowing other arguments for a management/GUI qube on a target HVM. Observe that calling `admin.vm.device.pci.Assign +<non_dom0_vm>+00_1c.0-00_00.0:*` (or `+dom0+02_00.0:*`) succeeds, saves the assignment, and starting the target HVM binds dom0's physical PCI device `0000:02:00.0` to `pciback` and passes it into the HVM's libvirt XML. After fixing `on_device_get_pci`, `PCIDevice.__init__`, `on_device_pre_attached_pci`, and `on_domain_pre_start` to require `backend_domain.qid == 0` and canonical PCI paths (`port_id == sbdf_to_path(libvirt_name)`), both bypass calls must be rejected.

### Duplicate check
- **New.** Checked `/srv/lanes/qubeswave/history.tsv` and `/srv/lanes/qubeswave/ref/tracker/`:
  - `ADV:92` (`92-LOW-OPTIN-limited-gui-domain-can-assign-dom0-pci-devices`, `QubesOS/qubes-issues#11423`) documents that Salt grants `admin-local-rwx` to limited GUI domains so they can call `admin.vm.device.pci.Assign` with `dom0` as backend. It does **not** report the bug in `qubes/ext/pci.py` where `on_device_get_pci` / `PCIDevice.__init__` / `on_domain_pre_start` accept non-dom0 backends and non-canonical BDF aliases, defeating argument-level `+dom0+*` or port-path deny rules.

### Status in comparison tree (`r43`)
- **Same vulnerable code in `r43`** at `qubes-core-admin/qubes/ext/pci.py:155-197` (`PCIDevice.__init__`), `390-395` (`on_device_get_pci`), `439-478` (`on_device_pre_attached_pci`, directly reachable in `r43` via `Attach`), and `530-539` (`on_domain_pre_start`).

### Cross-repo variant check
- Ran `qubesidx.py similar r44:qubes-core-admin/qubes/ext/pci.py:PCIDeviceExtension.on_device_get_pci` and `qubesidx.py query --tree r44 "device-get handler missing dom0 backend domain check or device port alias bypass"`.
- Checked hits:
  - `qubes-gui-daemon/qubesguidaemon/mic.py:84-100` (`MicDeviceExtension.on_device_get_mic`): **Clean** — explicitly checks `if not isinstance(vm, qubes.vm.adminvm.AdminVM): return` and `if port_id != "mic": return` (confirming `pci.py` omitted the analogous dom0 check).
  - `qubes-core-admin/qubes/ext/block.py:389-444` (`BlockDeviceExtension.device_get`, `on_device_get_block`): **Clean** — any running VM may legitimately expose block devices via its own `vm.untrusted_qdb` `/qubes-block-devices/<port_id>/` subtree; cannot alias another VM's block devices.
  - `qubes-app-linux-usb-proxy/qubesusbproxy/core3ext.py:638-647` (`USBDeviceExtension.on_device_get_usb`): **Clean** — reads strictly from the named backend VM's own `vm.untrusted_qdb` `/qubes-usb-devices/` subtree.

### Confidence
- **Medium.** The missing `vm.qid != 0` guard in `on_device_get_pci` / `on_domain_pre_start` / `on_device_pre_attached_pci` and the BDF alias fallback in `PCIDevice.__init__` are directly proven in source and contradict `on_device_list_pci` and `on_device_get_mic`; confidence is rated `medium` rather than `high` because default Qubes OS leaves `admin-local-rwx` empty, requiring an opt-in GUI domain or management VM with argument-filtered PCI policy.

---

## LEAD Q44-G-0111-03 | qubes-core-admin/qubes/ext/pci.py:587 | Unbounded `@functools.lru_cache(maxsize=None)` in `_cache_get` permits `qubesd` memory exhaustion and dead-VM retention

### Trust boundary and call chain
- **Trust boundary:** `GuiVM / delegated mgmtvm -> dom0` (any qube allowed by qrexec policy to invoke `admin.vm.device.pci.{Assign,Attach,Detach}` causing unbounded memory growth in dom0 `qubesd`).
- **Call chain:**
  1. `admin.vm.device.pci.{Assign,Attach,Detach}` with qrexec argument `+<vm>+<unique_port_id>:x` -> `QubesAdminAPI.{vm_device_assign,vm_device_attach,vm_device_detach}` (`qubes-core-admin/qubes/api/admin.py:2052,2159,2191`)
  2. `QubesAdminAPI.load_device_info` (`admin.py:2070-2102`) — executes **before** `self.fire_event_for_permission(...)` and before `DeviceCollection.{assign,attach,detach}` validation; because `device_id != "*"` and `port_id != "*"`, reaches line <redacted-ipv6> `self.app.domains[_dev.backend_domain].devices["pci"][_dev.port_id]`
  3. `DeviceCollection.__getitem__` (`qubes/devices.py:456-474`) -> `PCIDeviceExtension.on_device_get_pci` (`qubes-core-admin/qubes/ext/pci.py:394-398`)
  4. `_cache_get(vm, port_id)` (`qubes-core-admin/qubes/ext/pci.py:587-594`).

### Attacker-controlled input, vulnerable code, and impact
The caller controls both `vm` (`backend_domain`, any existing VM name because `on_device_get_pci` omits `vm.qid != 0`) and `port_id` in the qrexec argument `<vm>+<port_id>:<devid>`.

Vulnerable code (`qubes-core-admin/qubes/ext/pci.py:586-594`):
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

What goes wrong:
1. **Unbounded permanent cache growth (`qubesd` OOM DoS):** `_cache_get` has `maxsize=None` and is only cleared on `qubes-close` (`pci.py:580-583`, i.e., `qubesd` shutdown). Two classes of arbitrary caller-generated `port_id` strings are cached permanently without raising:
   - Any string matching `is_pci_path(port_id)` (`qubes/utils.py:551`: a root bus followed by arbitrarily many `-BB_DD.F` segments up to the qrexec argument length limit) where `path_to_sbdf` returns `None`: `PCIDevice.__init__` raises `DeviceNotFound`, which `_cache_get` catches and caches as `UnknownDevice(Port(vm, port_id, "pci"))` forever.
   - Any non-root BDF matching `PCIDevice.regex` (`[0-9a-f]{4}_[0-9a-f]{2}_[0-9a-f]{2}\.[0-9a-f]`, over $4 \times 10^9$ unique keys): `is_pci_path` is `False`, so `PCIDevice.__init__` skips sysfs checks (`pci.py:184`) and `_cache_get` caches a full `PCIDevice` object forever.
   Because `load_device_info` executes **before** `fire_event_for_permission()`, `SUPPORTED_ASSIGNMENT_MODES`, and `DeviceNotAssigned` checks, even a caller whose `Assign`, `Attach`, or `Detach` calls are all rejected still permanently inserts a new entry into `_cache_get` on every request until `qubesd` exhausts dom0 RAM.
2. **Strong retention of removed `QubesVM` objects:** Because `_cache_get` keys on the `vm` object itself and `on_device_get_pci` allows any `QubesVM` (not just `dom0`), any ephemeral VM (such as `DispVM`s) referenced as `<backend_domain>` is permanently pinned in `_cache_get`'s cache dict until `qubesd` restarts, preventing garbage collection of deleted `QubesVM` objects.

### Preconditions and unverified assumptions
- Requires a caller allowed by qrexec policy to reach at least one of `admin.vm.device.pci.{Assign,Attach,Detach}` on at least one destination VM (not granted to ordinary AppVMs in default Qubes OS where `include/admin-local-rwx` is empty; granted to opt-in `sys-gui` or management VMs).
- Unverified assumption: exact bytes retained per `_cache_get` entry (depends on Python version and qrexec max argument length for multi-segment `is_pci_path` keys).

### Decisive observation for verification
- Issue repeated `admin.vm.device.pci.Detach` (or `Attach` on `r44`, which fails `QubesValueError`) calls with distinct `dom0+00_00.0-00_00.0-...:x` or `dom0+0001_00_00.0:x` arguments and inspect `qubes.ext.pci._cache_get.cache_info().currsize` and `qubesd` RSS. Observe `currsize` increasing monotonically by 1 per distinct call without bound (and `vm` objects remaining referenced after `qvm-remove`). After bounding/scoping the cache (e.g., rejecting non-dom0 `vm`, never caching `UnknownDevice` or non-existent devices, and setting a finite `maxsize` or indexing only live enumerated devices), `currsize` remains bounded by the actual host PCI device count.

### Duplicate check
- **New.** Checked `/srv/lanes/qubeswave/history.tsv` and `/srv/lanes/qubeswave/ref/tracker/`:
  - `ref/tracker/work/PERF-855-BEN` (`QubesOS/qubes-core-admin#855`) discussed reusing `_cache_get` in `on_device_list_pci` and clearing it on `qubes-close` for performance, but did **not** identify the unbounded `maxsize=None` memory-exhaustion vector via `load_device_info` caching `UnknownDevice` / non-root `PCIDevice` entries before permission checks.

### Status in comparison tree (`r43`)
- **Same vulnerable code in `r43`** at `qubes-core-admin/qubes/ext/pci.py:577-584` (`@functools.lru_cache(maxsize=None)` on `_cache_get`) and `qubes/api/admin.py` `load_device_info` calling `devices[devclass][port_id]` before `fire_event_for_permission`.

### Cross-repo variant check
- Ran `qubesidx.py similar r44:qubes-core-admin/qubes/ext/pci.py:_cache_get` and `qubesidx.py query --tree r44 "unbounded lru_cache maxsize None keyed by untrusted argument or vm object"`, plus repo-wide grep for `lru_cache` / `functools.cache` in `qubes-core-admin`.
- Checked hits:
  - `qubes-core-admin/qubes/events.py:171,179,190` (`_get_ordered_mro`, `_match_event_handlers`, `_get_handler_funcs`): **Clean** — keyed on static Python class MROs, handler tuples, and event names (not arbitrary caller-supplied device port strings).
  - `qubes-core-admin/qubes/ext/block.py:389-408` (`BlockDeviceExtension.device_get`): **Clean** — reads `vm.untrusted_qdb` directly without caching unknown `port_id`s.
  - `qubes-app-linux-usb-proxy/qubesusbproxy/core3ext.py:638-647` (`USBDeviceExtension.on_device_get_usb`): **Clean** — reads `vm.untrusted_qdb` directly without unbounded `lru_cache`.
  - `qubes-core-admin/qubes/storage/lvm.py` (`init_cache`/`reset_cache`) and `qubes/storage/zfs.py` (`ZFSPropertyCache`): **Clean** — populated only from dom0 `lvs`/`zfs` command outputs, not caller-supplied arbitrary strings.

### Confidence
- **Medium.** Unbounded cache insertion before `fire_event_for_permission` is directly verified in source; rated `medium` because reaching `admin.vm.device.pci.{Assign,Attach,Detach}` requires an opt-in GUI domain or management VM rather than a default unprivileged AppVM.
