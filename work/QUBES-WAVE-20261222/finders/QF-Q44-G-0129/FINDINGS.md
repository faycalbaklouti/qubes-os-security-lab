# Chunk Q44-G-0129 Findings

## LEAD Q44-G-0129-01 | qubes-core-admin/qubes/vm/__init__.py:650 | Unthrottled guest QubesDB watch dispatch starves dom0 qubesd and grows qubesdb-daemon write_queue

### Trust boundary and call chain
- Trust boundary: `guest -> dom0` (any compromised running AppVM, DispVM, TemplateVM, or StandaloneVM attacking dom0 `qubesd` and `qubesdb-daemon`).
- Call chain:
  1. On VM load/init, dom0 extensions register watched paths on every `LocalVM`:
     - `qubes-core-admin/qubes/ext/block.py:340` -> `vm.watch_qdb_path("/qubes-block-devices")`
     - `qubes-app-linux-usb-proxy/qubesusbproxy/core3ext.py:564` -> `vm.watch_qdb_path("/qubes-usb-devices")`
     - `qubes-gui-daemon/qubesguidaemon/mic.py:248` -> `vm.watch_qdb_path("/audio-input-request/")`
  2. On VM start (`qubes-core-admin/qubes/vm/qubesvm.py:1706`) or `qubesd` reload (`:1361`), `LocalVM.start_qdb_watch` (`qubes-core-admin/qubes/vm/__init__.py:671-694`) registers `self._qdb_connection_watch.watch_fd()` with `asyncio`'s event loop pointing to `LocalVM._qdb_watch_reader`.
  3. Compromised guest sends repeated `QDB_CMD_WRITE` (or `QDB_CMD_RM`) for `"/qubes-block-devices"` over its QubesDB vchan link -> dom0 `qubesdb-daemon` `handle_write` (`qubes-core-qubesdb/daemon/db-cmds.c:405-449`) -> `qubesdb_write` (`db-core.c:132-155`) -> `qubesdb_fire_watches` (`db-core.c:244-274`) -> `send_watch_notify` (`db-cmds.c:360-380`, buffering into unbounded `client->write_queue` via `buffer_append` at `daemon/buffer.c:61-81` on `EAGAIN`).
  4. Dom0 `qubesd` (single-threaded `asyncio`) invokes `LocalVM._qdb_watch_reader` (`qubes-core-admin/qubes/vm/__init__.py:650-669`) -> synchronously fires `domain-qdb-change:/qubes-block-devices` -> `BlockDeviceExtension.on_qdb_change` (`qubes-core-admin/qubes/ext/block.py:356-365`) -> `get_device_attachments` (`block.py:368-385`, running synchronous blocking `vm.libvirt_domain.XMLDesc()` + `lxml.etree.fromstring()` for every running VM) -> `on_device_list_block` -> `utils.device_list_change` (`qubes/ext/utils.py:33-111`, broadcasting `device-list-change:block` events and scheduling tasks).

