# Security Findings — Q44-G-0109 (`qubes-core-admin/qubes/ext/block.py`)

## LEAD Q44-G-0109-01 | qubes-core-admin/qubes/ext/block.py:270 | Cyclic or long /qubes-block-devices/*/parent causes RecursionError DoS in dom0 qubesd (breaks detach, victim VM startup, events, and listing)

- **Trust boundary:** `guest -> dom0` and `USBVM -> dom0` (any compromised running qube — AppVM, DispVM, TemplateVM, `sys-usb`, or `sys-net` — attacking dom0 `qubesd` and victim qubes that have block devices attached or assigned from it).
- **Exact call chains:**
  1. **Zero-interaction `qubesd` watch/event failure & cache wedging (default desktop with `admin.Events` listener such as `qui-devices` / `qui-domains`):**
     - `qubes-core-admin/qubes/ext/block.py:340` (`BlockDeviceExtension.on_domain_init_load` watches `/qubes-block-devices` on every domain)
     - `qubes-core-admin/qubes/vm/__init__.py:650-669` (`LocalVM._qdb_watch_reader` fires `domain-qdb-change:/qubes-block-devices`)
     - `qubes-core-admin/qubes/ext/block.py:356-365` (`BlockDeviceExtension.on_qdb_change` -> `utils.device_list_change`)
     - `qubes-core-admin/qubes/ext/utils.py:66-69` (`vm.fire_event("device-added:block", device=device)`)
     - `qubes-core-admin/qubes/api/admin.py:70-87` (`QubesMgmtEventsDispatcher.vm_handler` -> `self.send_event`)
     - `qubes-core-admin/qubes/api/__init__.py:573` (`f"{k}\0{v}\0"` calls `BlockDevice.__str__`)
     - `qubes-core-admin/qubes/device_protocol.py:567-568` (`VirtualDevice.__str__` accesses `self.device_id`)
     - `qubes-core-admin/qubes/ext/block.py:270-287` (`BlockDevice.device_id`) <-> `qubes-core-admin/qubes/ext/block.py:204-240` (`BlockDevice.parent_device`) -> `qubes-core-admin/qubes/devices.py:456-474` (`DeviceCollection.__getitem__`) -> `qubes-core-admin/qubes/ext/block.py:436-444, 389-408` (`on_device_get_block` -> `device_get`).
  2. **Blocking `qvm-block detach`, `attach`, `Attached`, and `Available` on a victim VM:**
     - `qubes-core-admin/qubes/api/admin.py:2176-2200` (`vm_device_detach`) -> `qubes-core-admin/qubes/devices.py:354-380` (`DeviceCollection.detach`) -> `qubes-core-admin/qubes/devices.py:406-423` (`get_attached_devices`) -> `qubes-core-admin/qubes/device_protocol.py:1291-1292` (`DeviceAssignment.__init__` accesses `device.device_id`) -> `block.py:270-287`.
     - Same `get_attached_devices()` path blocks `DeviceCollection.attach` (`qubes/devices.py:231`) for any other block device on the same victim VM, and `admin.py:1915` (`vm_device_available`) / `admin.py:2029` (`vm_device_attached`) fail on `dev.device_id` / `serialize()`.
  3. **Killing a starting victim VM with a non-required `auto-attach` or `ask-to-attach` block assignment:**
     - `qubes-core-admin/qubes/vm/qubesvm.py:1723-1738` (`QubesVM.start` fires `domain-start`; on any `Exception` calls `self.kill()` and re-raises)
     - `qubes-core-admin/qubes/ext/block.py:590-622` (`BlockDeviceExtension.on_domain_start` iterates `assignment.devices` and checks `assignment.matches(device)` without catching exceptions)
     - `qubes-core-admin/qubes/device_protocol.py:1395-1406, 1529` (`DeviceAssignment.devices` / `matches` accesses `dev.device_id`) -> `block.py:270-287`.
