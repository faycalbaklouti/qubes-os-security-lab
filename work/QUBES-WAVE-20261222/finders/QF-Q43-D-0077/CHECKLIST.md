# Bug-Class Sweep Checklist — Chunk Q43-D-0077

Target file: `qubes-core-admin/qubes/vm/__init__.py:1-743` (`tree r43`, `class R43D`, 40 functions, 743 lines).

## a. C memory & integer safety
- **Checked:** Pure Python 3 module (`qubes/vm/__init__.py:1-743`), with C-extension boundaries invoked only via `lxml.etree` (`:334-352`, `:558-578`) and `qubesdb` Python C extension (`:612`, `:623`, `:632-633`, `:645-658`, backed by `qubes-core-qubesdb/python/qubesdb.c` and `client/qdb-client.c`). Checked integer parsing in `_setter_qid` (`:109-119`, bounded `0 <= value <= qubes.config.max_qid`) and `setter_label` (`:103-104`, `int(value.split("-", 1)[1])` raises unhandled `ValueError`/`KeyError` on malformed `"label-..."` strings, caught by `QubesDaemonProtocol.respond` in `qubes/api/__init__.py:399-408`).
- **Findings:** No memory corruption or integer overflow defects in this chunk. The unhandled `ValueError`/`KeyError` in `setter_label` (`:104`, cleaned up in `r44` to pass `value = int(...)` to `self.app.get_label`) only aborts the offending Admin API RPC call cleanly.

## b. Shared memory & double-fetch
- **Checked:** `LocalVM.watch_qdb_path` (`:600-612`), `LocalVM._qdb_watch_reader` (`:614-634`), and `LocalVM.start_qdb_watch` (`:636-658`), plus downstream QubesDB readers triggered by `domain-qdb-change:*` (`qubes/ext/block.py:356-434` and `qubes-app-linux-usb-proxy/qubesusbproxy/core3ext.py:629-676`).
- **Findings:** No shared-memory double-fetch bug inside `qubes/vm/__init__.py`. However, `LocalVM._qdb_watch_reader` (`:614-634`) reads guest-triggered watch notifications from the per-VM `qubesdb-daemon` Unix socket and synchronously fires `domain-qdb-change:*` handlers that perform repeated `vm.untrusted_qdb.list()` / `read()` calls against guest-writable QubesDB trees while the guest can keep mutating QubesDB concurrently. This feeds directly into **LEAD Q43-D-0077-01** (unbounded synchronous watch-flood DoS and `DisconnectedError` watch-teardown mishandling).

## c. Path, filename & filesystem safety
- **Checked:**
  - `validate_name` (`:44-95`): enforces `\A[a-zA-Z][a-zA-Z0-9_.-]*\Z`, length `<= 31`, and disallows leading `.`, `_`, `-`, digits, and `/`. Prevents `..` traversal or leading `-` filenames when `self.name` is interpolated into `dir_path` (`qubes/vm/qubesvm.py:1101`) or template paths (`LocalVM.create_config_file`, `:590-596`).
  - `LocalVM.create_config_file` (`:584-598`): passes `"libvirt/xen/by-name/{}.xml".format(self.name)` to Jinja2 `FileSystemLoader` (`qubes/app.py:1028-1037`), which also rejects path traversal (`../`).
  - `BaseVM.icon` (`:292-307`): concatenates trusted VM class prefix with `self.label.name` (validated via `admin.label.Create` / `qubes.Label`).
  - `LocalVM.load_extras` (`:503-508`): calls `is_pci_path(port_id)` and `sbdf_to_path(port_id)` (`qubes/utils.py:373,513`) only on `qubes.xml` entries owned by dom0.
- **Findings:** No path traversal or symlink/hardlink race in this chunk. Dots remain permitted inside VM names (`validate_name:79`), which is the previously documented dom0 startup bug when a dotted VM is assigned as GuiVM/AudioVM (`ADV:11-LOW`).

