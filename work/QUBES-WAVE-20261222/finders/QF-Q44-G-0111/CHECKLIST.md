# Bug-Class Sweep Checklist — Chunk Q44-G-0111

Chunk scope (`r44`, class `G`, 690 lines, 29 functions):
- `qubes-core-admin/qubes/ext/pci.py:1-594` (26 functions)
- `qubes-core-admin/qubes/ext/r3compatibility.py:1-96` (3 functions)

## a. C memory & integer safety
- **Status:** Clean (pure Python chunk; checked Python integer parsing, slicing, and subprocess I/O boundaries).
- **Checked:**
  - `pci.py:134-137` (`attached_devices`): `int(devnum)` and `dbdf[len("0000:"):]` read dom0-writable XenStore `backend/pci/<domid>/<devid>/*`. No guest can write `backend/pci`. Functional quirks only: slicing `len("0000:")` truncates non-`0000` PCI segments and missing transient keys returning `None` would raise `TypeError`.
  - `pci.py:98-109` (`pcidev_class`, `pcidev_interface`): fixed slice `class_id[0:4]` and `class_id[2:]` on dom0 libvirt hex class text.
  - `pci.py:412-416` (`on_device_list_attached`): `attrib[...][2:]` on dom0 libvirt domain XML `<address>` attributes.
  - `r3compatibility.py:90,95` (`write_services`): `str(int(bool(value)))` strictly outputs `"0"` or `"1"`.

## b. Shared memory & double-fetch
- **Status:** Clean for security; non-security TOCTOU noted.
- **Checked:**
  - `pci.py:124-137` (`attached_devices`): reads dom0 XenStore `backend/pci/*` (dom0-owned, guest read-only; no untrusted writer).
  - `pci.py:181-188` (`PCIDevice.__init__`), `pci.py:448-477` (`on_device_pre_attached_pci`), `pci.py:540-549` (`on_domain_pre_start`): sysfs `/sys/bus/pci/devices/<sbdf>` lookups and libvirt `nodeDeviceLookupByName` / `dettach` operate on dom0 sysfs/libvirt; an unprivileged guest cannot write dom0 sysfs or create PCI device nodes.
  - `r3compatibility.py:59,89-96` (`on_domain_qdb_create`, `write_services`): strictly write-only from dom0 into `vm.untrusted_qdb` (`/qubes-vm-type`, `/qubes-service/*`); dom0 never reads back these keys.

## c. Path, filename & filesystem safety
- **Status:** Clean.
- **Checked:**
  - `pci.py:61-63` (`load_pci_classes`): opens fixed dom0 root-owned path `/usr/share/hwdata/pci.ids`.
  - `pci.py:448-451` (`on_device_pre_attached_pci`): checks `os.path.exists(f"/sys/bus/pci/devices/{sbdf}")` where `sbdf` comes from `qubes.utils.path_to_sbdf(device.port_id)` (`qubes/utils.py:475-531`), which validates every segment/bus/device/function against `\A[0-9a-f]+\Z` regexes, preventing `..` or `/` path traversal.
  - `pci.py:165-198` (`PCIDevice.__init__`): `libvirt_name` checked against `_libvirt_regex` (`pci_[0-9a-f]{4}_[0-9a-f]{2}_[0-9a-f]{2}_[0-9a-f]`) and `sbdf` checked against `PCIDevice.regex`.

## d. Protocol framing & escaping
- **Status:** Clean for injection; one functional template defect and one regex defect noted.
- **Checked:**
  - `pci.py:257-259,290-292,340,406` (`interfaces`, `description`, `_load_desc`, `on_device_list_attached`): `lxml.etree.fromstring` parses only trusted dom0 `libvirt` XML (`nodeDeviceLookupByName().XMLDesc()` and `libvirt_domain.XMLDesc()`).
  - `pci.py:468-477` (`on_device_pre_attached_pci`) and `templates/libvirt/devices/pci.xml:1-20`: Jinja2 template uses `autoescape=True` (`qubes/app.py:1394`); `device.{segment,bus,device,function}` are fixed-width hex from `PCIDevice.regex`, and `options.get('no-strict-reset'|'permissive')` are safely coerced via `|string|lower in ('1', 'yes', 'true', 'on')` (the prior truthiness bug in `ADV:42` is fixed in both `r44` and `r43` `pci.xml`).
  - `pci.py:521-529` (`on_device_pre_detached_pci`): **functional defect** — renders `libvirt/devices/pci.xml` without passing `options={}`; under `StrictUndefined` (`qubes/app.py:1393`), this unconditionally raises `jinja2.exceptions.UndefinedError: 'options' is undefined` on live detach (previously noted in `ADV:42`, still unfixed in `r44` and `r43`).
  - `pci.py:508-514` (`on_device_pre_detached_pci`): `re.search(r"^(\d+.\d+)\s+{}$".format(device.data["sbdf"]), result, flags=re.MULTILINE)` — `sbdf` is regex-validated hex/colon/dot (no regex injection/ReDoS), though `.` is unescaped and `\d+.\d+` fails to match hex guest virtual slots `0a.0`-`1f.7` (functional bug).
  - `pci.py:516-520` (`on_device_pre_detached_pci`): stdin to `qubes.DetachPciDevice` is `"00:{}".format(vmdev)` where `vmdev` comes from `xl pci-list` in dom0 and matches `\d+.\d+` (no newline/shell-metacharacter injection into guest script).
  - `pci.py:295-313` (`PCIDevice.device_id`): sanitizes `vendor_id`, but `_load_desc()` called at line 301 already populates `self._product_id` (`pci.py:354`), making lines 305-309 (`if self._product_id is None:`) dead code on first access; not exploitable because libvirt formats `//product/@id` as a 16-bit hex integer (`0xXXXX`).
  - `r3compatibility.py:59,89-96`: writes fixed `/qubes-vm-type` literals and fixed allow-listed `/qubes-service/{ntpd,qubes-update-check,qubes-dvm,yum-proxy-setup}` keys with `"0"`/`"1"` values.