- **Attacker-controlled input and vulnerable code:**
  Any running qube has full write access to its own QubesDB subtree `/qubes-block-devices/*` and watch key `/qubes-block-devices`. Writing `/qubes-block-devices/<id>/parent` with `<id>` (a self-loop, e.g., `sda -> sda`) or a mutual cycle (`sda -> sdb -> sda`), or an acyclic chain (`d0 -> d1 -> ... -> dN`), reaches:
  ```python
  # qubes-core-admin/qubes/ext/block.py:223-240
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
  except KeyError:
      self._parent = qubes.device_protocol.UnknownDevice(
          qubes.device_protocol.Port(
              self.backend_domain, parent_ident, devclass=devclass
          )
      )
  self._interface_num = interface_num
  return self._parent
  ```
  ```python
  # qubes-core-admin/qubes/ext/block.py:270-287
  @property  # type: ignore[misc]
  def device_id(self) -> str:
      parent_identity = ""
      p = self.parent_device
      if p is not None and p.backend_domain:
          p_info = p.backend_domain.devices[p.devclass][p.port_id]
          parent_identity = p_info.device_id
          if p.devclass == "usb":
              parent_identity = f"{parent_identity}"
      if self._interface_num:
          self_id = self._interface_num
      else:
          self_id = str(self._get_possible_partition_number())
      return f"{parent_identity}:{self_id}"
  ```
  ```python
  # qubes-core-admin/qubes/ext/block.py:595-611
  for assignment in reversed(sorted(assignments)):
      if assignment.required:
          # already attached
          continue
      for device in assignment.devices:
          ...
          if not assignment.matches(device):
  ```
  Neither `parent_device` nor `device_id` rejects self-references, tracks visited `port_id`s, or enforces a maximum parent depth (in real Qubes OS, a block parent chain is at most 2 hops: partition -> disk -> USB device). Moreover, `device_id` creates a brand-new `BlockDevice` via `p.backend_domain.devices[p.devclass][p.port_id]` on every recursion step (performing 2 synchronous QubesDB `list` calls + 1 `read` call per frame) until Python hits `RecursionError`.
  - In `utils.device_list_change` (`qubes/ext/utils.py:69-79`), the unhandled `RecursionError` aborts BEFORE `ext.devices_cache[vm.name] = current_devices`, wedging the backend VM's device cache so every subsequent `/qubes-block-devices` update re-triggers the crash and skips all auto-attach logic for that VM.
  - When a block device from the compromised backend is already attached to a victim VM, `DeviceCollection.detach` and `DeviceCollection.attach` both iterate `get_attached_devices()` -> `DeviceAssignment(dev, ...)` -> `dev.device_id`, preventing the user from detaching the malicious device (or attaching any other block device to that victim VM) through `qubesd`.
  - When a victim VM has a non-required `auto-attach` or `ask-to-attach` block assignment on the compromised backend, `on_domain_start` does not catch exceptions from `assignment.devices`/`matches`, causing `QubesVM.start` to kill the victim VM.
  - Even without a cycle, an acyclic chain of `N` entries (`d0 -> d1 -> ... -> dN`, e.g., `N=400`) forces `O(N^2)` synchronous QubesDB IPC calls inside dom0 `qubesd` per listing or watch event without hitting the recursion limit.
- **Preconditions under Qubes OS defaults & assumptions:**
  - Zero special preconditions for breaking `admin.vm.device.block.Available` on the attacker VM and triggering `RecursionError` in `admin.Events` / `_qdb_watch_reader` (any default Qubes desktop session has `qui-devices` / `qui-domains` subscribed to `admin.Events`, and every running VM has `/qubes-block-devices` watched).
  - Blocking `detach`/`attach` on a victim VM requires the attacker VM to currently have a block device attached to that victim VM (common with `sys-usb` -> `work`/`vault`).
  - Killing a starting victim VM requires the victim VM to have a non-required `auto-attach` or `ask-to-attach` block assignment referencing the attacker VM.
  - Unverified runtime assumption: exact behavior of `qui-devices` tray client when `Available` or `admin.Events` returns an unhandled exception / EOF from `qubesd` (not inspected in `r44` since desktop-linux-manager is not in this tree).
- **Decisive observation for verification:**
  In a unit test or isolated `qubesd` harness with an `admin.Events` subscriber attached, write `/qubes-block-devices/sda/parent = b"sda"`, `/qubes-block-devices/sda/desc = b"test"`, and `/qubes-block-devices = b""` in a mock/test backend VM's `untrusted_qdb`. Verify: (1) `BlockDevice.device_id` and `admin.vm.device.block.Available` raise `RecursionError`; (2) `on_qdb_change` raises `RecursionError` inside `device_list_change` and leaves `ext.devices_cache[vm.name]` unchanged; (3) with `sda` attached to a second VM, `front_vm.devices["block"].detach(port)` raises `RecursionError`; (4) with a non-required `auto-attach` assignment, `on_domain_start` raises `RecursionError` (causing `QubesVM.start` to invoke `kill()`). After a fix enforcing visited-set cycle detection and bounded parent depth (e.g., max depth 2), all four operations complete cleanly without `RecursionError`.
