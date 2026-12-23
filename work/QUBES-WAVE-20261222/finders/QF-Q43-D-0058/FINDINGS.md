# Security Review Findings: Chunk Q43-D-0058 (`qubes-core-admin/qubes/ext/block.py:1-715`, tree `r43`)

## LEAD Q43-D-0058-01 | qubes-core-admin/qubes/ext/block.py:265 | Unbounded recursion (`RecursionError`) in `BlockDevice.device_id` via cyclic untrusted QubesDB `/parent`

- **Trust boundary & call chain**: `guest -> dom0` / `USBVM -> dom0` (any running untrusted AppVM or `sys-usb` attacking dom0 `qubesd`).
  1. Event path: Guest writes to its own QubesDB -> `LocalVM._qdb_watch_reader` (`qubes/vm/__init__.py:614-630`) -> `BlockDeviceExtension.on_qdb_change` (`qubes/ext/block.py:356-365`) -> `utils.device_list_change` (`qubes/ext/utils.py:65-69`) -> `vm.fire_event("device-added:block", device=device)` -> `QubesMgmtEventsDispatcher.vm_handler` (`qubes/api/admin.py:67-82`) -> `QubesAPIServer.send_event` (`qubes/api/__init__.py:455`) -> `VirtualDevice.__str__` (`qubes/device_protocol.py:576`) -> `BlockDevice.device_id` (`qubes/ext/block.py:265-282`).
  2. Listing path: `admin.vm.device.block.Available` (`qubes/api/admin.py:1433`, invoked by `qvm-block` / `qui-devices`) -> `dev.device_id` and `dev.serialize()` (`qubes/device_protocol.py:1115`).
  3. VM startup path: `QubesVM.start` (`qubes/vm/qubesvm.py:1578-1595`) -> `BlockDeviceExtension.on_domain_start` (`qubes/ext/block.py:616`) -> `DeviceAssignment.devices` (`qubes/device_protocol.py:1395,1401`) -> `BlockDevice.device_id`.
- **Attacker control & vulnerable code**: Any running guest can write arbitrary values (up to `QDB_MAX_DATA = 3072`) to `/qubes-block-devices/<port_id>/parent` and trigger `/qubes-block-devices` in its own `untrusted_qdb`. In `qubes/ext/block.py:214-231` and `265-282`:
  ```python
            parent_ident, sep, interface_num = self._sanitize(
                untrusted_parent_info,
                safe_chars=self.DEVICE_ID_SAFE_CHARS,
            ).partition(":")
            devclass = "usb" if sep == ":" else "block"
            if not parent_ident:
                return None
            try:
                self._parent = self.backend_domain.devices[devclass][
                    parent_ident
                ]
  ```
  ```python
    @property  # type: ignore[misc]
    def device_id(self) -> str:
        parent_identity = ""
        p = self.parent_device
        if p is not None and p.backend_domain:
            p_info = p.backend_domain.devices[p.devclass][p.port_id]
            parent_identity = p_info.device_id
  ```
  Neither `parent_device` nor `device_id` rejects self-references (`parent_ident == self.port_id`), tracks a visited set, or caps recursion depth. Moreover, `device_id` discards `p` and constructs a fresh `BlockDevice` via `devices[p.devclass][p.port_id]` on every step. A self-parent (`a/parent = a`) or 2-node cycle (`a/parent = b`, `b/parent = a`) executes thousands of synchronous QubesDB IPC calls on `qubesd`'s single-threaded event loop before raising `RecursionError`. Because `fire_event` (`qubes/events.py:199`) does not catch handler exceptions, `utils.device_list_change` aborts at line 69 before updating `ext.devices_cache[vm.name]` (line 81), leaving device events and auto-attach stuck for that backend; `admin.vm.device.block.Available` aborts with unhandled exception; and any VM starting with a non-required block assignment from that backend catches the error in `QubesVM.start` (`qubesvm.py:1582-1595`) and kills itself.
