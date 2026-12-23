# Security Review Findings — Chunk Q43-D-0077

Chunk: `Q43-D-0077` (`r43`, `qubes-core-admin/qubes/vm/__init__.py:1-743`, 40 functions).

---

## LEAD Q43-D-0077-01 | qubes-core-admin/qubes/vm/__init__.py:614 | Guest-triggerable unthrottled synchronous QubesDB watch flood starves dom0 qubesd event loop (plus r43 DisconnectedError watch teardown bug)

- **Trust boundary:** `guest -> dom0` (any compromised running AppVM, DispVM, TemplateVM, NetVM, or USBVM -> `dom0` `qubesd`).
- **Call chain:**
  1. Untrusted guest (even an unprivileged process inside a Linux qube, since guest `qubesdb-daemon` opens `/var/run/qubes/qubesdb.sock` with `rw_socket_mode = 0666`, `qubes-core-qubesdb/daemon/db-daemon.c:44`) writes entries under `/qubes-block-devices/<id>/...` (or `/qubes-usb-devices/<id>/...`) and then repeatedly writes `/qubes-block-devices` (or `/qubes-usb-devices`) via vchan.
  2. Dom0 per-VM `qubesdb-daemon`: `handle_vchan_data()` (`qubes-core-qubesdb/daemon/db-cmds.c:707-744`) -> `handle_write(d, NULL, &hdr)` (`db-cmds.c:405-449`) -> `qubesdb_write()` (`db-core.c:132-155`) -> `qubesdb_fire_watches(d->db, hdr->path)` (`db-core.c:244-272`). Because `BlockDeviceExtension.on_domain_init_load` (`qubes/ext/block.py:340`) and `USBDeviceExtension.on_domain_init_load` (`qubes-app-linux-usb-proxy/qubesusbproxy/core3ext.py:592`) call `vm.watch_qdb_path("/qubes-block-devices")` and `vm.watch_qdb_path("/qubes-usb-devices")` on every local VM, every write to those paths queues a `QDB_RESP_WATCH` message to `qubesd`'s watch socket (buffering into an unbounded `client->write_queue` in `db-cmds.c:345,364` if `qubesd` falls behind).
  3. Dom0 `qubesd` single-threaded `asyncio` loop (`qubes/tools/qubesd.py:92`) invokes the FD reader callback registered by `LocalVM.start_qdb_watch()` (`qubes/vm/__init__.py:654-656`) -> `LocalVM._qdb_watch_reader()` (`qubes/vm/__init__.py:614-634`).
  4. `LocalVM._qdb_watch_reader()` reads a single watch event via `read_watch()` (`:623`) and synchronously calls `self.fire_event("domain-qdb-change:" + watched_path, path=path)` (`:628-630`).
  5. For `/qubes-block-devices`, this synchronously runs `BlockDeviceExtension.on_qdb_change()` (`qubes/ext/block.py:356-365`), which:
     - calls `self.get_device_attachments(vm)` (`block.py:368-388`), issuing a synchronous `vm.libvirt_domain.XMLDesc()` RPC + `lxml.etree.fromstring()` parse for **every running VM on the host**;
     - calls `self.on_device_list_block(vm, None)` (`block.py:410-434`), calling `vm.untrusted_qdb.list("/qubes-block-devices/")` and then, for **each** distinct device identifier matching `\A[a-z0-9-]{1,12}\Z`, issuing another synchronous IPC call `self.device_get(vm, port_id)` -> `vm.untrusted_qdb.list("/qubes-block-devices/{}/".format(port_id))` (`block.py:400-402`), where each `handle_list` (`db-cmds.c:618-659`) scans the sorted doubly-linked list in `qubesdb_search()` (`db-core.c:68-90`) (`O(N^2)` work in `qubesdb-daemon` and `N+1` synchronous Unix-socket round trips in `qubesd` per single watch event);
     - calls `utils.device_list_change()` (`qubes/ext/utils.py:33-111`), which synchronously emits `device-list-change:block` (and `device-added:block` / `device-removed:block` if entries are toggled), forwarding every event (as well as `domain-qdb-change:/qubes-block-devices` itself, which is not filtered in `QubesMgmtEventsDispatcher.vm_handler`, `qubes/api/admin.py:68-85`) to all `admin.Events` subscribers (and running synchronous qrexec policy evaluation per event for any non-dom0 subscriber such as a GuiVM, `qubes/ext/admin.py:147-184`).
  6. The analogous path for `/qubes-usb-devices` (`qubesusbproxy/core3ext.py:629-676`) synchronously issues `list("/qubes-usb-devices/")` plus `N` synchronous `read("/qubes-usb-devices/<id>/connected-to")` IPC calls and `app.domains[...]` lookups (`VMCollection.__getitem__` sorts/scans all domains) per watch event.
  7. In addition, in `r43`, `self.fire_event(...)` is wrapped inside `try ... except qubesdb.DisconnectedError:` (`qubes/vm/__init__.py:622-634`): if a `domain-qdb-change:*` handler raises `qubesdb.DisconnectedError` (e.g., on the separate `vm.untrusted_qdb` handle or another domain's QubesDB handle), `_qdb_watch_reader` mistakenly removes the watch FD and permanently closes `self._qdb_connection_watch` for the VM until restart.
- **Attacker-controlled input & vulnerable code:**
  The untrusted guest controls the contents and rate of writes to `/qubes-block-devices`, `/qubes-block-devices/<ident>/<key>`, `/qubes-usb-devices`, and `/qubes-usb-devices/<ident>/<key>` in its own QubesDB.

  ```python
  # qubes-core-admin/qubes/vm/__init__.py:614-634 (r43)
  def _qdb_watch_reader(self, loop):
      """Callback when self._qdb_connection_watch.watch_fd() FD is
      readable.

      Read reported event (watched path change) and fire appropriate event.
      """
      import qubesdb  # pylint: disable=import-error

      try:
          path = self._qdb_connection_watch.read_watch()
          for watched_path in self._qdb_watch_paths:
              if watched_path == path or (
                  watched_path.endswith("/") and path.startswith(watched_path)
              ):
                  self.fire_event(
                      "domain-qdb-change:" + watched_path, path=path
                  )
      except qubesdb.DisconnectedError:
          loop.remove_reader(self._qdb_connection_watch.watch_fd())
          self._qdb_connection_watch.close()
          self._qdb_connection_watch = None
  ```

  What goes wrong:
  1. **Amplified synchronous event-loop starvation (cross-boundary DoS, both `r43` and `r44`):** `LocalVM._qdb_watch_reader` performs neither watch-event draining/coalescing nor per-VM rate limiting, and invokes synchronous I/O-heavy event handlers directly on `qubesd`'s single-threaded `asyncio` loop. A guest that pre-populates `N` fake block-device keys (e.g., `N = 2,000` valid identifiers under `/qubes-block-devices/d0001/a` .. `d2000/a`) and writes `/qubes-block-devices` continuously forces `qubesd` to spend tens to hundreds of milliseconds per watch packet executing synchronous libvirt `XMLDesc()` + `N+1` QubesDB IPC calls + `admin.Events` fan-out. While `qubesd` processes one packet, `qubesdb-daemon` buffers thousands more `QDB_RESP_WATCH` headers in its unbounded `client->write_queue` (`qubes-core-qubesdb/daemon/db-cmds.c:345,364`), keeping `watch_fd()` permanently readable and starving `qubesd` for all other qubes (blocking `qvm-start`, `qvm-shutdown`, `qrexec` policy `internal.GetSystemInfo`, and Admin API calls) while simultaneously growing `qubesdb-daemon` memory in dom0.
  2. **Over-broad `DisconnectedError` handler (`r43` only):** Any `qubesdb.DisconnectedError` raised inside a `domain-qdb-change:*` handler tears down `self._qdb_connection_watch`, silently disabling all future block/USB hotplug and detach notifications for that VM.
- **Preconditions under Qubes OS defaults & unverified assumptions:**
  - Preconditions for watch-flood starvation: **None beyond a single running untrusted qube** under default Qubes OS 4.3.2 (and 4.4) settings. Every running `QubesVM` has `/qubes-block-devices` (and `/qubes-usb-devices` when `qubes-usb-proxy-dom0` is installed, which is default) watched by `qubesd`, and guest QubesDB writes are permitted by default over vchan.
  - Unverified assumption: exact latency/starvation threshold (how many entries `N` and writes/s saturate `qubesd` on a live host, and whether `asyncio` epoll scheduling completely blocks or only heavily degrades concurrent Unix-socket Admin API requests) has not been measured live in this source-only review.
  - Note on Qubes OS threat model: availability/DoS attacks without confidentiality/integrity/isolation breach are outside QSB scope, though cross-boundary persistent starvation of `qubesd` is explicitly within this audit's threat model ("cross-boundary persistent denial of service (crashing or wedging dom0/GuiVM/qrexec-daemon/qubesd/firewall for other qubes)").
- **Decisive observation for verification:**
  In a live Qubes OS 4.3.2 test with one throwaway AppVM and one or more other running qubes, pre-populate `N` (e.g., 1,000–5,000) `/qubes-block-devices/devXXXX/desc` keys from inside the throwaway AppVM and trigger a burst of writes to `/qubes-block-devices`. Measure (a) `qubesd` CPU utilization and response latency to an unrelated dom0 `qvm-ls` / `qubesd-query` Admin API call during and after the burst, (b) the queue backlog / RSS growth of the VM's dom0 `qubesdb-daemon`, and (c) after coalescing/draining/rate-limiting pending watch reads in `_qdb_watch_reader` (and avoiding `N` redundant `list()` round trips in `on_device_list_block`), confirm that `qubesd` stays responsive and `qubesdb-daemon` write-queue memory stays bounded. For the `r43` `DisconnectedError` bug, reproduce via unit test (as in `r44`'s `qubes/tests/vm/init.py:195-211` `test_004_qdb_watch_handler_error`) showing that a `DisconnectedError` from `fire_event` closes `_qdb_connection_watch` on `r43` and keeps it intact on `r44`.