## e. Command & option injection (Shell/C/Python)
- **Status:** Clean.
- **Checked:**
  - `pci.py:504-507` (`on_device_pre_detached_pci`): `subprocess.Popen(["xl", "pci-list", str(vm.xid)], stdout=subprocess.PIPE)` uses argument list (no `shell=True`) and integer `vm.xid`.
  - `pci.py:516-520` (`on_device_pre_detached_pci`): `vm.run_service_for_stdio("qubes.DetachPciDevice", user="root", input="00:{}".format(vmdev).encode())` invokes `asyncio.create_subprocess_exec` (`qubes/vm/qubesvm.py:2316`) with static service/user strings and `xl`-derived digits.
  - `r3compatibility.py`: no subprocess or shell execution.

## f. Policy, authorization & state machine
- **Status:** **2 security leads found** (`LEAD Q44-G-0111-01` guest detach veto; `LEAD Q44-G-0111-02` backend-domain and port-alias policy bypass).
- **Checked:**
  - `pci.py:371-375` vs `pci.py:394-398` (`on_device_list_pci` vs `on_device_get_pci`): `on_device_list_pci` enforces `if vm.qid != 0: return`, but `on_device_get_pci` omits this check completely. Any non-dom0 VM name passed as `<backend_domain>` in `admin.vm.device.pci.{Assign,Attach}` resolves dom0's physical PCI hardware through `_cache_get` -> `PCIDevice.__init__` -> dom0 sysfs/libvirt.
  - `pci.py:163-205` (`PCIDevice.__init__`): omits `port.backend_domain.qid == 0` check, and when `is_pci_path(port.port_id)` is `False` (lines 181-184), falls back to raw `sbdf = port.port_id`, allowing non-canonical aliases (e.g. `0000_00_1f.0` vs `00_1f.0`, and raw `02_00.0` / `0000_02_00.0` for bridged devices whose canonical path is `00_1c.0-00_00.0`) to bypass qrexec argument deny/allow rules targeting `+dom0+*` or canonical PCI paths, and bypassing sysfs existence checks for non-root BDFs.
  - `pci.py:445-485` (`on_device_pre_attached_pci`, reachable on `r43`, gated by `SUPPORTED_ASSIGNMENT_MODES` in `r44`) and `pci.py:540-549` (`on_domain_pre_start`, reachable on `r44` and `r43`): neither checks `device.backend_domain.qid == 0` before calling `bind_pci_to_pciback` on dom0 hardware and passing it to the target VM via `templates/libvirt/xen.xml:178-183` / `pci.xml`. Furthermore, because `on_device_list_attached` (`pci.py:432`) always attributes live attached devices to `dom0` with canonical `sbdf_to_path`, assignments created with a spoofed backend or alias fail to match in `DeviceCollection.detach` (`qubes/devices.py:368`).
  - `pci.py:516-538` (`on_device_pre_detached_pci`): guest-controlled exit status from `qubes.DetachPciDevice` raises `subprocess.CalledProcessError` and aborts before `vm.libvirt_domain.detachDevice(...)`, letting a compromised PCI-holding guest veto hot-detachment.
  - `r3compatibility.py:44-96`: verified all `features-request` handlers in `qubes-core-admin` (`core_features.py`, `supported_features.py`, `windows.py`, `services.py`) — none allow untrusted guests to set `service.ntpd`, `check-updates`, `dvm`, or `updates-proxy-setup`. `on_domain_load` (`r3compatibility.py:63-76`) runs only during dom0 `qubes.xml` loading (`events_enabled` is already `True` when `fire_event` dispatches handlers per `qubes/events.py:215`).

## g. Network & firewall
- **Status:** Clean.
- **Checked:**
  - `pci.py`: no network/firewall/routing logic.
  - `r3compatibility.py`: R4.4 removed R3-era iptables QubesDB generation (`write_iptables_qubesdb_entry` existed in `r43`, dropped in `r44` commit `1826c6ac`); module constants `yum_proxy_ip`/`yum_proxy_port` (`r3compatibility.py:27-28`) are unused.