- **Preconditions & assumptions**: Zero special privileges beyond a running qube with root access to its own `untrusted_qdb` (default in Qubes OS 4.3). Event-path trigger requires at least one `admin.Events` subscriber (`qui-devices` runs by default on Qubes desktop); listing-path triggers on any `qvm-block`/GUI refresh; VM-start DoS requires a victim VM having an `auto-attach` or `ask-to-attach` block assignment from that backend.
- **Decisive verification observation**: Set a test VM's `/qubes-block-devices/<id>/parent` to `<id>` (and separately a two-key cycle) and trigger `/qubes-block-devices`; observe `RecursionError` in `BlockDevice.device_id` during `on_qdb_change` (with `devices_cache` left un-updated), `admin.vm.device.block.Available` aborting, and startup of a VM with an auto-attach block assignment on that backend failing; after adding visited-set/cycle/depth checks, all three return cleanly without raising.
- **Duplicate check**: Previously documented in tracker (`ref/tracker/audit/phase1/core-admin.md` M4; `ref/tracker/advisories/02-outside-threat-model-worth-fixing/11-LOW-dom0-qubesd-startup-and-save-failures.md`; unsent patch `ref/tracker/patches/qubes-core-admin.patch` commit 1). Never submitted upstream; unfixed in `r43`.
- **r44 parity**: Same vulnerable code present in `r44` (`qubes-core-admin/qubes/ext/block.py:205-240` and `271-288`).
- **Cross-repo variant check**:
  - `qubesidx.py similar r43:qubes-core-admin/qubes/ext/block.py:BlockDevice.device_id` & `BlockDevice.parent_device`: checked `PCIDevice.parent_device` (`qubes-core-admin/qubes/ext/pci.py:258-265`, returns `None`), `USBDevice.parent_device` (`qubes-app-linux-usb-proxy/qubesusbproxy/core3ext.py:235-242`, returns `None`), `DeviceInfo.parent_device` (`qubes/device_protocol.py:1085-1093`, returns `self._parent`), `DeviceInfo.description` (`qubes/device_protocol.py:1049`, calls `f"sub-device of {self.parent_device}"` which also enters `BlockDevice.device_id` when name/serial are `"unknown"`).
  - `qubesidx.py query --tree r43 "recursive parent_device device_id untrusted_qdb lookup without cycle check"`: top hits were `BlockDevice.parent_device`, `DeviceInfo.parent_device`, `PCIDevice.parent_device`, `BlockDevice.device_id`, `USBDevice.parent_device`, `DeviceCollection.__getitem__`; only `BlockDevice` builds a recursive untrusted parent graph.
- **Confidence**: `high` — exact trigger and propagation path verified end-to-end across `block.py`, `utils.py`, `events.py`, `api/__init__.py`, `api/admin.py`, and `vm/qubesvm.py`.

---

## LEAD Q43-D-0058-02 | qubes-core-admin/qubes/ext/block.py:400 | Unhandled `qubesdb.Error` in `device_get` and `parent_device` when untrusted `/parent` exceeds `QDB_MAX_PATH` (64 bytes)

- **Trust boundary & call chain**: `guest -> dom0` / `USBVM -> dom0` (any running untrusted AppVM or `sys-usb` attacking dom0 `qubesd`).
  - Guest writes `/qubes-block-devices/<id>/parent` with a 42+ character value (no `:`) or 45+ character prefix before `:` -> `BlockDevice.parent_device` (`qubes/ext/block.py:208-230`) -> `self.backend_domain.devices[devclass][parent_ident]` (`block.py:222`) -> `DeviceCollection.__getitem__` (`qubes/devices.py:438`) ->
    - `block` branch: `BlockDeviceExtension.on_device_get_block` (`block.py:441`) -> `BlockDeviceExtension.device_get` (`block.py:400-402`) -> `vm.untrusted_qdb.list("/qubes-block-devices/{}/".format(port_id))` -> `qdbpy_list` (`qubes-core-qubesdb/python/qubesdb.c:169,187,454`) -> `qdb_list` (`client/qdb-client.c:449`) -> `verify_path` (`client/qdb-client.c:368`).
    - `usb` branch: `USBDeviceExtension.on_device_get_usb` (`qubes-app-linux-usb-proxy/qubesusbproxy/core3ext.py:672-674`) -> `vm.untrusted_qdb.list("/qubes-usb-devices/" + port_id.replace(".", "_"))`.
  - Reached via `on_qdb_change` -> `device-added:block` (`api/__init__.py:455`), `admin.vm.device.block.Available` (`api/admin.py:1433`, via `device_id`, `manufacturer`, or `serialize()`), `on_domain_start` (`block.py:616`), and direct `device-get:block` from `load_device_info` (`api/admin.py:1600`).