- **Duplicate check:**
  - Checked `/srv/lanes/qubeswave/history.tsv` and `/srv/lanes/qubeswave/ref/tracker/`: **NEW**. Not reported in any QSB, advisory, open issue, or PR (unrelated to `#1021` read-only required disks and `#1047` listing speed optimization).
- **Other tree (`r43`):**
  - **VULNERABLE (identical code)** at `r43/qubes-core-admin/qubes/ext/block.py:197-233` (`parent_device`), `266-283` (`device_id`), and `609-641` (`on_domain_start`).
- **Cross-repo variant check:**
  - `qubesidx.py similar r44:qubes-core-admin/qubes/ext/block.py:BlockDevice.device_id` and `BlockDevice.parent_device`, plus `qubesidx.py query --tree r44 "recursive parent device lookup untrusted qubesdb device_id"`:
    - `qubes-core-admin/qubes/ext/pci.py:PCIDevice.parent_device` (`267-274`) & `device_id` (`295-313`): clean (`parent_device` always returns `None`).
    - `qubes-app-linux-usb-proxy/qubesusbproxy/core3ext.py:USBDevice.parent_device` (`236-243`) & `device_id` (`393-408`): clean (`parent_device` always returns `None`).
    - `qubes-gui-daemon/qubesguidaemon/mic.py:MicDevice.device_id` (`49-54`): clean (returns constant `"dom0:mic::m000000"`).
    - `qubes-core-admin/qubes/device_protocol.py:DeviceInfo.parent_device` (`1104-1112`) & `device_id` (`1245-1263`): clean (base class stores plain attribute, no recursion).
    - Only `BlockDevice` implements recursive parent resolution.
- **Confidence:** `high` — the entire untrusted-QubesDB-to-`RecursionError` path is self-contained, deterministic, and verified line by line across `block.py`, `utils.py`, `devices.py`, `device_protocol.py`, `admin.py`, `api/__init__.py`, and `qubesvm.py`.

---

## LEAD Q44-G-0109-02 | qubes-core-admin/qubes/ext/block.py:401 | Unbounded parent_id length from untrusted QubesDB exceeds QDB_MAX_PATH (64) and raises unhandled qubesdb.Error in device_get

- **Trust boundary:** `guest -> dom0` and `USBVM -> dom0` (any compromised running qube attacking dom0 `qubesd`).
- **Exact call chain:**
  - Any access to `BlockDevice.parent_device` (reached via `BlockDevice.device_id`, `BlockDevice.manufacturer`, `BlockDevice.serialize`, `DeviceInfo.description`, `admin.Events` on `device-added:block`, `admin.vm.device.block.Available`, `DeviceCollection.detach`/`attach`, and `BlockDeviceExtension.on_domain_start`):
  - `qubes-core-admin/qubes/ext/block.py:215-231` (`BlockDevice.parent_device` reads `/qubes-block-devices/<port_id>/parent` up to `QDB_MAX_DATA = 3072` bytes and passes unbounded `parent_ident` to `self.backend_domain.devices[devclass][parent_ident]`)
  - `qubes-core-admin/qubes/devices.py:456-474` (`DeviceCollection.__getitem__` fires `device-get:block` or `device-get:usb`)
  - `qubes-core-admin/qubes/ext/block.py:436-444` (`on_device_get_block`) -> `qubes-core-admin/qubes/ext/block.py:389-408` (`BlockDeviceExtension.device_get`)
  - `qubes-core-qubesdb/python/qubesdb.c:157-189, 442-458` (`qdbpy_list` -> `qdb_list` -> `none(errno == ENOENT)`)
  - `qubes-core-qubesdb/client/qdb-client.c:363-372, 440-450` (`qdb_list` -> `verify_path` checks `strlen(path) >= QDB_MAX_PATH (64)` and returns `0` without setting `errno = ENOENT`).
