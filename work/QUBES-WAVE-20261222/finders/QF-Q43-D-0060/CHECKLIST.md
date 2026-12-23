# Bug-Class Sweep Checklist — Q43-D-0060 (`qubes-core-admin/qubes/ext/pci.py:1-584`)

Target tree: `r43` (`/srv/lanes/qubeswave/trees/r43/qubes-core-admin/qubes/ext/pci.py`, 584 lines, 26 functions).
Comparison tree: `r44` (`/srv/lanes/qubeswave/trees/r44/qubes-core-admin/qubes/ext/pci.py`, 594 lines).

## a. C memory & integer safety
- **Checked**: Full file `qubes/ext/pci.py:1-584`.
- **Result**: Clean (not applicable). Pure Python module with no C code, `ctypes`, `cffi`, raw struct packing, or manual buffer/length arithmetic. Integer parsing occurs only in `attached_devices` (`pci.py:127`, `int(devnum)` from dom0-owned XenStore `backend/pci`) and `qubes/utils.py:424,477,491` (hex/decimal PCI bus numbers from dom0 sysfs / validated regex groups).

## b. Shared memory & double-fetch / TOCTOU
- **Checked**:
  - `attached_devices` (`pci.py:105-132`): reads dom0-owned XenStore `/local/domain/0/backend/pci/<domid>/<devid>/{domain,num_devs,dev-N}`. Guests only have read-only access to `backend/pci` (they own `device/pci`, not `backend/pci`). Non-atomic multi-read TOCTOU can raise `TypeError` (`int(None)` or `None[5:]`) if a domain tears down concurrently, but `attached_devices` is only called by unused `PCIDevice.frontend_domain` (`pci.py:352`) and has no cross-boundary security impact.
  - `on_device_pre_attached_pci` (`pci.py:438-457`): TOCTOU / cache-coherency mismatch between live sysfs check (`path_to_sbdf(device.port_id)` and `os.path.exists(...)` at lines 438-439) and `_cache_get(device.backend_domain, device.port_id)` at line 456. If `_cache_get` previously cached `UnknownDevice` before PCI hotplug, line 438 passes while line 456 returns stale `UnknownDevice`, crashing `bind_pci_to_pciback` (`device.libvirt_name`) with `AttributeError`. Covered under `LEAD Q43-D-0060-03`.
  - `on_device_pre_detached_pci` (`pci.py:490-520`): runs `xl pci-list`, yields to `await vm.run_service_for_stdio("qubes.DetachPciDevice", ...)`, then calls `vm.libvirt_domain.detachDevice(...)`. Guest controls timing and completion of `qubes.DetachPciDevice` (covered under `LEAD Q43-D-0060-01`).

## c. Path, filename & filesystem safety
- **Checked**:
  - `load_pci_classes` (`pci.py:62-64`): opens static dom0 path `/usr/share/hwdata/pci.ids` (`encoding="utf-8", errors="ignore"`). No untrusted path input.
  - `PCIDevice.__init__` (`pci.py:154-196`):
    - `libvirt_name` checked against anchored `_libvirt_regex` (`\Apci_(?P<segment>[0-9a-f]{4})_(?P<bus>[0-9a-f]{2})_(?P<device>[0-9a-f]{2})_(?P<function>[0-9a-f])\Z`, `pci.py:149-152,156`).
    - `port.port_id` checked via `is_pci_path` (`qubes/utils.py:513-532`, anchored regex restricting to root bus hex + `_[0-9a-f]{2}\.[0-9a-f](-[0-9a-f]{2}_[0-9a-f]{2}\.[0-9a-f])*`) and `path_to_sbdf` (`qubes/utils.py:454-510`, strict hex regex per hop) or `PCIDevice.regex` (`pci.py:145-148`, anchored hex SBDF regex).
  - `on_device_pre_attached_pci` (`pci.py:438-439`): `sbdf = path_to_sbdf(device.port_id)` then `os.path.exists(f"/sys/bus/pci/devices/{sbdf}")`. Because `path_to_sbdf` constructs `current_dev` strictly from hex-matched components (`{segment}:{bus_num:02x}:{device}.{function}`), no `..`, `/`, or symlink traversal is possible.
- **Result**: Clean.