- **Attacker control & vulnerable code**: QubesDB values allow up to `QDB_MAX_DATA = 3072` bytes while QubesDB paths are capped at `QDB_MAX_PATH = 64` bytes including NUL (`qubes-core-qubesdb/include/qubesdb.h:93-94`). `parent_device` (`block.py:214-225`) imposes no length bound on `parent_ident` and catches only `KeyError`, and `device_get` (`block.py:399-407`) validates neither `port_id` syntax nor length:
  ```python
            try:
                self._parent = self.backend_domain.devices[devclass][
                    parent_ident
                ]
            except KeyError:
  ```
  ```python
        untrusted_qubes_device_attrs = vm.untrusted_qdb.list(
            "/qubes-block-devices/{}/".format(port_id)
        )
        if not untrusted_qubes_device_attrs:
            return None
  ```
  When `len(parent_ident) >= 42` (`block`: `21 + 42 + 1 == 64`) or `len(parent_ident) >= 45` (`usb`: `19 + 45 == 64`), `verify_path` fails (`strlen(path) >= 64`) and `qdb_list` returns `NULL` without setting `errno = ENOENT` (the preceding `qdb_read` of `/parent` succeeded with `errno == 0`). `qdbpy_list` executes `none(errno == ENOENT)` and raises `qubesdb.Error` (subclass of `RuntimeError`, not `KeyError`). This crashes `on_qdb_change` before `devices_cache` updates, breaks `admin.vm.device.block.Available`, breaks `BlockDevice.manufacturer` / `serialize()`, and aborts/kills starting VMs with block assignments on that backend in `QubesVM.start` (`qubesvm.py:1582-1595`). Notably, even the unsent tracker patch for M4 only validated `devclass == "block"` and left the `devclass == "usb"` branch (`block.py:222` -> `core3ext.py:672`) exposed.
- **Preconditions & assumptions**: Any running untrusted qube under Qubes OS defaults (same low preconditions as `LEAD Q43-D-0058-01`; no cycle needed, triggers on a single QubesDB lookup). Assumes real `qubesdb.QubesDB` C extension (unit tests mock `untrusted_qdb` with a Python dict that does not enforce `QDB_MAX_PATH`).
- **Decisive verification observation**: Against real `qubesdb.QubesDB` on a running VM, write `/qubes-block-devices/<id>/parent` with a 42-char ASCII string (block branch) and a 45-char ASCII prefix followed by `:1.0` (USB branch); observe `qubesdb.Error` raised out of `BlockDevice.parent_device`, `BlockDevice.device_id`, `on_qdb_change`, and `admin.vm.device.block.Available`; after validating `port_id` length/format in `parent_device`, `device_get`, and `on_device_get_usb`, all calls return cleanly without raising.
- **Duplicate check**: **NEW** — not present in `/srv/lanes/qubeswave/history.tsv` or `/srv/lanes/qubeswave/ref/tracker/` (neither in `audit/phase1/core-admin.md` nor `11-LOW-dom0-qubesd-startup-and-save-failures.md`; the unsent tracker patch `patches/qubes-core-admin.patch` also missed `device_get` and the `devclass == "usb"` branch).
- **r44 parity**: Same vulnerable code present in `r44` (`qubes-core-admin/qubes/ext/block.py:224-233`, `401-403`; `qubes-app-linux-usb-proxy/qubesusbproxy/core3ext.py:639-647`).
- **Cross-repo variant check**:
  - `qubesidx.py similar r43:qubes-core-admin/qubes/ext/block.py:BlockDeviceExtension.device_get`: checked `on_device_get_block` (`block.py:435`), `DeviceCollection.__getitem__` (`devices.py:425`), `PCIDeviceExtension.on_device_get_pci` (`pci.py:390`, uses dict/libvirt, not QubesDB).
  - `qubesidx.py query --tree r43 "untrusted_qdb list or read with unvalidated port_id exceeding QDB_MAX_PATH"`: checked `USBDeviceExtension.on_device_get_usb` (`qubes-app-linux-usb-proxy/qubesusbproxy/core3ext.py:666-675` in `r43`, `:639-647` in `r44`) — **confirmed sibling variant** (`vm.untrusted_qdb.list("/qubes-usb-devices/" + port_id.replace(".", "_"))` has no `usb_device_re` or length check, reachable both from `BlockDevice.parent_device` and `admin.vm.device.usb.*`).
- **Confidence**: `high` — verified directly in `block.py`, `core3ext.py`, `qubes-core-qubesdb/client/qdb-client.c`, and `qubes-core-qubesdb/python/qubesdb.c`.