## h. Error paths & resource exhaustion
- **Status:** **2 security leads found** (`LEAD Q44-G-0111-01` `qubesd` OOM/hang on `qubes.DetachPciDevice`; `LEAD Q44-G-0111-03` unbounded `_cache_get` LRU cache); additional non-security error-handling bugs noted.
- **Checked:**
  - `pci.py:516-520` (`on_device_pre_detached_pci`): `await vm.run_service_for_stdio("qubes.DetachPciDevice", user="root", input=...)` buffers unbounded untrusted guest stdout and stderr in `qubesd` RAM (`qubes/vm/qubesvm.py:2344-2350`) despite discarding the return value, and has no execution timeout (`asyncio.wait_for`), allowing a compromised `sys-net`/`sys-usb` to OOM-kill dom0 `qubesd` or wedge the detach RPC and leak a `qrexec-client` subprocess indefinitely (`LEAD Q44-G-0111-01`).
  - `pci.py:587-594` (`_cache_get`) via `pci.py:394-398` (`on_device_get_pci`): `@functools.lru_cache(maxsize=None)` caches both `UnknownDevice` (on `DeviceNotFound`) and nonexistent non-root `PCIDevice` entries indefinitely until `qubesd` exits (`on_app_close`), and is invoked from `QubesAdminAPI.load_device_info` (`qubes/api/admin.py:2052,2088,2159,2191`) **before** `fire_event_for_permission`. Also pins strong references to arbitrary non-dom0 `QubesVM` instances (`LEAD Q44-G-0111-03`).
  - `pci.py:428-442` (`on_device_list_attached`): non-security error-handling bug — catches `DeviceNotFound` but not `UnsupportedDevice`; if a bridged PCI device disappears from sysfs while attached, `sbdf_to_path` returns `None` (`qubes/utils.py:432`) and `PCIDevice.__init__` raises `UnsupportedDevice` (`pci.py:170`), crashing `admin.vm.device.pci.Attached` and `DeviceCollection.detach()`.
  - `pci.py:479-485` (`on_device_pre_attached_pci`): non-security error-handling bug — catches `subprocess.CalledProcessError` instead of `libvirt.libvirtError`, and passes extra arg `e` to `vm.log.exception` with no `%s` placeholder.
  - `pci.py:504-507` (`on_device_pre_detached_pci`): synchronous blocking `subprocess.Popen(...).communicate()` inside an `async def` handler stalls the `qubesd` event loop briefly while `xl pci-list` runs.

## i. Historical QSB & duplicate check
- **Checked `/srv/lanes/qubeswave/history.tsv` and `/srv/lanes/qubeswave/ref/tracker/`:**
  - **QSB-052, QSB-080, QSB-100, QSB-103:** Xen hypervisor PCI passthrough / MSI / phantom function issues — unrelated to `qubes/ext/pci.py`.
  - **ADV:42 (`42-MEDIUM-pci-permissive-truthiness-...`):** Covered `permissive=False`/`no-strict-reset=False` truthiness in `templates/libvirt/devices/pci.xml` (fixed in both `r44` and `r43` `pci.xml`) and noted missing `options={}` on live detach in `pci.py:522` (still unfixed in `r44`/`r43`, functional bug only). Did NOT cover `qubes.DetachPciDevice` OOM/hang/veto, `on_device_get_pci` missing `vm.qid != 0` / BDF alias bypass, or `_cache_get` unbounded LRU cache.
  - **ADV:67 (`67-LOW-qubes-core-admin-1013-sriov-pool-from-paranoid-restore`):** About an open SR-IOV PR (`qubes/ext/sriov.py`), not `pci.py`.
  - **ADV:92 (`92-LOW-OPTIN-limited-gui-domain-can-assign-dom0-pci-devices`, `QubesOS/qubes-issues#11423`):** About Salt granting `admin-local-rwx` to limited GUI domains so they can call `admin.vm.device.pci.Assign` targeting `dom0` directly. Distinct from `LEAD Q44-G-0111-02`, which is in `qubes/ext/pci.py` itself and bypasses even explicit qrexec argument policies denying `+dom0+*` or canonical PCI paths.
  - **Tracker `work/PERF-855-BEN` (`QubesOS/qubes-core-admin#855`):** Performance work mentioning `_cache_get` lifecycle on `qubes-close`, not the unbounded `maxsize=None` memory-exhaustion / `UnknownDevice`-caching DoS (`LEAD Q44-G-0111-03`).
  - **Commit `7bf0bbf9` (`pci: await in-guest DetachPciDevice when detaching device`, 2026-10-09):** Introduced the `await vm.run_service_for_stdio("qubes.DetachPciDevice", ...)` call in `on_device_pre_detached_pci` without timeout or output limits (`LEAD Q44-G-0111-01`).
  - **Commits `1826c6ac` & `25bb87a9` (`r3compatibility.py`):** Dropped R3 iptables entries and added `on_domain_load` migration of `check-updates` to `service.qubes-update-check`; no security defects found in these changes.