- **Attacker-controlled input and vulnerable code:**
  A compromised qube writes `/qubes-block-devices/sda/desc = b"x"` and `/qubes-block-devices/sda/parent = b"a" * 50` (50 bytes, well within `QDB_MAX_DATA = 3072` bytes). `BlockDevice.parent_device` does not check `len(parent_ident)` or `name_re`, and `device_get` does not validate `port_id` before formatting the QubesDB path:
  ```python
  # qubes-core-admin/qubes/ext/block.py:223-239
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
  except KeyError:
      ...
  ```
  ```python
  # qubes-core-admin/qubes/ext/block.py:390-408
  @staticmethod
  def device_get(vm, port_id):
      if vm.untrusted_qdb is None:
          return None

      untrusted_qubes_device_attrs = vm.untrusted_qdb.list(
          "/qubes-block-devices/{}/".format(port_id)
      )
      if not untrusted_qubes_device_attrs:
          return None
      return BlockDevice(
          Port(backend_domain=vm, port_id=port_id, devclass="block")
      )
  ```
  When `len(port_id) >= 42`, `len("/qubes-block-devices/{}/".format(port_id)) >= 64 == QDB_MAX_PATH`. In `qdb-client.c:368, 449-450`, `verify_path()` returns `0` and `qdb_list()` returns `NULL` without setting `errno = ENOENT`. In `qubesdb.c:186, 442-458`, `none(errno == ENOENT)` executes `PyErr_SetFromErrno(qdb_error)`, raising `qubesdb.Error`. Neither `device_get` nor `parent_device` (which only catches `KeyError`) catches `qubesdb.Error`, producing the same dom0 `qubesd` failure modes as LEAD Q44-G-0109-01 (and additionally breaking `BlockDevice.manufacturer` even without calling `device_id`).
- **Preconditions under Qubes OS defaults & assumptions:**
  - Any compromised running qube can trigger this under default Qubes OS settings.
  - Note on `errno` sensitivity: `verify_path()` in `qdb-client.c:368` does not explicitly set `errno = EINVAL`; it leaves thread-local `errno` unchanged. Right before `device_get`, `parent_device:215` performed a successful `qdb_read()` of `.../parent`, so `errno` is not `ENOENT` unless a prior unrelated syscall happened to leave stale `ENOENT`. Live runtime verification should confirm `errno` is non-`ENOENT` (typically `0`, raising `qubesdb.Error: (0, 'Success')` or `EINVAL`/`EAGAIN`).
- **Decisive observation for verification:**
  In a test VM (or real `qubesdb.QubesDB` handle against a local `qubesdb-daemon`), write `/qubes-block-devices/sda/desc = b"x"` and `/qubes-block-devices/sda/parent = b"a" * 50`, then evaluate `BlockDeviceExtension.device_get(vm, "a" * 50)` and `BlockDevice(Port(vm, "sda", "block")).parent_device`. Observe `qubesdb.Error` raised before fix (and observe `device_get` rejecting `port_id` not matching `name_re` or exceeding safe length and returning `None` after fix).
- **Duplicate check:**
  - Checked `/srv/lanes/qubeswave/history.tsv` and `/srv/lanes/qubeswave/ref/tracker/`: **NEW** (no prior mention of `QDB_MAX_PATH` or overlong `parent` in `device_get` / `parent_device`).
- **Other tree (`r43`):**
  - **VULNERABLE (same missing validation)** at `r43/qubes-core-admin/qubes/ext/block.py:197-233` (`parent_device`) and `391-408` (`device_get`).
- **Cross-repo variant check:**
  - `qubesidx.py similar r44:qubes-core-admin/qubes/ext/block.py:BlockDeviceExtension.device_get` and `qubesidx.py query --tree r44 "untrusted_qdb list format port_id QubesDB path length"`:
    - **CONFIRMED SIBLING VARIANT:** `qubes-app-linux-usb-proxy/qubesusbproxy/core3ext.py:617-625` (`USBDeviceExtension.on_device_get_usb`) calls `vm.untrusted_qdb.list("/qubes-usb-devices/" + port_id.replace(".", "_"))` without checking `usb_device_re` or `QDB_MAX_PATH`, so `parent = b"a" * 45 + b":1.0"` from `BlockDevice.parent_device` (`devclass == "usb"`) triggers the exact same `>= 64` byte path `qubesdb.Error` there too!
    - `qubes-core-admin/qubes/ext/pci.py:on_device_get_pci` (`394-398`): clean (reads dom0 sysfs/libvirt cache, not QubesDB).
    - `qubes-gui-daemon/pulse/pacat-simple-vchan.c:is_rec_allowed_from_qdb` (`910-934`): clean (fixed constant QubesDB path).