---

## LEAD Q43-D-0058-03 | qubes-core-admin/qubes/ext/block.py:103 | `BlockDevice._load_lazily_name_and_serial` permits `=`, enabling serialized device-property corruption/override

- **Trust boundary & call chain**: `guest -> dom0` / `USBVM -> dom0` / `backend VM -> admin client (GuiVM, qui-devices, qvm-block)`.
  - Untrusted backend VM writes `/qubes-block-devices/<id>/desc` with model or label ending in `=` -> `BlockDevice._load_lazily_name_and_serial` (`qubes/ext/block.py:95-116`) -> `BlockDevice.name` / `BlockDevice.serial` -> `BlockDevice.serialize` (`block.py:165-180`) -> `DeviceInfo.serialize` (`qubes/device_protocol.py:1119-1159`) -> `DeviceSerializer.pack_property` (`device_protocol.py:146-163`) -> transmitted by `admin.vm.device.block.Available` (`qubes/api/admin.py:1433`) -> parsed by client `DeviceInfo.deserialize` (`device_protocol.py:1161-1223`) -> `DeviceSerializer.unpack_properties` (`device_protocol.py:79-144`).
- **Attacker control & vulnerable code**: `block.py:103-114` allows `=` in untrusted `desc` bytes:
  ```python
        desc = BlockDevice._sanitize(
            untrusted_desc, string.ascii_letters + string.digits + "()+,-.:=_/ "
        )
        model, _, label = desc.partition(" ")
        if model:
            serial = self._serial = model.replace("_", " ").strip()
  ```
  When `serial` or `name` ends with `=`, `DeviceSerializer.serialize_str` (`device_protocol.py:224`) wraps it in single quotes (`serial='device_id='`), creating a literal `='` sequence inside the field value. On deserialization, `DeviceSerializer.unpack_properties` (`device_protocol.py:116-126`) loops `while "='" in ut_rest:` and splits inside that value, clearing the field and creating/overwriting an arbitrary property key (for example, `serial='device_id='` overwrites `properties["device_id"]` to `""`, causing `parse_basic_device_properties` at `device_protocol.py:209` to raise `UnexpectedDeviceProperty` so the client downgrades the device to `UnknownDevice`, or `name='attachment='` injects an `attachment` key).
- **Preconditions & assumptions**: Any running untrusted backend VM advertising a block device in its own `untrusted_qdb`; client parses `admin.vm.device.block.Available` with `DeviceInfo.deserialize` (reproduced directly against `r43` `DeviceSerializer`). Impact is property-framing corruption / spoofing to `UnknownDevice` or empty-valued key injection; arbitrary non-empty values for injected keys are not achievable because `'` is stripped by `_sanitize`.
- **Decisive verification observation**: Serialize a `BlockDevice` whose `/desc` produces a trailing `=` in `serial` or `name` (e.g., `device_id= (foo)`), then pass the serialized bytes to `DeviceSerializer.unpack_properties` and `DeviceInfo.deserialize`; observe `device_id` overwritten to `""` and `DeviceInfo.deserialize` falling back to `UnknownDevice`; after fixing framing/sanitization, round-trip preserves exact `serial`, `name`, and `device_id`.
- **Duplicate check**: Previously noted as `L5` in archived phase-1 notes (`ref/tracker/audit/phase1/core-admin.md:119-125`), NOT in `history.tsv`, NOT in any tracker advisory or submitted PR, and unfixed in `r43`.
- **r44 parity**: Same vulnerable code present in `r44` (`qubes-core-admin/qubes/ext/block.py:111-113` and `qubes/device_protocol.py:116-126,224`).
- **Cross-repo variant check**:
  - `qubesidx.py similar r43:qubes-core-admin/qubes/ext/block.py:BlockDevice._load_lazily_name_and_serial`: checked `USBDevice._load_desc_from_qubesdb` (`qubes-app-linux-usb-proxy/qubesusbproxy/core3ext.py:263-322`) — **confirmed sibling variant**, since `USBDevice._sanitize` defaults to `string.punctuation` (which includes `=`) for `manufacturer`, `name`, and `serial`.
  - `qubesidx.py query --tree r43 "serialize device properties allowlist equals sign unpack_properties"`: root parser defect is shared in `qubes/device_protocol.py:DeviceSerializer.unpack_properties` (and its mirror in `qubes-core-admin-client`).