- **Duplicate check (`history.tsv` and `ref/tracker/`):**
  - `ADV:06-LOW-DOS-qmemman-freeze-and-qubesdb-dom0-memory-exhaustion` (`qubes-core-qubesdb#88`) covers QubesDB **storage memory exhaustion** (unbounded entries in `qubesdb-daemon`) and `qmemman` 310-digit float overflow, but does **not** report `LocalVM._qdb_watch_reader` synchronous `qubesd` event-loop starvation or `BlockDeviceExtension`/`USBDeviceExtension` `O(N^2)` watch amplification. **New** for the watch-flood `qubesd` DoS vector.
  - The narrow `DisconnectedError` try-block bug is **already fixed upstream in `r44`** (not yet backported to `r43`).
- **Status in `r44`:**
  - Watch-flood amplification / lack of coalescing or rate-limiting in `LocalVM._qdb_watch_reader`: **STILL PRESENT in `r44`** (`r44/qubes-core-admin/qubes/vm/__init__.py:650-669`, `r44/qubes-core-admin/qubes/ext/block.py:356-434`, `r44/qubes-app-linux-usb-proxy/qubesusbproxy/core3ext.py:601-676`).
  - Over-broad `except qubesdb.DisconnectedError:` wrapping `fire_event`: **FIXED in `r44`** (`r44/qubes-core-admin/qubes/vm/__init__.py:658-669`).
