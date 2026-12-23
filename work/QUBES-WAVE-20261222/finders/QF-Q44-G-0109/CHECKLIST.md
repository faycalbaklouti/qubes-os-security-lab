# Whole-Chunk Security Sweep Checklist — Q44-G-0109

Target: `r44` `qubes-core-admin/qubes/ext/block.py:1-697` (34 functions, 697 lines)
Comparison tree: `r43` `qubes-core-admin/qubes/ext/block.py:1-715`

## a. C memory & integer safety

- Python implementation (`block.py`) interacting with C extensions `qubesdb` (`qubes-core-qubesdb/python/qubesdb.c`, `client/qdb-client.c`), `lxml.etree`, and `libvirt`.
- `BlockDevice.size` (`block.py:152-171`): reads `bytes` from `untrusted_qdb` and validates `untrusted_size.isdigit()` (ASCII `0-9` only for `bytes`) and `len(untrusted_size) <= 20` before `int()`. A 20-digit value can exceed `2**64 - 1`, which Python `int` handles safely and `BlockDevice.serialize` (`block.py:182-187`) encodes as an ASCII string. Clean.
- `BlockDevice._get_possible_partition_number` (`block.py:289-297`): anchored linear regex `r"\d+$"` followed by `int()`. Because QubesDB values are capped at `QDB_MAX_DATA = 3072` (`qubes-core-qubesdb/include/qubesdb.h:93`), digit length cannot exceed Python's 4300-digit `int` conversion limit. Clean.
- C boundary `QDB_MAX_PATH` (64 bytes, `qubes-core-qubesdb/include/qubesdb.h:94`, `client/qdb-client.c:368`): **FINDING (`LEAD Q44-G-0109-02`)** — `BlockDevice.parent_device` (`block.py:215-231`) passes an unbounded `parent_ident` (up to 3072 bytes) from `untrusted_qdb` into `BlockDeviceExtension.device_get` (`block.py:401`), which builds `"/qubes-block-devices/{}/".format(port_id)`. Any `parent_ident` of length >= 42 yields a path >= 64 bytes, causing `qdb_list()` (`qdb-client.c:449-450`) to fail `verify_path()` and return `NULL` without setting `errno = ENOENT`, raising unhandled `qubesdb.Error` in `qdbpy_list()` (`qubesdb.c:186, 442-458`). Same occurs for `devclass == "usb"` at length >= 45 in `qubes-app-linux-usb-proxy/qubesusbproxy/core3ext.py:622`.

## b. Shared memory & double-fetch / TOCTOU

- `BlockDevice.parent_device` (`block.py:204-240`) and `BlockDevice.device_id` (`block.py:270-287`): **FINDING (`LEAD Q44-G-0109-01`, `LEAD Q44-G-0109-03`)** — `parent_device` reads `/qubes-block-devices/<port_id>/parent`, resolves `self._parent = self.backend_domain.devices[devclass][parent_ident]`, and `device_id` immediately performs a second lookup `p_info = p.backend_domain.devices[p.devclass][p.port_id]` (creating fresh `BlockDevice` objects on every step without cycle tracking, depth cap, or `KeyError` handling).
- `BlockDevice._load_lazily_name_and_serial` (`block.py:103-124`): if `label` lacks `(...)`, `self._name` remains `None` and re-reads QubesDB on subsequent `.name` reads (overwriting `self._serial`). Minor consistency quirk; no security impact.
- `BlockDeviceExtension.attach_and_notify` (`block.py:624-639`): resolves `device = assignment.device` before `await utils.confirm_device_attachment(...)` (interactive GUI confirmation) and does not re-check `device.device_id` after confirmation. A compromised backend already controls `/dev/<port>` after attachment, so this is only a defense-in-depth note for physical USB swap during the prompt.
- `BlockDeviceExtension.on_domain_shutdown` (`block.py:650-655`): iterates `self.devices_cache[vm.name].items()` across `await self.detach_and_notify(...)`. Concurrent key insertion into `self.devices_cache[vm.name]` during the `await` could raise `RuntimeError` during iteration (low-risk race on a shutting-down domain).
- `required` block device `mode` check: `templates/libvirt/xen.xml:165-169` renders `libvirt/devices/block.xml` directly without calling `pre_attachment_internal`, skipping `device.mode == "r"` enforcement (already tracked in `QubesOS/qubes-core-admin#1021`).

## c. Path, filename & filesystem safety