- **Confidence:** `high` — both the Python caller (`block.py:230, 401`, `core3ext.py:622`) and the C library path-length rejection (`qdb-client.c:368, 449-450`, `qubesdb.c:186, 442-458`) are verified verbatim in source; only the stale-`errno == ENOENT` edge case needs live confirmation.

---

## LEAD Q44-G-0109-03 | qubes-core-admin/qubes/ext/block.py:277 | Unhandled KeyError in BlockDevice.device_id when untrusted parent contains ':' and usb extension is absent

- **Trust boundary:** `guest -> dom0` and `USBVM -> dom0` (any compromised running qube attacking dom0 `qubesd` on systems without `qubes-usb-proxy-dom0` installed).
- **Exact call chain:**
  - Same entry paths as LEAD Q44-G-0109-01 (`admin.Events` on `device-added:block`, `admin.vm.device.block.Available`, `DeviceCollection.detach`/`attach`, `BlockDeviceExtension.on_domain_start`):
  - `qubes-core-admin/qubes/ext/block.py:275` (`BlockDevice.device_id` reads `p = self.parent_device`)
  - `qubes-core-admin/qubes/ext/block.py:223-238` (`parent_device` parses `sep == ":"` -> `devclass = "usb"`, catches `KeyError` from `devices["usb"]`, stores `UnknownDevice(Port(self.backend_domain, parent_ident, devclass="usb"))`)
  - `qubes-core-admin/qubes/ext/block.py:277` (`device_id` evaluates `p.backend_domain.devices[p.devclass][p.port_id]` WITHOUT `try/except KeyError`)
  - `qubes-core-admin/qubes/devices.py:486-488` (`DeviceManager.__missing__`) -> `qubes-core-admin/qubes/devices.py:181-183` (`DeviceCollection.__init__`) -> `qubes-core-admin/qubes/utils.py:163-166` (`get_entry_point_one("qubes.devices", "usb")` raises `KeyError("usb")`).
- **Attacker-controlled input and vulnerable code:**
  A compromised qube writes `/qubes-block-devices/sda/desc = b"x"` and `/qubes-block-devices/sda/parent = b"1-1:1.0"`.
  ```python
  # qubes-core-admin/qubes/ext/block.py:229-238
  try:
      self._parent = self.backend_domain.devices[devclass][
          parent_ident
      ]
  except KeyError:
      self._parent = qubes.device_protocol.UnknownDevice(
          qubes.device_protocol.Port(
              self.backend_domain, parent_ident, devclass=devclass
          )
      )
  ```
  ```python
  # qubes-core-admin/qubes/ext/block.py:274-279
  parent_identity = ""
  p = self.parent_device
  if p is not None and p.backend_domain:
      p_info = p.backend_domain.devices[p.devclass][p.port_id]
      parent_identity = p_info.device_id
  ```
  `parent_device` explicitly anticipated `KeyError` when `devclass == "usb"` is not installed and returned `UnknownDevice(..., devclass="usb")`, but `device_id` immediately repeats `p.backend_domain.devices[p.devclass][p.port_id]` with no `KeyError` handler (despite `p` already being a `DeviceInfo`), crashing `qubesd` handlers with unhandled `KeyError: 'usb'`.
- **Preconditions under Qubes OS defaults & assumptions:**
  - Requires `qubes-usb-proxy-dom0` (entry point `qubes.devices:usb`) to be absent in dom0. Standard desktop Qubes OS installations ship `qubes-usb-proxy-dom0` by default, so this affects minimal / no-USB-proxy installations where `parent_device:233` was specifically written to handle missing `"usb"`.
- **Decisive observation for verification:**
  In a unit test where `"usb"` is not registered in `qubes.devices` entry points (matching the scenario guarded at `block.py:233`), populate `/qubes-block-devices/sda/parent = b"4-4.1:1.0"` and read `BlockDevice(Port(vm, "sda", "block")).device_id`. Observe unhandled `KeyError: 'usb'` before fix, and fallback to `p.device_id` (`"0000:0000::?******:1.0"`) after fix.