- **Cross-repo variant check (`qubesidx.py similar` & `query`):**
  - `similar r43:qubes-core-admin/qubes/vm/__init__.py:LocalVM._qdb_watch_reader` checked hits:
    - `qubes-core-admin/qubes/ext/block.py:BlockDeviceExtension.on_qdb_change` (`356-365`) — directly part of this amplification chain (`M` `XMLDesc()` + `N+1` `untrusted_qdb.list()` per watch).
    - `qubes-app-linux-usb-proxy/qubesusbproxy/core3ext.py:USBDeviceExtension.on_qdb_change` (`629-637`) — sibling amplification handler (`1` `list()` + `N` `read()` + `app.domains[...]` lookups per watch).
    - `qubes-core-admin/qubes/tools/qmemmand.py:XSWatcher.watch_loop` (`169-175`) — reads XenStore watches synchronously in a dedicated thread; guest XenStore writes on `/local/domain/<domid>/memory/meminfo` do not trigger per-device `O(N)` IPC amplification or `qubesd` starvation, though worth noting the same lack of coalescing pattern.
  - `query "QubesDB watch flood event loop synchronous handler"` checked hits:
    - `qubes-core-qubesdb/daemon/db-core.c:qubesdb_fire_watches` (`244-275`) — pushes every matching watch notification into `write_client_buffered` with no coalescing or queue cap.
    - `qubes-core-agent-linux/qubesagent/firewall.py:FirewallWorker.main` (`344-405`) — runs inside firewall VM listening to dom0-written QubesDB keys (trusted dom0 -> ProxyVM direction, not guest -> dom0).
    - `qubes-gui-daemon/pulse/pacat-simple-vchan.c:947` — watches dom0-owned `/qubes-audio-domain-xid` / mic keys (not untrusted guest flood to `qubesd`).