- `BlockDevice.device_node` (`block.py:190-193`): returns `"/dev/" + self.port_id.replace("_", "/")`.
- `BlockDeviceExtension.on_device_list_block` (`block.py:421`): enforces `name_re = re.compile(r"\A[a-z0-9-]{1,12}\Z")` (`block.py:41`), excluding `.`, `/`, `_`, and `..` from listed devices.
- `BlockDeviceExtension.device_get` (`block.py:389-408`): does NOT check `name_re` or `device_re` on `port_id`. For `dom0` backend, `dom0.untrusted_qdb.list(...)` only matches keys already present in `dom0`'s QubesDB (not guest-writable); for a compromised guest backend, `backenddomain` is that guest itself. However, missing `port_id` length/format validation in `device_get` IS directly reachable from `parent_device` and causes **LEAD Q44-G-0109-02** (`QDB_MAX_PATH` crash).
- Unused regex constants `device_re` (`block.py:42`), `desc_re` (`block.py:44`), and `mode_re` (`block.py:45`) are dead code.

## d. Protocol framing & escaping

- `BlockDevice._sanitize` (`block.py:299-311`): decodes ASCII with `errors="ignore"` and replaces any character outside `safe_chars` with `"_"`.
- `BlockDevice._load_lazily_name_and_serial` (`block.py:111-113`): allowlists `ascii_letters + digits + "()+,-.:=_/ "`. Excludes `'`, `"`, `\`, `<`, `>`, `&`, NUL, CR, LF, and control characters, preventing delimiter injection in `DeviceSerializer.unpack_properties` (`device_protocol.py:107-120`), Pango markup injection in `device-agent.GUI` (`utils.py:241`), and NUL-delimited event framing corruption in `qubes/api/__init__.py:573`. Clean.
- `BlockDevice.parent_device` (`block.py:223-226`): uses `DEVICE_ID_SAFE_CHARS` (`a-zA-Z0-9-_.:`). Because `:` is in `DEVICE_ID_SAFE_CHARS`, `interface_num` after `partition(":")` can contain arbitrary colons appended into `device_id` (`block.py:287`), but `DeviceAssignment.matches` (`device_protocol.py:1525`) pins `backend_domain` so one backend VM cannot match another VM's assignment.
- Libvirt XML rendering (`block.py:509, 693` -> `templates/libvirt/devices/block.xml`): `qubes/app.py:1394` sets `autoescape=True` on `self.env` (`jinja2.Environment`), escaping XML metacharacters in `device.device_node`, `options['frontend-dev']`, `options['devtype']`, and `device.backend_domain.name`. Clean against QSB-066-style XML injection.

## e. Command & option injection (Shell/C/Python)

- No `subprocess`, `os.system`, `popen`, `eval`, or `exec` calls exist in `qubes/ext/block.py`.
- `BlockDeviceExtension.pre_attachment_internal` (`block.py:528-541`): allowlists option names to `frontend-dev`, `read-only`, and `devtype`; normalizes `read-only` via `qubes.property.bool`; allowlists `devtype` to `("disk", "cdrom")`.
- `frontend-dev` (`block.py:530`): weak prefix-only check (`startswith("xvd")` or `startswith("sd")`), but options come only from `admin.vm.device.block.Attach` / `Assign` (default policy `include/admin-local-rwx` restricts to dom0), Jinja2 autoescapes `<target dev="...">`, and libvirt validates target disk names. Clean under default trust boundaries.

## f. Policy, authorization & state machine

- `BlockDeviceExtension.pre_attachment_internal` (`block.py:518-586`): enforces `device.mode == "r"` read-only constraint (`543-548`), double-attach check (`568-573`), and backend running check (`575-579`).
  - Minor state-machine / reliability issues (no cross-boundary authorization bypass):
    - Mutates `self.devices_cache[backend][port_id] = vm` (`block.py:581`) before `libvirt_domain.attachDevice` (`block.py:508`), and clears it in `on_device_pre_detached_block` (`block.py:690`) before `detachDevice` (`block.py:692`), leaving stale cache if libvirt fails.
    - Mutates caller `options` dict in place (`block.py:534, 544, 584`); `DeviceAssignment.clone` (`device_protocol.py:1330`) shares the dict reference, so auto-attach writes `read-only`/`frontend-dev` back into the persistent assignment object.
    - Returns `None` instead of raising on `not vm.is_running()` (`block.py:550-559`) or `not isinstance(device, BlockDevice)` (`block.py:561-566`), allowing `on_device_pre_attached_block` (`block.py:508`) to proceed to `attachDevice`.
    - `on_device_list_attached` (`block.py:451-465`) skips `SYSTEM_DISKS` (`xvda-c`, plus `xvdd` when `vm.kernel` set); `xen.xml:150` uses `xvde` for `private-changes` if configured.
- `utils.device_list_change` (`qubes/ext/utils.py:66-79`) combined with `BlockDevice.device_id` (`block.py:270-287`) and `BlockDeviceExtension.device_get` (`block.py:401`): **FINDING (`LEAD Q44-G-0109-01`, `02`, `03`)** — an exception during `vm.fire_event("device-added:block", device=device)` (triggered by `admin.Events` stringifying `BlockDevice`) aborts `device_list_change` BEFORE `ext.devices_cache[vm.name] = current_devices` (`utils.py:79`), leaving `devices_cache` permanently stale and blocking auto-attach handling for that backend VM.
- `DeviceCollection.detach` (`qubes/devices.py:354-380`) and `DeviceCollection.attach` (`qubes/devices.py:231`) call `get_attached_devices()` (`devices.py:406-423`), which invokes `DeviceAssignment(dev, ...)` -> `dev.device_id`. A compromised backend that sets a cyclic or >=42-byte `parent` on an already-attached device breaks detaching that device (and attaching/detaching any other block device on the same victim VM).

## g. Network & firewall

- Not applicable: `qubes/ext/block.py` handles Xen/libvirt block device discovery, assignment, and attachment only; it touches no network interfaces, routing, firewall rules, DNS, or proxies.

## h. Error paths & resource exhaustion

- **FINDING (`LEAD Q44-G-0109-01`)**: Unbounded recursion (`RecursionError`) in `BlockDevice.device_id` (`block.py:270-287`) via cyclic `/qubes-block-devices/<id>/parent` in `untrusted_qdb` (plus `O(N^2)` QubesDB IPC amplification via long acyclic chains), crashing `admin.Events` inside `_qdb_watch_reader`, breaking `Available`/`Attached`/`Attach`/`Detach`, and killing starting victim VMs with non-required block assignments via unhandled exception in `on_domain_start` (`block.py:590-622` -> `qubesvm.py:1727-1738`).
- **FINDING (`LEAD Q44-G-0109-02`)**: Unhandled `qubesdb.Error` in `BlockDeviceExtension.device_get` (`block.py:401`) when `BlockDevice.parent_device` (`block.py:230`) supplies a `parent_ident` of >= 42 bytes (`>= QDB_MAX_PATH`).
- **FINDING (`LEAD Q44-G-0109-03`)**: Unhandled `KeyError: 'usb'` in `BlockDevice.device_id` (`block.py:277`) when `parent` contains `:` and `qubes-usb-proxy-dom0` is not installed, even though `parent_device` (`block.py:233`) explicitly caught `KeyError`.
- **FINDING (`LEAD Q44-G-0109-04`)**: Unthrottled guest-triggered `BlockDeviceExtension.on_qdb_change` (`block.py:356-365`) runs `get_device_attachments` (`block.py:367-387`) doing synchronous `vm.libvirt_domain.XMLDesc()` + `lxml` parse for every running VM in dom0, plus `on_device_list_block` (`block.py:410-434`) doing `O(N)` redundant synchronous `qubesdb.list()` calls (each `O(N)` in `qubesdb-daemon`'s linked list, `db-cmds.c:639-652`) and unbounded warning log lines (`block.py:426`) inside `qubesd`'s single-threaded asyncio event loop.
- Minor non-security error paths noted: `on_domain_shutdown` (`block.py:650-655`) has no `try/except` around `detach_and_notify`; `find_unused_frontend` (`block.py:501`) returns `None` when frontends are exhausted; `_try_get_block_device_info` (`block.py:324`) assumes `source/@dev` is present on block disks in libvirt XML.

## i. Historical QSB & duplicate check

- Checked `/srv/lanes/qubeswave/history.tsv` (636 entries) and `/srv/lanes/qubeswave/ref/tracker/`:
  - `QSB-066` (libvirt XML injection): mitigated by `jinja2.Environment(..., autoescape=True)` in `qubes/app.py:1394`.
  - `QubesOS/qubes-core-admin#1021` (open PR: "Honor backend read-only mode for required block devices"): covers `xen.xml` bypassing `pre_attachment_internal` for `required` block devices; not re-reported.
  - `QubesOS/qubes-core-admin#1047` (draft PR: "Speed up PCI and block device listings" / `ref/tracker/work/PERF-855-BEN`): optimizes `BlockDevice.attachment` during listings; does NOT address `on_qdb_change` guest watch flooding, `on_device_list_block` redundant `device_get` rescans, or `device_id`/`parent_device` crashes.
  - `ADV:06-LOW-DOS-qmemman-freeze-and-qubesdb-dom0-memory-exhaustion`: covers `qubesdb-daemon` memory caps, distinct from `qubesd` recursion / `QDB_MAX_PATH` / libvirt `XMLDesc` amplification in `block.py`.
  - `QubesOS/qubes-issues#11420` and `#11434`: unrelated Windows/Linux PV block driver bugs.
  - All 4 leads (`LEAD Q44-G-0109-01` through `LEAD Q44-G-0109-04`) are new and also present in `r43`.
