# Bug-Class Sweep Checklist: Q43-D-0058 (`qubes-core-admin/qubes/ext/block.py:1-715`, tree `r43`)

## a. C memory & integer safety
- **Scope**: Pure Python 3 module (`block.py:1-715`); no native buffers, pointer arithmetic, or `ctypes`.
- **Checked sites**:
  - `BlockDevice.size` (`block.py:144-163`): `untrusted_size` is `bytes` from QubesDB; `bytes.isdigit()` accepts ASCII `0-9` only, and `len(untrusted_size) > 20` caps digits before `int(untrusted_size)` (`block.py:156`). Note: 20 digits can exceed `UINT64_MAX`, but `_size` is kept as Python `int` and serialized as ASCII string (`block.py:176`); no C `uint64_t` consumer in dom0.
  - `BlockDevice._get_possible_partition_number` (`block.py:284-292`): linear `re.findall(r"\d+$", self.port_id)` + `int(numbers[-1])`. Safe for `name_re`-validated `port_id`s (<=12 chars); overlong `port_id`s passed directly to `device_get` fail earlier at QubesDB `QDB_MAX_PATH=64` (see section h).
  - C boundary in `qubes-core-qubesdb`: `QDB_MAX_PATH = 64` (`qubes-core-qubesdb/include/qubesdb.h:94`) enforced by `verify_path` (`client/qdb-client.c:368`), causing `device_get` (`block.py:400`) to raise `qubesdb.Error` on unvalidated `port_id` >= 42 chars (`LEAD Q43-D-0058-02`).

## b. Shared memory & double-fetch (TOCTOU)
- **Checked sites**:
  - `BlockDevice.parent_device` (`block.py:208`) and `BlockDevice.device_id` (`block.py:271-274`): `device_id` discards the `BlockDevice` already resolved by `parent_device` and re-fetches `p.backend_domain.devices[p.devclass][p.port_id]`, creating a fresh `BlockDevice` on every recursive hop and re-reading `untrusted_qdb` repeatedly (`LEAD Q43-D-0058-01`).
  - `BlockDevice._load_lazily_name_and_serial` (`block.py:95-116`): if `label[1:-1]` is empty, `self._name` stays `None`, so repeated `.name` accesses re-read `untrusted_qdb` and overwrite `self._serial`. No security boundary impact (same backend already controls both keys).
  - `BlockDeviceExtension.attach_and_notify` (`block.py:644-654`): `device = assignment.device` is captured before `await utils.confirm_device_attachment(...)`, while `device.mode` is read lazily afterward in `pre_attachment_internal` (`block.py:568-571`). A compromised backend VM already controls block I/O it serves, so backend-side mode toggling does not escalate privilege against dom0.

## c. Path, filename & filesystem safety
- **Checked sites**:
  - `name_re` (`block.py:42`, `\A[a-z0-9-]{1,12}\Z`) vs unused `device_re` (`block.py:43`, `\A[a-z0-9/-]{1,64}\Z`), `desc_re` (`block.py:45`), `mode_re` (`block.py:46`).
  - `BlockDeviceExtension.on_device_list_block` (`block.py:415-432`): extracts segment `[2]` from `/qubes-block-devices/` paths and strictly enforces `name_re` before calling `device_get`.
  - `BlockDeviceExtension.device_get` (`block.py:390-407`): **missing `port_id` validation** before `"/qubes-block-devices/{}/".format(port_id)`. Because QubesDB is a flat prefix store (not a filesystem), `..` does not traverse QubesDB, and `_sanitize` replaces `/` with `_` in `parent_device` (`block.py:214`), but `len(port_id) >= 42` exceeds `QDB_MAX_PATH` (64) and raises unhandled `qubesdb.Error` (`LEAD Q43-D-0058-02`).
  - `BlockDevice.device_node` (`block.py:182-185`): `"/dev/" + self.port_id.replace("_", "/")`. For non-dom0 backends, libvirt/Xen opens the path inside the backend VM (`<backenddomain>`), not dom0. For `dom0` backend, QubesDB `/qubes-block-devices/` entries are populated only by dom0 udev, and `device_get` requires the key to exist.
  - `_try_get_block_device_info` (`block.py:323-329`) and `on_device_list_attached` (`block.py:490-495`): `/` -> `_` mapping is lossy for device names containing literal `_` (functional ambiguity, not cross-boundary exploit).