- **Confidence:** `high` for the mechanism and reachability (every step of the call chain from guest `qubesdb-write` through vchan -> `qubesdb_fire_watches` -> `LocalVM._qdb_watch_reader` -> `BlockDeviceExtension.on_qdb_change` / `USBDeviceExtension.on_qdb_change` is verified directly in source under default Qubes OS settings; `medium` on severity under Qubes's threat model because it is availability/DoS rather than privilege escalation).

---

## LEAD Q43-D-0077-02 | qubes-core-admin/qubes/vm/__init__.py:88 | `validate_name` allows VM name `Dom0` in r43 (UI/user-confusion spoofing via paranoid restore or delegated admin)

- **Trust boundary:** `untrusted backup / backup-restore-mgmt or delegated admin qube -> dom0 / user UI` (and cross-VM display confusion in dom0/GuiVM).
- **Call chain:**
  1. Untrusted backup restored in paranoid mode via `backup-restore-mgmt` (allowed `admin.vm.Create.AppVM`/`StandaloneVM`/`TemplateVM` by `qubes-rpc-policy/85-admin-backup-restore.policy:5-7`), or a delegated management/GUI qube with `admin.vm.Create.*` policy, sends `name=Dom0 label=black` in the `admin.vm.Create.*` payload.
  2. `QubesAdminAPI._vm_create()` (`qubes/api/admin.py:1260-1262`) calls `qubes.vm.validate_name(None, None, untrusted_value)`.
  3. `validate_name()` (`qubes/vm/__init__.py:44-95`) rejects `"Domain-0"`, `"none"`, `"default"`, and `*-dm`, and `VMCollection.__contains__` (`qubes/app.py:573`) checks case-sensitive membership (`"dom0"` is already present, `"Dom0"` is not). Thus `Dom0` passes validation and is created as an untrusted VM.
- **Attacker-controlled input & vulnerable code:**
  Attacker controls the qube name (and label, e.g., `black`) inside a backup archive restored via paranoid mode, or in an `admin.vm.Create.*` call from a delegated admin qube.

  ```python
  # qubes-core-admin/qubes/vm/__init__.py:88-95 (r43)
  if value == "Domain-0":
      raise qubes.exc.QubesValueError("VM name cannot be 'Domain-0'")
  if value in ("none", "default"):
      raise qubes.exc.QubesValueError(
          "VM name cannot be 'none' nor 'default'"
      )
  if value.endswith("-dm"):
      raise qubes.exc.QubesValueError("VM name cannot end with -dm")
  ```

  What goes wrong:
  - In `r43`, `validate_name` permits creating a qube named `"Dom0"` (and with label `black`, matching dom0's color). While qrexec policy (`qrexec/policy/parser.py:239-244` `is_dom0`) and `qubesd` (`dest.name == "dom0"`) compare strictly case-sensitively and do **not** grant `"Dom0"` AdminVM privileges, any GUI window from `"Dom0"` displays `[Dom0]` with a black border and appears in Qube Manager / menu / prompts as `Dom0`, creating a UI spoofing / user-confusion risk (and note case-variants like `DOM0` or `dOm0` remain allowed in both `r43` and `r44`, as well as in `qubes-linux-utils/qrexec-lib/qube-name.c:60-69`).
  - Note also that `validate_name:79` still permits `.` in VM names, which causes `qubesd` startup failure if a dotted VM is set as `guivm` or `audiovm` (already tracked in `ADV:11-LOW`).
- **Preconditions under Qubes OS defaults & unverified assumptions:**
  - Requires either (a) user restoring an untrusted backup in `--paranoid-mode` (`85-admin-backup-restore.policy`, opt-in user workflow) or (b) a compromised management/GUI qube granted `admin.vm.Create.*` policy. An ordinary unprivileged AppVM cannot invoke `admin.vm.Create.*` under default policies.
  - Confirmed in source that qrexec policy evaluation is case-sensitive (`is_dom0` checks only `"@adminvm"`, `"dom0"`, and zero UUID), so impact is limited to UI/human confusion rather than policy bypass.
- **Decisive observation for verification:**
  Call `qubes.vm.validate_name(None, None, "Dom0")` (or `admin.vm.Create.AppVM` with payload `b"name=Dom0 label=black"`). On `r43`, `validate_name` returns `None` and the VM is created; on `r44`, it raises `QubesValueError("VM name cannot be 'Domain-0' or 'Dom0'")`.
- **Duplicate check (`history.tsv` and `ref/tracker/`):**
  - **Already fixed upstream in `r44`** by commit `f6db1ba8cf85cdb680ba7bcf43f92b56d5065ae4` (`"A vm should not be named 'Dom0'"`, Marta Marczykowska-Górecka, 2026-07-31, recorded in `ref/tracker/work/STYLE-CORE-ADMIN/data/commits-qubes-core-admin.csv:194`), not backported to `r43`.
  - No prior advisory in `history.tsv` or `ref/tracker/advisories/` covers the `Dom0` name in `r43` (or remaining case variants like `DOM0` / `qube-name.c`). Dotted VM names are already covered by `ADV:11-LOW`.
- **Status in `r44`:**
  - Literal `"Dom0"` is **FIXED in `r44`** (`r44/qubes-core-admin/qubes/vm/__init__.py:88-91`).
  - However, other case-insensitive variants (`DOM0`, `DoM0`, `domain-0`) are still accepted in `r44`, and `qubes-linux-utils/qrexec-lib/qube-name.c:60-69` in **both `r43` and `r44`** still does not reject `"Dom0"` (only `"Domain-0"`, `"none"`, `"default"`, `*-dm`).
- **Cross-repo variant check (`qubesidx.py similar` & `query`):**
  - `similar r43:qubes-core-admin/qubes/vm/__init__.py:validate_name` and `query "validate VM name Domain-0 Dom0"` checked hits:
    - `qubes-linux-utils/qrexec-lib/qube-name.c:qubes_pure_is_valid_qube_name` (`4-70`) — **same omission in both `r43` and `r44`**: rejects `"Domain-0"`, `"none"`, `"default"`, `*-dm`, but allows `"Dom0"` (and case variants).
    - `qubes-core-admin/qubes/vm/__init__.py:VMProperty.sanitize` (`733-743`) — delegates directly to `validate_name`.
    - `qubes-core-admin/qubes/api/__init__.py:decode_vm` (`104-126`) — delegates directly to `validate_name`.
    - `qubes-core-qrexec/qrexec/tools/qubes_policy_editor.py:validate_name` (`37-55`) — validates policy file names, not VM names (no variant).
    - `qubes-core-qrexec/qrexec/utils.py:sanitize_domain_name` (`74-77`) — character-class sanitizer for policy tokens, not VM creation.
- **Confidence:** `medium` (clearly confirmed missing check in `r43` and `qube-name.c`, and explicitly fixed in `r44` for `"Dom0"`, though cross-boundary impact requires paranoid backup restore or delegated admin creation and is UI/user-confusion spoofing rather than technical privilege escalation).

---

## LEAD Q43-D-0077-03 | qubes-core-admin/qubes/vm/__init__.py:197 | `Tags.validate_tag` and `Tags.add` accept empty string `""` in r43 (allows injecting unremovable empty tag via Admin API)

- **Trust boundary:** `backup-restore-mgmt or delegated admin qube -> dom0` (`qubesd` tag store & `qubes.xml`).
- **Call chain:**
  1. A caller with `admin.vm.tag.Set` permission (e.g., `backup-restore-mgmt` under `qubes-rpc-policy/85-admin-backup-restore.policy:18` during paranoid restore, or a delegated management/GUI qube) calls `admin.vm.tag.Set` with an empty argument (`admin.vm.tag.Set` or `admin.vm.tag.Set+`).
  2. `QubesDaemonProtocol.eof_received()` (`qubes/api/__init__.py:320-323`) decodes `arg = b""`, so `self.arg == ""`.
  3. `QubesAdminAPI.vm_tag_set()` (`qubes/api/admin.py:625-631`) calls `qubes.vm.Tags.validate_tag("")` -> passes vacuously because `all((x in safe_set) for x in "")` is `True`.
  4. `self.fire_event_for_permission()` runs `AdminExtension.on_tag_set_or_remove` (`qubes/ext/admin.py:80-90`): `"".startswith(PROTECTED_TAG_PREFIXES)` is `False`, so it is allowed.
  5. `self.dest.tags.add("")` (`qubes/vm/__init__.py:178-186`) passes vacuously because `any(i not in allowed_chars for i in "")` is `False`, inserts `""` into `self.dest.tags`, fires `"domain-tag-add:"`, and `self.app.save()` persists `<tag name=""/>` to `qubes.xml`.
- **Attacker-controlled input & vulnerable code:**
  Attacker controls the RPC argument (`self.arg`) in `admin.vm.tag.Set` (or tag entries in an untrusted backup restored in paranoid mode).

  ```python
  # qubes-core-admin/qubes/vm/__init__.py:178-201 (r43)
  def add(self, elem):
      """Add a tag"""
      allowed_chars = string.ascii_letters + string.digits + "_-"
      if any(i not in allowed_chars for i in elem):
          raise ValueError("Invalid character in tag")
      if elem in self:
          return
      super().add(elem)
      self.vm.fire_event("domain-tag-add:" + elem, tag=elem)
  ...
  @staticmethod
  def validate_tag(tag):
      safe_set = string.ascii_letters + string.digits + "-_"
      if not all((x in safe_set) for x in tag):
          raise ValueError("disallowed characters")
  ```

  What goes wrong:
  - Both `Tags.validate_tag("")` and `Tags.add("")` accept the empty string `""` in `r43`.
  - As noted in `BaseVM.on_domain_load_remove_empty_tag` (`qubes/vm/__init__.py:387-388`), `admin.vm.tag.Remove` through standard qrexec/client tooling cannot remove an empty tag once added, so the empty tag remains persisted in `qubes.xml` and listed as a blank line in `admin.vm.tag.List` until `qubesd` restarts (when `on_domain_load_remove_empty_tag` cleans it up on `domain-load`).
  - Furthermore, `Tags.validate_tag` raises raw `ValueError` instead of a `QubesException` subclass (`QubesInvalidTagError` in `r44`), so invalid tag inputs hit the generic `except Exception:` path in `QubesDaemonProtocol.respond` (`qubes/api/__init__.py:399-408`), logging full tracebacks and abruptly aborting the RPC transport.
  - Note: checked `qrexec` policy parser (`qubes-core-qrexec/qrexec/policy/parser.py:567-589` and `tests/policy_parser.py:273-275,300-302`): `@tag:` with empty tag is rejected by policy syntax validation, so an empty tag does not match any policy rule or grant extra qrexec privileges.
- **Preconditions under Qubes OS defaults & unverified assumptions:**
  - Requires `admin.vm.tag.Set` permission (granted by default only to `dom0` and temporarily to `@tag:backup-restore-mgmt` targeting `@tag:backup-restore-in-progress` during paranoid restore).
  - Security impact is low (data/state integrity nuisance and unhandled-exception transport abort; no privilege escalation or policy bypass).
- **Decisive observation for verification:**
  Call `admin.vm.tag.Set` on a target VM with empty argument (`b""` or `b"+"`). On `r43`, `Tags.validate_tag("")` and `Tags.add("")` succeed and `"" in vm.tags` becomes `True` (persisted as `<tag name=""/>`); on `r44`, `Tags.validate_tag("")` raises `QubesInvalidTagError("tag cannot be empty")` (see `r44/qubes-core-admin/qubes/tests/api_admin.py:3920-3929` `test_562_tag_set_invalid_empty`). Note that even in `r44`, `Tags.add("")` itself (`r44/qubes-core-admin/qubes/vm/__init__.py:209-217`) still lacks an `if not elem:` guard (it only checks `any(i not in allowed_chars for i in elem)`), relying on callers to call `Tags.validate_tag` first.
- **Duplicate check (`history.tsv` and `ref/tracker/`):**
  - **Already fixed upstream in `r44`** for `Tags.validate_tag` by commit `4eb433c1e908e4ba717351d078defdabf306aff8` (`"Prohibit empty tags and labels"`, Ben Grande, 2026-03-12, recorded in `ref/tracker/work/STYLE-CORE-ADMIN/data/commits-qubes-core-admin.csv:306`), and `BaseVM.on_domain_load_remove_empty_tag` was added in commit `db27ccb5b4084d91c8a55a1678acb8fa05ee7446` (which WAS backported to `r43`, whereas the `validate_tag` non-empty check was NOT backported to `r43`).
  - Not listed in `history.tsv` or `ref/tracker/advisories/`.
- **Status in `r44`:**
  - `Tags.validate_tag("")`: **FIXED in `r44`** (`r44/qubes-core-admin/qubes/vm/__init__.py:229-234` checks `if not tag:` and raises `QubesInvalidTagError`).
  - `Tags.add("")`: **STILL ACCEPTS `""` in `r44`** (`r44/qubes-core-admin/qubes/vm/__init__.py:209-217` still uses `if any(i not in allowed_chars for i in elem):`), though `admin.vm.tag.Set` calls `validate_tag` first and `BaseVM.load_extras` is cleaned by `on_domain_load_remove_empty_tag`.
- **Cross-repo variant check (`qubesidx.py similar` & `query`):**
  - `similar r43:qubes-core-admin/qubes/vm/__init__.py:Tags.validate_tag` and `query "validate tag empty string allowed characters"` checked hits:
    - `qubes-core-admin/qubes/vm/__init__.py:Tags.add` (`178-186` in `r43`, `209-217` in `r44`) — same vacuous `any(...)` check on empty string in both trees.
    - `qubes-core-admin/qubes/api/admin.py:QubesAdminAPI.vm_tag_get/set/remove` (`612-645`) — all rely directly on `Tags.validate_tag`.
    - `qubes-core-admin/qubes/utils.py:validate_label_name` (`556-568` in `r44`) and `qubes-core-admin/qubes/api/admin.py:_validate_feature_name` (`105-114` in `r44`) — `r44` explicitly rejects empty names there.
- **Confidence:** `low` as a standalone security finding (confirmed functional/validation defect in `r43` missing backport from `r44`, reachable via paranoid restore / delegated admin, but no privilege escalation or policy bypass demonstrated).