- **Duplicate check:**
  - Checked `/srv/lanes/qubeswave/history.tsv` and `/srv/lanes/qubeswave/ref/tracker/`: **NEW**.
- **Other tree (`r43`):**
  - **VULNERABLE (identical code)** at `r43/qubes-core-admin/qubes/ext/block.py:266-283`.
- **Cross-repo variant check:**
  - Checked via `qubesidx.py similar r44:qubes-core-admin/qubes/ext/block.py:BlockDevice.device_id`: `PCIDevice.device_id`, `USBDevice.device_id`, and `MicDevice.device_id` do not perform cross-devclass lookups (`parent_device` is `None`). Unique to `BlockDevice`.
- **Confidence:** `medium` — the crash is 100% certain in source when the `"usb"` entry point is absent, rated medium because default Qubes OS desktop installs include `qubes-usb-proxy-dom0`.

---

## LEAD Q44-G-0109-04 | qubes-core-admin/qubes/ext/block.py:356 | Unthrottled guest writes to /qubes-block-devices trigger O(VMs) synchronous libvirt XMLDesc() RPCs and O(N^2) QubesDB list scans in dom0 qubesd

- **Trust boundary:** `guest -> dom0` and `USBVM -> dom0` (any compromised running qube causing persistent CPU/event-loop DoS in dom0 `qubesd` and `qubesdb-daemon`, degrading management of all other qubes).
- **Exact call chain:**
  - `qubes-core-admin/qubes/ext/block.py:336-340` (`BlockDeviceExtension.on_domain_init_load` calls `vm.watch_qdb_path("/qubes-block-devices")` on every VM)
  - `qubes-core-admin/qubes/vm/__init__.py:650-669` (`LocalVM._qdb_watch_reader` synchronously fires `domain-qdb-change:/qubes-block-devices` on every guest write to `/qubes-block-devices`)
  - `qubes-core-admin/qubes/ext/block.py:356-365` (`BlockDeviceExtension.on_qdb_change`)
  - `qubes-core-admin/qubes/ext/block.py:367-387` (`BlockDeviceExtension.get_device_attachments` calls `vm.libvirt_domain.XMLDesc()` and `lxml.etree.fromstring()` for every running VM in dom0)
  - `qubes-core-admin/qubes/ext/block.py:410-434` (`BlockDeviceExtension.on_device_list_block` calls `vm.untrusted_qdb.list("/qubes-block-devices/")`, logs a warning per invalid key, and calls `device_get(vm, port_id)` -> another `vm.untrusted_qdb.list(...)` per valid key)
  - `qubes-core-qubesdb/daemon/db-cmds.c:618-659` (`handle_list` walks `qubesdb-daemon`'s entry linked list linearly on every `QDB_CMD_LIST`).
- **Attacker-controlled input and vulnerable code:**
  Any running qube can populate `N` keys under `/qubes-block-devices/<id>/d` (plus optional invalid key names) and write `/qubes-block-devices` in a loop.
  ```python
  # qubes-core-admin/qubes/ext/block.py:356-387
  @qubes.ext.handler("domain-qdb-change:/qubes-block-devices")
  def on_qdb_change(self, vm, event, path):
      device_attachments = self.get_device_attachments(vm)
      current_devices = dict(
          (dev.port_id, device_attachments.get(dev.port_id, None))
          for dev in self.on_device_list_block(vm, None)
      )
      utils.device_list_change(self, current_devices, vm, path, BlockDevice)

  @staticmethod
  def get_device_attachments(vm_):
      result = {}
      for vm in vm_.app.domains:
          if not vm.is_running() or isinstance(vm, RemoteVM):
              continue
          if vm.app.vmm.offline_mode:
              return result
          xml_desc = lxml.etree.fromstring(vm.libvirt_domain.XMLDesc())
          ...
  ```
  ```python
  # qubes-core-admin/qubes/ext/block.py:416-434
  untrusted_qubes_devices = vm.untrusted_qdb.list("/qubes-block-devices/")
  untrusted_idents = set(
      untrusted_path.split("/", 3)[2]
      for untrusted_path in untrusted_qubes_devices
  )
  for untrusted_ident in untrusted_idents:
      if not name_re.match(untrusted_ident):
          ...
          vm.log.warning(msg % vm.name)
          continue
      port_id = untrusted_ident
      device_info = self.device_get(vm, port_id)
      if device_info:
          yield device_info
  ```
  Because `qubesd` runs a single-threaded asyncio event loop and `_qdb_watch_reader` has no per-VM rate-limiting or coalescing:
  1. Every single guest write to `/qubes-block-devices` forces `qubesd` to execute synchronous blocking libvirt `XMLDesc()` RPCs and full `lxml` XML parses across ALL running VMs on the host.
  2. `on_device_list_block` already fetched all keys under `/qubes-block-devices/`, yet calls `device_get(vm, port_id)` (`untrusted_qdb.list(f"/qubes-block-devices/{port_id}/")`) for every single guest-controlled identifier, causing `N` synchronous QubesDB IPC round-trips in `qubesd` and `O(N^2)` linked-list scans in `qubesdb-daemon` (plus unbounded warning log volume for invalid key names).
  3. Combined with `utils.device_list_change`, toggling keys also floods all `admin.Events` subscribers (`qui-devices`, `qui-domains`, `qubes-manager`) in dom0/GuiVM.
- **Preconditions under Qubes OS defaults & assumptions:**
  - Zero special preconditions: any default running AppVM or DispVM can write `/qubes-block-devices/*` and `/qubes-block-devices` at will.
  - Real-world latency impact scales with the number of running VMs and the number of keys the guest writes (not benchmarked live here, as this is a source-only review).
- **Decisive observation for verification:**
  Measure dom0 `qubesd` event-loop latency (e.g., responsiveness of `qubesd` admin calls for unrelated VMs) while one unprivileged qube populates e.g. 500 keys `/qubes-block-devices/a001/d`..`a500/d` and writes `/qubes-block-devices` repeatedly, counting libvirt `XMLDesc()` and `qubesdb.list()` calls per guest notification before and after eliminating redundant `device_get` rescans, caching/scoping attachment lookups, and debouncing/rate-limiting `on_qdb_change`.
- **Duplicate check:**
  - Checked `/srv/lanes/qubeswave/history.tsv` and `/srv/lanes/qubeswave/ref/tracker/`: **NEW** as a guest-triggered `qubesd` DoS vector. Distinct from `QubesOS/qubes-core-admin#1047` (`ref/tracker/work/PERF-855-BEN`, draft perf PR for `Available` listing attachment lookup, which kept `get_device_attachments` parsing all running VMs' libvirt XML and did not address guest-driven `on_qdb_change` watch flooding or `on_device_list_block`'s redundant `device_get` QubesDB rescans) and distinct from `ADV:06-LOW-DOS-qmemman-freeze-and-qubesdb-dom0-memory-exhaustion` (which targeted `qubesdb-daemon` memory growth).
- **Other tree (`r43`):**
  - **VULNERABLE (identical pattern)** at `r43/qubes-core-admin/qubes/ext/block.py:357-388` (`on_qdb_change`, `get_device_attachments`) and `410-434` (`on_device_list_block`).
- **Cross-repo variant check:**
  - `qubesidx.py similar r44:qubes-core-admin/qubes/ext/block.py:BlockDeviceExtension.on_qdb_change` and `qubesidx.py query --tree r44 "domain-qdb-change XMLDesc libvirt all running domains watch"`:
    - `qubes-app-linux-usb-proxy/qubesusbproxy/core3ext.py:USBDeviceExtension.on_qdb_change` (`601-609`): also lacks watch debouncing/rate-limiting and reads `dev.attachment` (`untrusted_qdb.read`) per device (`O(N)` QubesDB reads), though it does NOT call libvirt `XMLDesc()` across all running VMs and `on_device_list_usb` does not issue redundant `qubesdb.list()` per device.
    - `qubes-core-admin/qubes/ext/r3compatibility.py:on_domain_qdb_create` (`44-61`): runs once on QubesDB creation, not guest-driven watch.
    - `qubes-core-admin/qubes/tools/qmemmand.py:XSWatcher.meminfo_changed` (`146-169`): XenStore watcher for `qmemman` (separate daemon, already audited in `ADV:06-LOW`).
- **Confidence:** `high` — the unbounded per-write `O(running_VMs)` synchronous libvirt `XMLDesc()` + `O(N^2)` `qubesdb.list()` amplification in `qubesd`'s single-threaded event loop is directly visible in source; exact wall-clock stall duration should be measured in a live multi-VM dom0 test.