## d. Protocol framing & escaping
- **Checked sites**:
  - `BlockDevice._load_lazily_name_and_serial` (`block.py:103-114`): sanitizes `untrusted_desc` with `string.ascii_letters + string.digits + "()+,-.:=_/ "`, explicitly permitting `=`. When `serial` or `name` ends with `=`, `DeviceInfo.serialize()` (`device_protocol.py:1122-1128`) emits `serial='...='` / `name='...='`, which contains the `='` delimiter split on by `DeviceSerializer.unpack_properties()` (`device_protocol.py:116-126`), overriding serialized properties such as `device_id` (`LEAD Q43-D-0058-03`).
  - `BlockDevice._sanitize` (`block.py:294-306`): decodes strictly ASCII (`errors="ignore"`) and replaces chars outside `safe_chars` with `_`. Strips NUL, CR, LF, quotes, and XML angle brackets.
  - `BlockDeviceExtension.on_device_pre_attached_block` (`block.py:526-530`) and `on_device_pre_detached_block` (`block.py:710-714`): renders `templates/libvirt/devices/block.xml` using `vm.app.env` (`jinja2.Environment(..., autoescape=True)` at `qubes/app.py:1036`), neutralizing XML injection even though `pre_attachment_internal` (`block.py:548`) only checks `frontend-dev` starts with `xvd` or `sd`.
  - `QubesAPIServer.send_event` (`qubes/api/__init__.py:455`): serializes `device-added:block` with `str(device)` -> `BlockDevice.device_id` (`block.py:265`), which contains only ASCII from `DEVICE_ID_SAFE_CHARS` (no NUL/non-ASCII), but triggers `LEAD Q43-D-0058-01` and `LEAD Q43-D-0058-02` synchronously inside `on_qdb_change`.

## e. Command & option injection (Shell/C/Python)
- **Checked sites**:
  - No `subprocess`, `os.system`, `popen`, `eval`, `exec`, or `shell=True` calls in `block.py:1-715`.
  - `templates/libvirt/devices/block.xml:20-23` specifies `<script path="/etc/xen/scripts/qubes-block" />`, invoked by Xen/libvirt in the backend domain with XML-escaped `device.device_node`.
  - `pre_attachment_internal` (`block.py:546-566`): strict option-key allowlist (`frontend-dev`, `read-only`, `devtype`); rejects unknown keys with `QubesValueError`. `devtype` restricted to `("disk", "cdrom")`; `read-only` normalized to `"yes"`/`"no"`.

## f. Policy, authorization & state machine
- **Checked sites**:
  - Cross-backend auto-attach isolation: `DeviceAssignment.matches` (`device_protocol.py:1555`) requires `self.backend_domain == device.backend_domain` and `DeviceAssignment.devices` (`device_protocol.py:1391`) returns `[]` if `backend_domain` is `None`. An untrusted AppVM cannot spoof a `device_id` to match an assignment bound to `dom0` or `sys-usb`.
  - `BlockDeviceExtension.ensure_detach` (`block.py:678-685`): called from `utils.device_list_change` (`ext/utils.py:55`) with `Port(backend_domain=vm, ...)`, and `on_device_pre_detached_block` (`block.py:706`) checks exact `attached_device.port == port` (matching backend, port_id, devclass). A backend can detach only its own devices.
  - `BlockDeviceExtension.attach_and_notify` (`block.py:645-651`): `ask-to-attach` requires `allowed.strip() == vm.name`.
  - **Known functional/policy gap (tracked upstream)**: `on_domain_start` (`block.py:614`) skips `assignment.required`, and `templates/libvirt/xen.xml:163-167` includes `block.xml` directly without calling `pre_attachment_internal` (`block.py:568-571`), so `device.mode == "r"` is not enforced as `<readonly />` for required block devices unless explicitly set in `options` (already submitted as `QubesOS/qubes-core-admin#1021`, `bug:low`).
  - **Non-security state bugs noted**:
    - `on_domain_start` (`block.py:631`) uses `assignment.clone(device=device)`, which shares the mutable `assignment.options` dict reference (`device_protocol.py:1325`); `pre_attachment_internal` (`block.py:569,604`) mutates `options` in place, colliding `frontend-dev`/`read-only` across multi-device wildcard assignments.
    - `pre_attachment_internal` (`block.py:548`) does not reject `SYSTEM_DISKS` (`xvda`..`xvdd`), while `on_device_list_attached` (`block.py:466`) hides them (admin-only option input).
    - `pre_attachment_internal` (`block.py:573-585`) returns `None` instead of raising on halted VM / non-`BlockDevice`, letting `on_device_pre_attached_block` (`block.py:526`) proceed to `attachDevice`.

## g. Network & firewall
- **Scope**: Not applicable. `qubes/ext/block.py` handles Xen block device QubesDB/libvirt lifecycle only; contains no network interfaces, firewall rules, conntrack, or DNS/proxy logic.