## d. Protocol framing & escaping
- **Checked**:
  - `templates/libvirt/devices/pci.xml` rendered at `pci.py:459-465` and `pci.py:514-520`: `vm.app.env` uses `jinja2.Environment(..., undefined=jinja2.StrictUndefined, autoescape=True)` (`qubes/app.py:1028-1037`). `device.{segment,bus,device,function}` are strict fixed-length lowercase hex; `options.get('permissive', ...)` and `options.get('no-strict-reset', ...)` are tested strictly against `('1', 'yes', 'true', 'on')` (boolean truthiness bug from PR #1009 / Advisory 42 is already fixed in `r43` `pci.xml`) and never interpolated into XML; `power_mgmt` is used only as a boolean guard.
  - `on_device_pre_detached_pci` (`pci.py:513-520`): omits `options` when rendering `libvirt/devices/pci.xml` under `StrictUndefined`, raising uncaught `jinja2.exceptions.UndefinedError: 'options' is undefined` on live detach (functional regression already documented in tracker proof `QubesOS__qubes-core-admin__pci-live-detach`, still unpatched in `r43` and `r44`).
  - `on_device_pre_detached_pci` (`pci.py:496-500`): `re.search(r"^(\d+.\d+)\s+{}$".format(device.data["sbdf"]), result, flags=re.MULTILINE)`. `device.data["sbdf"]` is validated hex SBDF (no regex injection; unescaped `.` is benign regex slop). `(\d+.\d+)` misses hex virtual slots `0a.0`-`1f.7` (functional bug, and `xl pci-list` is empty for HVM domains with stubdoms as documented in `pci-live-detach`).
  - `PCIDevice.device_id` (`pci.py:291-304`): `_load_desc()` (`pci.py:341-346`) assigns both `self._vendor_id` and `self._product_id`, so line 297 (`if self._product_id is None:`) is skipped after line 292 runs, bypassing `allowed_chars` sanitization on `_product_id`. No security impact because `//product/@id` comes from dom0 libvirt PCI XML (`0xXXXX`).
  - `lxml.etree.fromstring(...)` (`pci.py:249,282,331,373,401`): parses only dom0 `libvirtd` XML (`nodeDevice.XMLDesc()` / `libvirt_domain.XMLDesc()`), never guest-supplied XML.
- **Result**: Clean for security injection; non-security functional bugs noted (`options` `UndefinedError`, `\d+.\d+` regex, skipped `_product_id` sanitization).

## e. Command & option injection (Shell/C/Python)
- **Checked**:
  - `on_device_pre_detached_pci` (`pci.py:490-492`): `subprocess.Popen(["xl", "pci-list", str(vm.xid)], stdout=subprocess.PIPE)` — list argv, `shell=False`, `vm.xid` is integer Xen domid. No command or option injection.
  - `on_device_pre_detached_pci` (`pci.py:507-511`): `await vm.run_service_for_stdio("qubes.DetachPciDevice", user="root", input="00:{}".format(vmdev).encode())` — static service name, `user="root"`, `asyncio.create_subprocess_exec` with list argv (`qubes/vm/qubesvm.py:1902-1910`), `vmdev` matched `\d+.\d+` from `xl pci-list`. No command injection in dom0 or guest (note guest `qubes.DetachPciDevice` is trusted only by the guest itself; dom0's issue is trusting guest stdio/completion, covered in `LEAD Q43-D-0060-01`).
- **Result**: Clean.

## f. Policy, authorization & state machine
- **Checked**:
  - `on_device_list_pci` (`pci.py:366`): correctly enforces `if vm.qid != 0: return`.
  - **LEAD Q43-D-0060-02** (`on_device_get_pci` `pci.py:390-394`, `on_device_pre_attached_pci` `pci.py:435-475`, `on_domain_pre_start` `pci.py:530-539`): omits `vm.qid != 0` / `device.backend_domain.qid != 0`. Any caller with `admin.vm.device.pci.{Attach,Assign}` access (opt-in delegated Admin API / GUI domain setups, even with a qrexec policy denying `+dom0+*` arguments!) can pass a non-dom0 `backend_domain` name (`+work+00_14.0` or `+sys-gui+00_14.0`), resolve dom0's physical PCI hardware via `on_device_get_pci`, bypass `DeviceAlreadyAttached` (`qubes/devices.py:213`, because `on_device_list_attached` hardcodes `backend_domain=dom0` at `pci.py:422`) and `required` detach protection (`qubes/devices.py:338`), and bind/pass through dom0's physical PCI hardware via `on_device_pre_attached_pci` (`r43`) or `on_domain_pre_start` + `templates/libvirt/xen.xml:176-181` (`r43` and `r44`).
  - **LEAD Q43-D-0060-01** (`on_device_pre_detached_pci` `pci.py:477-528`): invokes untrusted guest's `qubes.DetachPciDevice` before `vm.libvirt_domain.detachDevice(...)` and re-raises on `CalledProcessError`, letting a compromised PV PCI-holding guest veto live PCI hardware detachment by exiting non-zero or hanging indefinitely.
  - `PCIDevice` assignment modes (`pci.py:143-196` vs `r44:161`): `r43` lacks `SUPPORTED_ASSIGNMENT_MODES = frozenset({AssignmentMode.REQUIRED})` added in `r44`, so `auto-attach`/`ask-to-attach` PCI assignments are unbound to `pciback` by `on_domain_pre_start` (`pci.py:533`) without being attached by `xen.xml:176` (`get_assigned_devices(True)`). Functional/state inconsistency fixed in `r44`.
  - `attached_devices` (`pci.py:129-130`) & `PCIDevice.frontend_domain` (`pci.py:352-353`): strips fixed 5-char `"0000:"` prefix (corrupting non-0000 segments) and keys by BDF (`02_00.0`) instead of PCI path (`00_1a.0-00_00.0`), so `frontend_domain` returns `None` for bridged devices; unused in core-admin.

## g. Network & firewall
- **Checked**: Full file `qubes/ext/pci.py:1-584`.
- **Result**: Clean (not applicable — PCI passthrough extension contains no networking, nftables/iptables, routing, conntrack, or DNS logic).

## h. Error paths & resource exhaustion
- **Checked**:
  - **LEAD Q43-D-0060-01** (`on_device_pre_detached_pci` `pci.py:507-511`): `await vm.run_service_for_stdio("qubes.DetachPciDevice", user="root", input=...)` leaves `stdout=subprocess.PIPE, stderr=subprocess.PIPE` (`qubes/vm/qubesvm.py:1926-1927`) and awaits unbounded `p.communicate()` with no timeout and no size cap, even though `pci.py:507` discards stdout/stderr! Contrast `qubes/ext/audio.py:107-113` which explicitly passes `stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL`. A compromised PV guest with a PCI device can stream unbounded bytes to stdout/stderr to OOM-kill dom0 `qubesd`, or sleep indefinitely to hang the detach coroutine and leak `qrexec-client`. Also runs synchronous `subprocess.Popen(["xl", "pci-list", ...]).communicate()` inside an `async def`, stalling the `qubesd` event loop (`pci.py:490-493`).
  - **LEAD Q43-D-0060-03** (`_cache_get` `pci.py:577-584`): `@functools.lru_cache(maxsize=None)` has no eviction cap and caches `UnknownDevice` on `DeviceNotFound`. Any delegated Admin API caller with `admin.vm.device.pci.{Detach,Attach,Assign}` access reaches `load_device_info` (`qubes/api/admin.py:1609`) -> `on_device_get_pci` -> `_cache_get` **before** `fire_event_for_permission` by supplying any non-`*` `device_id` suffix and distinct nonexistent `is_pci_path`-matching `port_id`s (e.g., `00_1f.7-00_00.0`, ...), growing `qubesd` memory without bound and pinning deleted `QubesVM` instances in cache keys when combined with `LEAD Q43-D-0060-02`.
  - Dead/buggy error handling: `on_device_pre_attached_pci` (`pci.py:466-475`) catches `subprocess.CalledProcessError` (never raised by `libvirt` calls) instead of `libvirt.libvirtError` and passes an extra positional `e` to `vm.log.exception(...)` (same logging bug at `pci.py:521-527`, already noted in `pci-live-detach`).
  - `unsupported_devices_warned` (`pci.py:46,381-385`): bounded by host dom0 libvirt PCI device list; no attacker control.

## i. Historical QSB & duplicate check
- **Checked**: `/srv/lanes/qubeswave/history.tsv` and `/srv/lanes/qubeswave/ref/tracker/`.
- **Prior items in this area**:
  - `QSB-052`, `QSB-080`, `QSB-100`, `QSB-103`: Xen hypervisor PCI passthrough / MSI / phantom function bugs (different layer).
  - `ADV:42-MEDIUM-pci-permissive-truthiness-...` (`QubesOS/qubes-issues#11357`, `qubes-core-admin#1009`): boolean string truthiness in `pci.xml` (`permissive=False`, `no-strict-reset=False`) — already fixed in `r43` and `r44` `templates/libvirt/devices/pci.xml`.
  - `ADV:86-LOW-xen-msix-stale-entry-after-forced-pci-detach` and tracker proof `QubesOS__qubes-core-admin__pci-live-detach`: documented functional live-detach failures (`xl pci-list` empty on HVM, `vdevfn` `00.0` on PV, `options` `UndefinedError`, missing `<driver name="xen"/>`). Did **not** identify `LEAD Q43-D-0060-01` (guest-controlled `run_service_for_stdio` OOM DoS / infinite hang / detach veto).
  - `ADV:92-LOW-OPTIN-limited-gui-domain-can-assign-dom0-pci-devices` (`QubesOS/qubes-issues#11423`) and closed `QubesOS/qubes-issues#11323`: covered `sys-gui` Salt policy granting `admin-local-rwx` (letting `sys-gui` request `+dom0+<pci>`). Did **not** identify `LEAD Q43-D-0060-02` (`qubes/ext/pci.py` `on_device_get_pci` / `on_device_pre_attached_pci` / `on_domain_pre_start` omitting `qid == 0` so non-dom0 `backend_domain` names resolve and attach dom0 PCI hardware, bypassing `+dom0+*` policy restrictions) or `LEAD Q43-D-0060-03` (`_cache_get` unbounded `lru_cache(maxsize=None)` memory exhaustion).
- **Result**: All three leads (`Q43-D-0060-01`, `Q43-D-0060-02`, `Q43-D-0060-03`) are **new** and unpatched in both `r43` and `r44`.