## d. Protocol framing & escaping
- **Checked:**
  - `BaseVM.__xml__` (`:333-353`) and `LocalVM.__xml__` (`:557-578`): use `lxml.etree.Element` / `.set()` / `.text` APIs exclusively (no string interpolation into XML; XML-invalid control bytes raise `ValueError` during `save()`, documented in `ADV:11-LOW`).
  - `LocalVM.create_config_file` (`:584-598`): uses `self.app.env` configured with `autoescape=True` and `undefined=jinja2.StrictUndefined` (`qubes/app.py:1028-1037`), preventing XML/Jinja2 injection (QSB-066 regression check passed).
  - `Tags.add` (`:178-186`) and `Tags.validate_tag` (`:197-201`): enforce `[A-Za-z0-9_-]` so no NUL/CR/LF/space/colon can enter tag names, `admin.vm.tag.List` (`\n`-delimited), or `admin.Events` (`\0`-delimited). However, both accept the empty string `""` (`all(...)` / `any(...)` over `""`).
  - `VMProperty.sanitize` (`:733-743`): enforces strict ASCII decoding and delegates non-empty strings to `validate_name`.
- **Findings:** `Tags.validate_tag` (`:197-201`) and `Tags.add` (`:178-186`) accept empty string `""` in `r43`, which produces an empty line in `admin.vm.tag.List`, `<tag name=""/>` in `qubes.xml`, and a `domain-tag-add:` event with an empty tag name (**LEAD Q43-D-0077-03**).

## e. Command & option injection (Shell/C/Python)
- **Checked:** Full scan of `qubes/vm/__init__.py:1-743` for `subprocess`, `os.system`, `eval`, `exec`, `pickle`, shell invocations, and `-`-prefixed option injection.
- **Findings:** No shell/subprocess/eval/exec calls exist in this file. `validate_name` (`:65-75`) forbids leading `-` in VM names. `Tags.add`/`Tags.validate_tag` (`:180`, `:199`) allow leading `-` in tags, which is safe in Python/API paths checked (`qrexec` prefixes `@tag:`, `qubes.xml` uses `name="..."`).