## h. Error paths & resource exhaustion
- **Checked sites**:
  - `BlockDevice.device_id` (`block.py:265-282`) + `BlockDevice.parent_device` (`block.py:196-232`): cyclic `/qubes-block-devices/<id>/parent` triggers unbounded recursion (`RecursionError`) and ~2,000–2,900 synchronous QubesDB IPC calls inside dom0 `qubesd`'s single-threaded event loop, aborting `on_qdb_change` before `devices_cache` updates, breaking `admin.vm.device.block.Available`, and killing starting VMs with block assignments via `on_domain_start` -> `QubesVM.start()` (`qubesvm.py:1578-1595`) (`LEAD Q43-D-0058-01`).
  - `BlockDeviceExtension.device_get` (`block.py:400`) + `BlockDevice.parent_device` (`block.py:222`): untrusted `/parent` with `len(parent_ident) >= 42` (`block`) or `>= 45` (`usb`, via `qubesusbproxy/core3ext.py:672`) exceeds `QDB_MAX_PATH = 64` and raises unhandled `qubesdb.Error`, producing the same dom0 `qubesd` event/listing/VM-start DoS in a single lookup (`LEAD Q43-D-0058-02`).
  - `BlockDevice.attachment` (`block.py:234-247`): invoked once per device by `DeviceInfo.serialize()` (`device_protocol.py:1130`) during `admin.vm.device.block.Available` (`api/admin.py:1433`). An untrusted guest writing `N` valid `/qubes-block-devices/<id>/desc` keys forces `N * M` synchronous blocking libvirt `XMLDesc()` calls + XML parses in dom0 `qubesd` (`LEAD Q43-D-0058-04`).
  - `BlockDeviceExtension.on_qdb_change` (`block.py:356-365`): unthrottled guest writes to `/qubes-block-devices` synchronously run `get_device_attachments(vm)` (`M` libvirt `XMLDesc()` calls across all running VMs) plus `1 + N` QubesDB `list()` calls on `qubesd`'s main loop, and `on_device_list_block` (`block.py:426`) emits one warning log per invalid key (`LEAD Q43-D-0058-05`).
  - **Non-security partial-state error paths noted**:
    - `pre_attachment_internal` (`block.py:601`) and `on_device_pre_detached_block` (`block.py:707`) update `self.devices_cache` before `vm.libvirt_domain.attachDevice` / `detachDevice` succeeds, leaving stale cache state on `libvirtError`.
    - `on_domain_shutdown` (`block.py:668-676`) does not catch exceptions from `detach_and_notify`, so one failing detach skips remaining frontends, cache clearing (`block.py:673`), and `utils.detach_attached_devices_on_shutdown` (`block.py:676`).
    - `on_domain_start` (`block.py:639`) `await asyncio.wait(in_progress)` does not retrieve exceptions from scheduled `attach_and_notify` tasks.

## i. Historical QSB & duplicate check
- **Checked sources**: `/srv/lanes/qubeswave/history.tsv` and `/srv/lanes/qubeswave/ref/tracker/`.
- **Findings**:
  - `QSB-066` (XML injection in libvirt templates): verified mitigated here — `qubes/app.py:1036` enables `autoescape=True` for `templates/libvirt/devices/block.xml`.
  - `ADV:11-LOW-dom0-qubesd-startup-and-save-failures` / `ref/tracker/audit/phase1/core-admin.md` (`M4`): **duplicate** of `LEAD Q43-D-0058-01` (recorded in tracker with unsent patch `patches/qubes-core-admin.patch`; never submitted upstream; unfixed in `r43` and `r44`).
  - `ref/tracker/audit/phase1/core-admin.md` (`L5`): **duplicate** of `LEAD Q43-D-0058-03` (recorded in phase-1 notes only; not in any advisory or submitted PR; unfixed in `r43` and `r44`).
  - `QubesOS/qubes-core-admin#1047` (`[open/perf:low] Speed up PCI and block device listings`): **partial overlap** with `LEAD Q43-D-0058-04` (framed as perf; unfixed in `r43` and `r44`).
  - `QubesOS/qubes-core-admin#1021` (`[open/bug:low] Honor backend read-only mode for required block devices`): covers the `on_domain_start:614` / `xen.xml:163` required-device `mode='r'` omission.
  - `QubesOS/qubes-issues#11420` (Windows `xenvbd.sys`) and `#11434` (Linux `xen-blkfront`): guest kernel driver bugs unrelated to `qubes/ext/block.py`.
  - `LEAD Q43-D-0058-02` (`QDB_MAX_PATH` unhandled `qubesdb.Error` in `device_get` / `parent_device`, including both `block` and `usb` branches) and `LEAD Q43-D-0058-05` (unthrottled `on_qdb_change` full-domain `XMLDesc()` storm) are **NEW** (no match in `history.tsv` or `ref/tracker/`).