### Attacker control, vulnerable code, and impact
- Attacker controls the write rate to `"/qubes-block-devices"` (and `"/qubes-usb-devices"`, `"/audio-input-request/*"`) and the number of child entries under `"/qubes-block-devices/"` in its own QubesDB.
- Vulnerable code (`qubes-core-admin/qubes/vm/__init__.py:650-669`):
```python
    def _qdb_watch_reader(self, loop):
        """Callback when self._qdb_connection_watch.watch_fd() FD is
        readable.

        Read reported event (watched path change) and fire appropriate event.
        """
        import qubesdb  # pylint: disable=import-error

        try:
            path = self._qdb_connection_watch.read_watch()
        except qubesdb.DisconnectedError:
            loop.remove_reader(self._qdb_connection_watch.watch_fd())
            self._qdb_connection_watch.close()
            self._qdb_connection_watch = None
            return
        for watched_path in self._qdb_watch_paths:
            if watched_path == path or (
                watched_path.endswith("/") and path.startswith(watched_path)
            ):
                self.fire_event("domain-qdb-change:" + watched_path, path=path)
```
- What goes wrong:
  1. `_qdb_watch_reader` reads one `QDB_RESP_WATCH` packet per callback and synchronously runs `self.fire_event(...)` inside single-threaded `qubesd` with no per-VM rate limit, debouncing, or coalescing of duplicate queued watch paths.
  2. Repeatedly overwriting the single 0-byte key `"/qubes-block-devices"` stores only one 0-byte entry (bypassing `qubes-core-qubesdb#88`'s stored-entry and stored-byte quotas), yet fires a full synchronous `BlockDeviceExtension.on_qdb_change` sweep (`libvirt_domain.XMLDesc()` + XML parse across all running VMs) per write. This monopolizes dom0 `qubesd`'s event loop and blocks admin operations (`qvm-start`, `qvm-shutdown`, `qrexec` DispVM startup, `admin.*` API) for all other qubes.
  3. Once `qubesd` falls behind reading watch packets, `qubesdb-daemon` queues every further `QDB_RESP_WATCH` in its unbounded `client->write_queue` (`daemon/db-cmds.c:364`, `daemon/buffer.c:61-81`), growing dom0 memory without limit and keeping `qubesd` wedged draining stale duplicate watches even after the guest stops writing.
  4. Secondary error-path defect: line 660 catches only `qubesdb.DisconnectedError` (`errno == EPIPE`), not `qubesdb.Error` (`ECONNRESET` or short read in `qdb_read_watch` at `client/qdb-client.c:800-804`) or `OSError`; any non-`EPIPE` watch error leaves `watch_fd()` registered in `asyncio` and causes an infinite busy-loop. Also, line 664 iterates `self._qdb_watch_paths` directly instead of a copy while firing events.

### Preconditions and unverified assumptions
- Preconditions under Qubes OS defaults: Any compromised running qube with root (or write access to its local QubesDB socket). No special policy, opt-in feature, or user interaction is required because `block.py:340` registers `watch_qdb_path("/qubes-block-devices")` on every `LocalVM` by default.
- Unverified assumptions: Exact throughput and wall-clock `qubesd` latency under flood depend on live Xen vchan speed and number of running VMs, which were not measured in this source-only review. (Availability/DoS only; under the Qubes XSA policy, pure DoS is typically classified outside QSB confidentiality/integrity scope unless it wedges critical dom0 management persistently.)

### Decisive verification observation
- On a Qubes OS system with several running qubes, measure `qvm-ls` / `admin.vm.List` response time and dom0 `qubesdb-daemon` RSS while one unprivileged test qube writes `""` to `/qubes-block-devices` in a tight loop for a few seconds, and check whether `qubesd` remains stalled and `qubesdb-daemon` RSS grows even when only 1 QubesDB entry exists, then verify that coalescing/rate-limiting watch dispatch in `_qdb_watch_reader` keeps `qubesd` responsive and `qubesdb-daemon` memory bounded.

### Duplicate check
- Checked `/srv/lanes/qubeswave/history.tsv` and `/srv/lanes/qubeswave/ref/tracker/`: **New**.
  - `ADV:06-LOW` (`QubesOS/qubes-core-qubesdb#88`) addresses stored QubesDB entries/bytes (`db-core.c`), not `_qdb_watch_reader` watch flooding or `write_queue` backlog triggered by overwriting a single 0-byte key.
  - `AUDIT:entry-points-2026-12-17.md` noted only the r44-only `/audio-input-request/` QubesDB read overhead (`bug:low`), and did not cover `_qdb_watch_reader` unthrottled dispatch or `/qubes-block-devices` (`libvirt XMLDesc()` across all running VMs) affecting both r43 and r44.

### Comparison with r43
- **Present in r43** (`qubes-core-admin/qubes/vm/__init__.py:614-635` in `r43`). In `r43`, `_qdb_watch_reader` has the exact same unthrottled, uncoalesced synchronous `fire_event` dispatch and `DisconnectedError`-only handler (with `fire_event` additionally wrapped inside the `try` block).

### Cross-repo variant check
- `qubesidx.py similar r44:qubes-core-admin/qubes/vm/__init__.py:LocalVM._qdb_watch_reader`:
  - `qubes-core-admin/qubes/ext/block.py:356` (`BlockDeviceExtension.on_qdb_change`): primary amplifier (calls `libvirt_domain.XMLDesc()` on every running VM per event).
  - `qubes-app-linux-usb-proxy/qubesusbproxy/core3ext.py:601` (`USBDeviceExtension.on_qdb_change`): secondary amplifier (enumerates `/qubes-usb-devices/` and fires `device-list-change:usb` per event on every VM).
  - `qubes-gui-daemon/qubesguidaemon/mic.py:244` (`MicDeviceExtension.on_domain_init_load` / `on_audio_input_request:250`): rate-limits only its outbound `audio-input-blocked` event, not the watch callback itself (already noted for r44 in `entry-points-2026-12-17.md`).
  - `qubes-core-qubesdb/client/qdb-client.c:780` (`qdb_read_watch`) & `qubes-core-qubesdb/python/qubesdb.c:315` (`qdbpy_read_watch`): sets `errno = EPIPE` only on `len == 0`, raising `qubesdb.Error` on other read failures.
- `qubesidx.py query "QubesDB read_watch event loop callback without rate limit or coalescing"`:
  - `qubes-core-admin/qubes/tools/qmemmand.py:171` (`XSWatcher.watch_loop`): reads XenStore watches in a loop without coalescing (meminfo updates from guests), separate daemon (`qmemmand`).
  - `qubes-core-qubesdb/daemon/db-core.c:244` (`qubesdb_fire_watches`) & `daemon/db-cmds.c:360-380`: emits every watch notification immediately and appends to unbounded `client->write_queue` on `EAGAIN`.

### Confidence
- **high** — Every step from guest vchan `QDB_CMD_WRITE` -> `qubesdb_fire_watches` -> `buffer_append` -> `LocalVM._qdb_watch_reader` -> `BlockDeviceExtension.on_qdb_change` -> `libvirt_domain.XMLDesc()` is directly verified in both `r44` and `r43` source with default configuration and zero user interaction.

---

## LEAD Q44-G-0129-02 | qubes-core-admin/qubes/vm/__init__.py:209 | Dotted VM name allowed by validate_name breaks Tags.add and bricks qubesd startup via paranoid backup restore

### Trust boundary and call chain
- Trust boundary: `untrusted backup / DispVM (@tag:backup-restore-mgmt) -> dom0` (compromised paranoid backup-restore disposable persistently breaking dom0 `qubesd` startup across reboots).
- Call chain:
  1. Default policy `qubes-core-admin/qubes-rpc-policy/85-admin-backup-restore.policy:5,20` allows `@tag:backup-restore-mgmt` to call `admin.vm.Create.AppVM` on `dom0` and `admin.vm.property.Set` on any `@tag:backup-restore-in-progress` VM it creates.
  2. `QubesAdminAPI._vm_create` (`qubes-core-admin/qubes/api/admin.py:1641`) calls `qubes.vm.validate_name` (`qubes-core-admin/qubes/vm/__init__.py:44-97`), which accepts a dotted VM name such as `a.b` (`:76`).
  3. `QubesAdminAPI.vm_property_set` (`qubes/api/admin.py:352-380`) calls `VMProperty.sanitize` (`qubes/vm/__init__.py:769-779`, passing `a.b`) and `setattr(dest, "guivm", "a.b")` -> `VMProperty.__set__` (`qubes/vm/__init__.py:731-767`) -> `qubes.property.__set__` (`qubes/__init__.py:267-275`).
  4. `qubes.property.__set__` writes `dest._qubesprop_guivm = a.b` (`qubes/__init__.py:267`) *before* firing `property-set:guivm` (`:270`). `GUI.on_property_set` (`qubes/ext/gui.py:129-130`; identically `AUDIO.set_tag_and_qubesdb_entry` at `qubes/ext/audio.py:65-66`) calls `subject.tags.add("guivm-a.b")` -> `Tags.add` (`qubes/vm/__init__.py:209-217`) raises `ValueError("Invalid character in tag")`.
  5. `vm_property_set` aborts before `self.app.save()`, but `dest._qubesprop_guivm = a.b` remains mutated in dom0 `qubesd` memory. Any subsequent `admin.vm.property.Set` / `feature.Set` / `tag.Set` call executes `self.app.save()` (`qubes/api/admin.py:380,840,1561`), writing `<property name="guivm">a.b</property>` to `/var/lib/qubes/qubes.xml`.
  6. On the next `qubesd` restart/reboot, `Qubes.load` (`qubes/app.py:1486,1499`) loads `dest.guivm = a.b` and fires `domain-load` -> `GUI.on_domain_init_load` (`qubes/ext/gui.py:170-176`, or `AUDIO.on_domain_init_load` at `qubes/ext/audio.py:87-93`) -> `Tags.add("guivm-a.b")` -> unhandled `ValueError`, causing `qubesd` to crash on every startup until `/var/lib/qubes/qubes.xml` is repaired by hand.

### Attacker control, vulnerable code, and impact
- Attacker controls the restored VM names and properties via a malicious backup restored in paranoid mode (`qvm-backup-restore --paranoid-mode`, running inside `@tag:backup-restore-mgmt`).
- Vulnerable code (`qubes-core-admin/qubes/vm/__init__.py:76-87` and `:209-217`):
```python
    if re.match(r"\A[a-zA-Z][a-zA-Z0-9_.-]*\Z", value) is None:
        ...
```
```python
    def add(self, elem):
        """Add a tag"""
        allowed_chars = string.ascii_letters + string.digits + "_-"
        if any(i not in allowed_chars for i in elem):
            raise ValueError("Invalid character in tag")
        if elem in self:
            return
        super().add(elem)
        self.vm.fire_event("domain-tag-add:" + elem, tag=elem)
```
- What goes wrong: `validate_name` permits `.` in VM names, while `Tags.add` (and `Tags.validate_tag` at `:232`) forbid `.` in tags, even though core extensions synthesize tags directly from VM names (`guivm-<name>`, `audiovm-<name>`, `relayvm-<name>`, `created-by-<name>`, `disp-created-by-<name>`). Because `property.__set__` updates the attribute before `property-set:*` handlers run, the failed tag write still poisons in-memory state and persists to `qubes.xml` on the next save, causing persistent dom0 `qubesd` startup failure across reboots.

### Preconditions and unverified assumptions
- Preconditions under Qubes OS defaults: User runs `qvm-backup-restore --paranoid-mode` on an untrusted backup (which assigns `@tag:backup-restore-mgmt` to the restore disposable and grants default `85-admin-backup-restore.policy`), or a delegated Admin API qube holds `admin.vm.Create.*` + `admin.vm.property.Set`.
- Unverified assumptions: Persistent DoS only (no privilege escalation or confidentiality break); assumes paranoid restore runs with default `85-admin-backup-restore.policy` and does not roll back in-memory property mutations on unhandled `ValueError`.

### Decisive verification observation
- Under `85-admin-backup-restore.policy`, have a `@tag:backup-restore-mgmt` qube create two qubes (`a.b` and `c`), call `admin.vm.property.Set +guivm` on `c` with `a.b` (observe `ValueError` / aborted call), trigger `app.save()` via a benign `admin.vm.feature.Set` on `c`, inspect `/var/lib/qubes/qubes.xml` for `<property name="guivm">a.b</property>`, and observe `qubesd` failing to load `qubes.xml` with `ValueError: Invalid character in tag` on restart.

### Duplicate check
- Checked `/srv/lanes/qubeswave/history.tsv` and `/srv/lanes/qubeswave/ref/tracker/`: **Partial duplicate of `ADV:11-LOW-dom0-qubesd-startup-and-save-failures.md`** (unsent tracker patch; still **unpatched** in both `r44` and `r43`). `ADV:11-LOW` documented the `validate_name` (`.`) vs `Tags.add` (no `.`) `qubesd` startup crash as requiring the dom0 user or a delegated Admin API holder, without calling out the default-policy paranoid backup restore (`@tag:backup-restore-mgmt`) untrusted trigger.

### Comparison with r43
- **Present in r43** (`validate_name` at `qubes-core-admin/qubes/vm/__init__.py:79` and `Tags.add` at `:178-186` in `r43` are identical).

### Cross-repo variant check
- `qubesidx.py similar r44:qubes-core-admin/qubes/vm/__init__.py:Tags.add`:
  - `qubes-core-admin/qubes/ext/gui.py:114-130` (`GUI.on_property_set`) & `:170-176` (`on_domain_init_load`): synthesizes `guivm-<name>` without checking `.`.
  - `qubes-core-admin/qubes/ext/audio.py:56-71` (`AUDIO.set_tag_and_qubesdb_entry`) & `:87-93` (`on_domain_init_load`): synthesizes `audiovm-<name>` without checking `.`.
  - `qubes-core-admin/qubes/ext/relay.py:49-65` (`on_property_set`): synthesizes `relayvm-<name>` without checking `.` (for `RemoteVM`).
  - `qubes-core-admin/qubes/api/admin.py:1734,1782-1783`: synthesizes `created-by-<src>` and `disp-created-by-<src>` without checking `.` (fails if creator has a dotted name).
- `qubesidx.py query "VM name allowed characters dot mismatch tag character validation guivm audiovm"`:
  - `qubes-core-qrexec/qrexec/policy/parser.py:582` (`TagVM.match`) & `:690` (`DispVMTag.match`): matches tag names against `@tag:` rules where qrexec tag syntax also expects `[A-Za-z0-9_-]`.
  - `qubes-core-admin/qubes/vm/__init__.py:228` (`Tags.validate_tag`): enforces the same `[A-Za-z0-9_-]` set without `.`.

### Confidence
- **high** — Directly verified across `validate_name`, `Tags.add`, `VMProperty.__set__`, `qubes.property.__set__`, `qubes/ext/gui.py`, `qubes/ext/audio.py`, `qubes/app.py`, and `85-admin-backup-restore.policy` in both `r44` and `r43`.