## f. Policy, authorization & state machine
- **Checked:**
  - `validate_name` (`:44-95`): disallows `"Domain-0"`, `"none"`, `"default"`, and `*-dm`, but in `r43` does **not** disallow `"Dom0"` (`r44` adds `"Dom0"` in commit `f6db1ba8cf85cdb680ba7bcf43f92b56d5065ae4`). Checked all policy/GUI/backup consumers (`qubes-core-qrexec/qrexec/policy/parser.py:239-244` `is_dom0`, `qubes-gui-daemon/gui-daemon/xside.c`, `qubes-core-admin/qubes/backup.py`): policy matching is strictly case-sensitive (`"dom0"` / `"@adminvm"`), so `"Dom0"` does not gain dom0 policy privileges, but a VM named `"Dom0"` created via paranoid backup restore (`85-admin-backup-restore.policy`) or delegated admin causes user-facing UI confusion (`[Dom0]` window titlebars / Qube Manager entries visually mimicking dom0) (**LEAD Q43-D-0077-02**).
  - `Tags` (`:122-201`): verified all mutable `set` methods; `symmetric_difference_update`, `intersection_update`, and `pop` raise `NotImplementedError`; `clear`, `discard`, `update`, `add`, `remove` all go through `add`/`remove` so `domain-tag-add:*`/`domain-tag-delete:*` fire and invalidate `SystemInfoCache` (`qubes/api/internal.py:45-46`). Note `difference_update` and in-place operators (`|=`, `-=`, `&=`, `^=`) are inherited from `set` without override, but grep across `r43/qubes-core-admin` confirmed zero callers use them on `.tags`.
  - Protected tags (`created-by-`, `guivm-`, `audiovm-`, `relayvm-`, and `backup-restore-*`): enforced in `qubes/ext/admin.py:48,80-90` rather than `Tags.add` (paranoid restore `backup-restore-mgmt` gap is already tracked in `ADV:02-MEDIUM` / `qubes-core-admin#1032`).
  - `BaseVM.on_property_pre_reset_label` (`:393-400`): blocks unsetting `label`.
  - `VMProperty.__set__` (`:695-731`): enforces `allow_none` and `isinstance(vm, self.vmclass)` before delegating to `qubes.property.__set__` (which runs setters and `property-pre-set:*` events). Checked `r43` vs `r44` addition of `validate_disposable_template` / `setter_disposable_template`: in `r43`, `default_dispvm`/`management_dispvm` lack that setter on `VMProperty`, but `DispVM.from_appvm`/`DispVM.start` (`qubes/vm/dispvm.py:996`) and `qrexec` (`parser.py:705`) still require `template_for_dispvms == True` before spawning a disposable (and pointing `default_dispvm` at an existing disposable template during paranoid restore was already closed as intended behavior in `qubes-issues#11414`, per `ADV:02-MEDIUM`).
  - `LocalVM.load_extras` (`:456-534`) & `LocalVM.get_provided_assignments` (`:536-555`): dom0 XML load and pre-delete dependency check; no stale authorization bypass found.
  - `LocalVM._qdb_watch_reader` (`:622-634`): in `r43`, `self.fire_event(...)` is inside the `try ... except qubesdb.DisconnectedError:` block, so a `DisconnectedError` raised from a handler (e.g. querying a separate `untrusted_qdb` connection during a transient stop/restart) tears down the VM's watch connection prematurely (`r44` narrows `try` to `read_watch()` only).
  - `LocalVM.start_qdb_watch` (`:643-658`): in `r43`, does not set `self._qdb_connection_watch = None` after `.close()` before calling `qubesdb.QubesDB(self.name)` (`r44` fixes this), and does not roll back `loop.add_reader` if `.watch(path)` raises; dom0-internal reliability edge case only.
- **Findings:** **LEAD Q43-D-0077-01**, **LEAD Q43-D-0077-02**, and **LEAD Q43-D-0077-03**.

## g. Network & firewall
- **Checked:** Inspected all 743 lines of `qubes/vm/__init__.py` for any networking, IP, routing, DNS, or firewall logic.
- **Findings:** Not directly implemented in `qubes/vm/__init__.py` (lives in `qubes/vm/mix/net.py` and `qubes/firewall.py`). `VMProperty` (`:661-743`) is used as the descriptor for `netvm`, but loop/provider checks are enforced in `_setter_netvm` (`qubes/vm/mix/net.py:70-86`) via `super().__set__`.

## h. Error paths & resource exhaustion
- **Checked:**
  - `LocalVM._qdb_watch_reader` (`:614-634`): **Major cross-boundary DoS / resource-exhaustion surface.** Any running untrusted qube (default config, zero user interaction) can write entries under `/qubes-block-devices/<id>/...` (or `/qubes-usb-devices/<id>/...`) and repeatedly write `/qubes-block-devices` (or `/qubes-usb-devices`) over its QubesDB vchan. Each write fires a watch packet to `qubesd`, invoking `_qdb_watch_reader` synchronously on `qubesd`'s single-threaded `asyncio` loop with **no rate limiting, debouncing, or watch coalescing**. Each callback executes `BlockDeviceExtension.on_qdb_change` (`qubes/ext/block.py:357-365`), which synchronously calls `libvirt_domain.XMLDesc()` + XML parsing for **every running VM**, calls `vm.untrusted_qdb.list("/qubes-block-devices/")` plus `N` additional `vm.untrusted_qdb.list("/qubes-block-devices/{port_id}/")` IPC round-trips (each doing an `O(N)` linked-list scan in `qubesdb-daemon` -> `O(N^2)` per watch event), and broadcasts `domain-qdb-change:*`, `device-list-change:block`, and `device-added`/`device-removed` events to all `admin.Events` subscribers (and triggers synchronous qrexec policy evaluation per event for any non-dom0 subscriber like a GuiVM). Simultaneously, `qubesdb-daemon` buffers unread watch headers into an unbounded `client->write_queue` (`qubes-core-qubesdb/daemon/db-cmds.c:345,364`). This can starve `qubesd` for all other qubes on the host (**LEAD Q43-D-0077-01**).
  - `LocalVM.close` (`:441-454`) vs `QubesVM.on_domain_stopped` (`qubes/vm/qubesvm.py:1651-1661`): watch connection cleanup on domain stop relies on EOF (`EPIPE` -> `DisconnectedError`) when `qubesdb-daemon` exits; if `read_watch()` fails with a non-`EPIPE` error (`qubesdb.Error`), `_qdb_watch_reader` does not remove the reader FD.
  - `LocalVM.start_qdb_watch` (`:643-658`): stale closed handle left on `self._qdb_connection_watch` if `qubesdb.QubesDB(self.name)` raises (`r44` fixes by setting `None` after `.close()`).
  - `BaseVM.init_log` (`:329-331`): each unique VM name registers a permanent entry in stdlib `logging.Logger.manager.loggerDict`, but VM creation requires Admin API permission.