- **Confidence**: `high` — verified directly against `r43` `DeviceSerializer.pack_property` and `unpack_properties`.

---

## LEAD Q43-D-0058-04 | qubes-core-admin/qubes/ext/block.py:234 | Guest-amplifiable `O(N * M)` blocking libvirt `XMLDesc()` DoS in `BlockDevice.attachment` during `Available`

- **Trust boundary & call chain**: `guest -> dom0` / `USBVM -> dom0` (any running untrusted qube stalling dom0 `qubesd`).
  - Untrusted guest populates `N` valid fake entries `/qubes-block-devices/<id>/desc` (matching `name_re = \A[a-z0-9-]{1,12}\Z`) in its own `untrusted_qdb` -> `admin.vm.device.block.Available` (`qubes/api/admin.py:1432-1435`, triggered by `qvm-block ls` or `qui-devices`) -> `dev.serialize()` (`block.py:165` -> `device_protocol.py:1130`) -> `BlockDevice.attachment` (`qubes/ext/block.py:234-247`) -> `BlockDevice._is_attached_to` (`block.py:249-263`) -> `vm.libvirt_domain.XMLDesc()` + `lxml.etree.fromstring(...)`.
- **Attacker control & vulnerable code**: `block.py:234-247` explicitly warns against loop invocation, yet `DeviceInfo.serialize()` invokes it for every single device returned by `on_device_list_block`:
  ```python
    @property
    def attachment(self) -> Optional[QubesVM]:
        """
        Warning: this property is time-consuming, do not run in loop!
        """
        if not self.backend_domain or not self.backend_domain.is_running():
            return None
        for vm in self.backend_domain.app.domains:
            if not vm.is_running() or not hasattr(vm, "libvirt_domain"):
                continue
            if self._is_attached_to(vm):
                return vm

        return None
  ```
  Each `admin.vm.device.block.Available` request on a malicious qube with `N` fake block entries and `M` running VMs performs `N * M` synchronous blocking `libvirt_domain.XMLDesc()` IPC calls and full XML parses on `qubesd`'s single-threaded asyncio event loop (plus `1 + N` QubesDB `list()` calls in `on_device_list_block` -> `device_get`), stalling all dom0 `qubesd` operations across all qubes.
- **Preconditions & assumptions**: Any running untrusted qube under Qubes OS defaults plus any `admin.vm.device.block.Available` call (`qvm-block`, `qui-devices`). Exact stall duration depends on `M` (running VMs) and `N` (number of QubesDB keys allowed by `qubesdb-daemon`), not measured on a live host in this source-only review.
- **Decisive verification observation**: Populate e.g. 200–500 valid `/qubes-block-devices/<id>/desc` entries in a test AppVM with multiple VMs running, invoke `admin.vm.device.block.Available`, and count `libvirt_domain.XMLDesc()` calls and `qubesd` event-loop stall latency; observe `O(N * M)` `XMLDesc()` calls before caching/batching vs `O(M)` (or `O(1)` via `devices_cache`) after fix.
- **Duplicate check**: Partially overlaps open draft PR `QubesOS/qubes-core-admin#1047` (`[open/perf:low] Speed up PCI and block device listings`, in `history.tsv` and `ref/tracker/docs/submissions.md:34`), which frames it as performance rather than untrusted-guest `qubesd` DoS amplification; unfixed in `r43`.
- **r44 parity**: Same `O(N * M)` loop present in `r44` (`qubes-core-admin/qubes/ext/block.py:243-256`).
- **Cross-repo variant check**:
  - `qubesidx.py similar r43:qubes-core-admin/qubes/ext/block.py:BlockDevice.attachment`: checked `USBDevice.attachment` (`qubes-app-linux-usb-proxy/qubesusbproxy/core3ext.py:362-390`, `O(1)` QubesDB read of `connected-to`, no libvirt loop) and `PCIDevice.attachment` (`qubes/ext/pci.py`, dom0-only trusted device list).
  - `qubesidx.py query --tree r43 "untrusted_qdb on_qdb_change libvirt XMLDesc scan all running domains"`: confirmed `BlockDevice.attachment` and `BlockDeviceExtension.get_device_attachments` are the unique guest-reachable libvirt XMLDesc loops.
- **Confidence**: `high` — algorithmic amplification directly visible in `admin.py:1433` -> `device_protocol.py:1130` -> `block.py:234-263`.

---