- **Findings:** **LEAD Q43-D-0077-01** (`LocalVM._qdb_watch_reader` synchronous watch-flood DoS and `DisconnectedError` handling).

## i. Historical QSB & duplicate check
- **Checked:** Searched `/srv/lanes/qubeswave/history.tsv` and `/srv/lanes/qubeswave/ref/tracker/` for `qubes/vm/__init__.py`, `validate_name`, `validate_tag`, `setter_label`, `Dom0`, `Domain-0`, `_qdb_watch_reader`, `start_qdb_watch`, `watch_qdb_path`, `VMProperty`, `qubes-block-devices`, `qubes-usb-devices`, and `qubes-core-admin` QSBs.
- **Historical QSBs reviewed:**
  - `QSB-038` (qube name handling / qrexec policy bypass): `validate_name` (`:44-95`) and `decode_vm` enforce strict ASCII syntax; `Dom0` is still permitted in `r43` (fixed in `r44`).
  - `QSB-066` (XML injection through libvirt domain configuration): `LocalVM.create_config_file` (`:584-598`) uses Jinja2 `autoescape=True` and `StrictUndefined` (`qubes/app.py:1028-1037`), complete.
  - `ADV:02-MEDIUM` (`qubes-issues#11358`, `qubes-core-admin#1032`, `qubes-core-admin#1010`): paranoid backup restore leaving `backup-restore-mgmt` tag — rooted in `qubes/ext/admin.py`, already tracked.
  - `ADV:06-LOW` (`qubes-core-qubesdb#88`): covers QubesDB **memory exhaustion** in `qubesdb-daemon` via unbounded entries and `qmemman` 310-digit float overflow, but does **not** report the `LocalVM._qdb_watch_reader` synchronous `qubesd` event-loop starvation / `O(N^2)` device-watch amplification path (**LEAD Q43-D-0077-01** is new).
  - `ADV:11-LOW`: covers dotted VM names breaking `qubesd` reload when used as GuiVM/AudioVM (`qubes/vm/__init__.py:79` vs `Tags.add:180`), XML control characters in `property.sanitize`, and `BlockDevice.parent_device` self-parent recursion — already tracked.
  - Upstream `r44` commits (`qubes-core-admin` `main`, not yet backported to `r43`):
    - `f6db1ba8cf85cdb680ba7bcf43f92b56d5065ae4`: `"A vm should not be named 'Dom0'"` (`validate_name`).
    - `4eb433c1e908e4ba717351d078defdabf306aff8`: `"Prohibit empty tags and labels"` (`Tags.validate_tag` rejecting `""` with `QubesInvalidTagError`).
    - `_qdb_watch_reader` narrowed `try` block and `start_qdb_watch` setting `self._qdb_connection_watch = None` after `.close()`.