## LEAD Q43-D-0058-05 | qubes-core-admin/qubes/ext/block.py:356 | Unthrottled guest-triggered synchronous `XMLDesc()` scan across all running VMs in `on_qdb_change`

- **Trust boundary & call chain**: `guest -> dom0` / `USBVM -> dom0` (any running untrusted qube saturating dom0 `qubesd`'s single-threaded event loop).
  - Guest writes repeatedly to `/qubes-block-devices` in its own `untrusted_qdb` (watched for every VM via `block.py:340`) -> `LocalVM._qdb_watch_reader` (`qubes/vm/__init__.py:614-630`) -> `BlockDeviceExtension.on_qdb_change` (`qubes/ext/block.py:356-365`) -> `BlockDeviceExtension.get_device_attachments` (`block.py:367-388`) -> `vm.libvirt_domain.XMLDesc()` + `lxml.etree.fromstring` for every running VM, followed by `on_device_list_block` (`block.py:409-433`, doing `1 + N` QubesDB `list()` IPCs and logging a warning per invalid key) and `utils.device_list_change` (`qubes/ext/utils.py:34-109`).
- **Attacker control & vulnerable code**: Any running guest controls both the frequency of writes to `/qubes-block-devices` and the number of subkeys under `/qubes-block-devices/`. In `qubes/ext/block.py:356-365`:
  ```python
    @qubes.ext.handler("domain-qdb-change:/qubes-block-devices")
    def on_qdb_change(self, vm, event, path):
        """A change in QubesDB means a change in a device list."""
        # pylint: disable=unused-argument
        device_attachments = self.get_device_attachments(vm)
        current_devices = dict(
            (dev.port_id, device_attachments.get(dev.port_id, None))
            for dev in self.on_device_list_block(vm, None)
        )
        utils.device_list_change(self, current_devices, vm, path, BlockDevice)
  ```
  There is no rate limiting, debouncing, or reuse of cached attachment state. Every watch wakeup synchronously blocks `qubesd`'s main asyncio loop while querying `libvirtd` `XMLDesc()` and parsing XML for all `M` running domains, re-listing all `N` guest keys, and scanning all running domains' block assignments. Combined with `on_device_list_block` (`block.py:426`), invalid keys under `/qubes-block-devices/` also multiply dom0 journald log volume on every trigger.
- **Preconditions & assumptions**: Any running untrusted qube under Qubes OS defaults; no admin interaction or device assignment is required. Actual CPU/event-loop starvation severity depends on how aggressively `qubesdb-daemon` coalesces queued watch notifications and how many VMs are running (unverified on a live host in this source-only review).
- **Decisive verification observation**: From a running guest, trigger repeated writes to `/qubes-block-devices` with multiple VMs running and measure `qubesd` RPC latency, `libvirtd` `XMLDesc()` call rate, and `qubesd` CPU usage; observe continuous synchronous `M`-domain `XMLDesc()` scans per watch delivery without throttling, and confirm debouncing/rate-limiting plus cached attachment state eliminates the `libvirtd` storm.
- **Duplicate check**: **NEW** — not in `/srv/lanes/qubeswave/history.tsv` or `/srv/lanes/qubeswave/ref/tracker/` (distinct from `#1047` listing optimization and `06-LOW-DOS-qmemman-freeze-and-qubesdb-dom0-memory-exhaustion.md`).
- **r44 parity**: Same unthrottled synchronous scan present in `r44` (`qubes-core-admin/qubes/ext/block.py:357-388`).
- **Cross-repo variant check**:
  - `qubesidx.py similar r43:qubes-core-admin/qubes/ext/block.py:BlockDeviceExtension.on_qdb_change`: top sibling hit `USBDeviceExtension.on_qdb_change` (`qubes-app-linux-usb-proxy/qubesusbproxy/core3ext.py:629-637` in `r43`, `:602-610` in `r44`) is also unthrottled on guest writes to `/qubes-usb-devices`, though it queries QubesDB rather than invoking `libvirtd` `XMLDesc()` across all running VMs.
  - `qubesidx.py query --tree r43 "untrusted_qdb on_qdb_change libvirt XMLDesc scan all running domains"`: confirmed no other QubesDB watch handler triggers a full-domain libvirt `XMLDesc()` scan.
- **Confidence**: `medium` — unthrottled guest-to-`libvirtd` amplification is confirmed in source, while live event-loop starvation latency depends on QubesDB watch coalescing and VM count.
