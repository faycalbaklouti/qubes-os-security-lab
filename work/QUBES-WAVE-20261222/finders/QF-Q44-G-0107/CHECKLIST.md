# Bug-Class Verification Sweep — Chunk Q44-G-0107

Files audited:
- `qubes-core-admin/qubes/api/internal.py:1-470` (13 functions)
- `qubes-core-admin/qubes/api/misc.py:1-184` (4 functions)

## (a) C Memory & Integer Safety
- **Scope**: Both files are pure Python; no C buffers, pointer arithmetic, or format strings.
- **Integer parsing checked**:
  - `qubes/api/internal.py:231` (`QubesInternalAPI.vm_volume_import`): calls `self.validate_number(untrusted_payload, name="size of new data")` (`qubes/api/__init__.py:356-378`), which checks `bytes`, ASCII digits only, `< 20` digits, no negative values, and no leading zeros. However, `requested_size == 0` is accepted at the API layer (rejected by LVM `lvcreate` in `storage/lvm.py`, accepted by `storage/file.py:436` / `storage/reflink.py:378` for authorized volume-import callers).
  - `qubes/api/misc.py:140-146` (`QubesMiscAPI.qubes_notify_updates`): validates `untrusted_update_count = untrusted_payload.strip()` with `bytes.isdigit()` (ASCII digits only) and calls `int(untrusted_update_count)` **without** a digit-length cap. Because `QubesDaemonProtocol.buffer_size = 65536` (`qubes/api/__init__.py:381`), any `@anyvm` guest can send `>4300` ASCII digits and trigger Python 3.11+'s `ValueError: Exceeds the limit (4300 digits) for integer string conversion`, causing an unhandled-exception traceback and connection abort in `qubesd` (caught by `QubesDaemonProtocol.respond`, `qubes/api/__init__.py:528-538`, does not crash `qubesd`). **Duplicate**: already documented in `/srv/lanes/qubeswave/ref/tracker/audit/phase1/core-admin.md:89-96` (`LOW`).
  - Checked `qubes-core-qrexec/daemon/qrexec-daemon.c:661-680` for `default_user` length when `boot-mode.default-user.*` is set up to `QDB_MAX_DATA` (3071 bytes) via `qubes.FeaturesRequest`: `qrexec-daemon` streams `default_user` directly over vchan without a fixed-size stack copy (`libvchan_send(vchan, default_user, send_len)`). Clean.

## (b) Shared Memory & Double-Fetch / QubesDB TOCTOU
- **`qubes/api/misc.py:56-63` (`QubesMiscAPI.qubes_features_request`) — FINDING (`LEAD Q44-G-0107-05`)**:
  - Calls `keys = self.src.untrusted_qdb.list(prefix)` at line 56, then reads each key via `self.src.untrusted_qdb.read(key).decode("ascii", errors="strict")` at lines 59-61.
  - Because the guest can concurrently remove keys in `/features-request/` over vchan between `list()` and `read()`, `qdbpy_read()` (`qubes-core-qubesdb/python/qubesdb.c:100-113`) returns `None` on `ENOENT`, raising an unhandled `AttributeError: 'NoneType' object has no attribute 'decode'` inside `qubesd` (caught by `QubesDaemonProtocol.respond`, logging a full traceback and aborting the connection).
  - By contrast, `qubes_notify_tools` (`misc.py:101-104`) explicitly checks `if untrusted_value:` before decoding.
- **`qubes/api/internal.py:227-273` (`vm_volume_import` / `vm_volume_import_end`)**:
  - `vm_volume_import` checks `self.dest.is_halted()` at line 227, then returns `size path` to `/etc/qubes-rpc/admin.vm.volume.Import` which streams `dd` outside `qubesd`; `vm_volume_import_end` (lines 252-291) does not re-check `self.dest.is_halted()` before calling `self.dest.storage.import_data_end(self.arg, success=success)`.
  - Verified against all storage drivers (`lvm.py:587,651,805`, `zfs.py:2381,2650`, `reflink.py:261`, `file.py:429-469`): LVM and ZFS block `start()` during an import (`abort_if_import_in_progress()`), and `file-reflink` removes incomplete imports in `start()`; only legacy `file` pool allows starting the VM mid-import. **Duplicate**: already verified as a legacy `file`-pool reliability bug (`no security impact demonstrated`) in `/srv/lanes/qubeswave/ref/tracker/verification/verified-patches/post-saturation/reviews/verify-fable-p6.md:214-224`.

## (c) Path, Filename & Filesystem Safety
- **`qubes/api/misc.py:54-75` (`QubesMiscAPI.qubes_features_request`) — FINDING (`LEAD Q44-G-0107-01`)**:
  - QubesDB `verify_path()` (`qubes-core-qubesdb/daemon/db-cmds.c:38-72`, lines 61-64) allows `/`, `:`, and `@` in QubesDB paths under `/features-request/`.
  - `misc.py:58-75` strips `/features-request/` and validates `untrusted_value`, but performs **no** character validation on `untrusted_key`, allowing any `@anyvm` qube to inject feature names containing `/`, `:`, or `@` (via `supported-rpc.*=1` in `qubes/ext/supported_features.py:76-106`, or via `supported-feature.*`, `supported-service.*`, `boot-mode.*` from TemplateVM/StandaloneVM).
  - Checked `qubes/ext/services.py:36-66,114-129`: `service.*` features reject `/` in `on_domain_feature_pre_set`, and `supported-service.*` is never used as a dom0 filesystem path, so no dom0 path traversal occurs via `supported-service.*`; the impact is Admin API management DoS and unremovable poisoned features (`AbstractQubesAPI.__init__` and `_validate_feature_name` reject `/`, `:`, `@`).
- **`qubes/api/internal.py:33,316,401-403` (`PREVIOUSLY_PAUSED`)**:
  - `PREVIOUSLY_PAUSED = "/run/qubes/previously-paused.list"` lives inside root-owned dom0 `/run/qubes/`; `suspend_pre` writes VM names and `suspend_post` reads and unlinks it. Not writable by untrusted guests. Clean.
- **`qubes/api/internal.py:238-249` (`vm_volume_import`)**:
  - `path` comes from dom0 storage pool drivers using validated `vm.name` and `self.arg` (validated in `self.dest.volumes.keys()`), and `self.enforce(" " not in path)` (`internal.py:239`) prevents whitespace-delimited field splitting in `"{} {}".format(size, path)`. Clean.

## (d) Protocol Framing & Escaping
- **`qubes/api/misc.py:56-75` (`QubesMiscAPI.qubes_features_request`) — FINDING (`LEAD Q44-G-0107-01`)**:
  - Unvalidated `untrusted_key` allows `/`, `:`, `@` to enter `vm.features`, breaking the Admin API wire/argument contract (`qubes/api/__init__.py:209` `_allowed_arg_chars = ascii_letters + digits + "-+_."` and `qubes/api/admin.py:111` `_validate_feature_name`), while `admin.vm.feature.List` (`admin.py:1405`) outputs the poisoned key.
- **`qubes/api/misc.py:68` (`safe_set`) into `boot-mode.default-user.*`**:
  - `safe_set = string.ascii_letters + string.digits + "-.,_= "` permits `-` and spaces; verified `qubes/vm/qubesvm.py:2317-2325,2367-2373` passes `"{}:...".format(user, ...)` to `qrexec-client` without `--`. Verified in `qubes-core-qrexec/daemon/qrexec-client.c:188-260`: because that formatted string is the sole trailing argument, a leading `-l ...` consumes the last `argv` element so `optind >= argc` at line 258 and `qrexec-client` exits via `usage()` without calling `do_exec()`. No dom0 code execution; only self-DoS if a StandaloneVM/TemplateVM breaks its own `boot-mode.default-user.*`.
- **`qubes/api/internal.py:187-188` (`getsysteminfo`)**:
  - Uses `json.dumps(system_info)` on dict of strings/lists/bools/None; no manual JSON formatting. Clean.
- **`qubes/api/internal.py:249` and `284-291` (`vm_volume_import` / `vm_volume_import_end`)**:
  - `size` is a validated non-negative integer, `path` has no spaces (`internal.py:239`), and `admin.vm.volume.Import:55-65` parses with `read -r -d ' ' size` and `read -r -d '' path`. `ImportEnd` receives status generated only by dom0 wrapper `/etc/qubes-rpc/admin.vm.volume.Import:92-104` over dom0-only `/var/run/qubesd.internal.sock`. Clean.

## (e) Command & Option Injection (Shell/C/Python)
- **`qubes/api/internal.py:331-338, 434-441` (`suspend_pre` / `suspend_post`)**:
  - Calls `vm.run_service("qubes.SuspendPreAll" / "qubes.SuspendPostAll", user="root", ...)`, which uses `asyncio.create_subprocess_exec` (`qubes/vm/qubesvm.py:2317`) with static service name and `user="root"` (no shell, no guest-controlled arguments). Clean.
- **RPC wrappers (`/etc/qubes-rpc/qubes.FeaturesRequest`, `qubes.NotifyTools`, `qubes.NotifyUpdates`, `admin.vm.volume.Import`)**:
  - All quote `"$QREXEC_REMOTE_DOMAIN"`, `"$QREXEC_REQUESTED_TARGET"`, `"$1"`, `"$path"`, `"$size"`; `dd` uses `of="$path"` (safe from leading-dash option parsing). Clean.

## (f) Policy, Authorization & State Machine
- **Socket & decorator checks**:
  - `/var/run/qubesd.internal.sock` and `/var/run/qubesd.misc.sock` are created with umask `0o007` and group `qubes` (`qubes/api/__init__.py:632-655`), reachable only by dom0 `root:qubes`.
  - Every `@qubes.api.method` in `internal.py` and `misc.py` sets explicit `dest_adminvm`, `wants_arg`, and `wants_payload` (upgraded from `no_payload=True` in `r43`).
  - `internal.GetSystemInfo`, `internal.SuspendPre`, `internal.SuspendPost` have no guest-facing qrexec RPC wrappers.
  - `internal.vm.volume.ImportBegin` (`internal.py:216-225`) fires `admin-permission:admin.vm.volume.Import[WithSize]` on `self.src` before modifying storage.
- **`qubes/api/internal.py:103-108` (`SystemInfoCache.register_events`) — FINDING (`LEAD Q44-G-0107-03`)**:
  - `SystemInfoCache.register_events(app)` only registers `domain-add` and `domain-delete` on `app`, and `qubes/ext/gui.py:132-143` only handles `property-set:default_guivm` (omitting `property-reset:default_guivm`). Resetting `default_guivm` (`qubes-prefs -D default_guivm`) fires only `property-reset:default_guivm` (`qubes/__init__.py:310-340`), leaving `SystemInfoCache` serving the old `sys-gui` so `qrexec-policy-exec` (`qrexec_policy_exec.py:64,133,404`) continues routing qrexec `ask` authorization prompts to the removed `sys-gui`.
  - **Non-security functional bug noted**: `SystemInfoCache.vm_events` (`internal.py:39-66`) also omits `domain-paused`, `domain-unpaused`, `domain-suspended`, `domain-resumed`, and `domain-start-failed`, so `power_state` in `SystemInfoCache` can go stale across pause/unpause/suspend/resume (affecting `autostart=no` qrexec rules in `qrexec/policy/parser.py:1134`). Verified not a security bypass (`qrexec-client` does not unpause a paused VM; stale `"Paused"` causes false deny rather than unauthorized allow).
- **`qubes/api/internal.py:306-308` (`suspend_pre` preload cleanup race)**:
  - `qube.remove_preload_excess(0, reason="system wants to suspend")` schedules `asyncio.ensure_future(dispvm.cleanup())` without awaiting it, racing with `qubes.SuspendPreAll` and `vm.suspend()`. **Duplicate**: already documented in `/srv/lanes/qubeswave/ref/tracker/verification/adversarial-review/04-cross-software-interactions.md:364-366`.
- **`qubes/api/misc.py:150-175` (`qubes_notify_updates`)**:
  - Uses `qubes.vm.qubesvm.get_active_template()` (R4.4 deferred template fix), walks up to the nearest `updateable` template, ignores non-updateable VM `count == 0`, ignores running templates, and ignores VMs with `outdated_volumes`. Template chains are acyclic by construction in `qubes.vm.mix.dvmtemplate`/`AppVM`. Clean on authorization semantics (AppVM hinting updates for its halted template is by design).

## (g) Network & Firewall
- Not directly applicable: neither `qubes/api/internal.py` nor `qubes/api/misc.py` configures interfaces, routes, DNS, conntrack, or nftables/iptables rules.
- Cross-checked `internal.SuspendPost` (`internal.py:385-470`) against historical firewall expiry on resume: tracked in open PR `QubesOS/qubes-core-admin#1036` (`Drop expired firewall rules on resume`).

## (h) Error Paths & Resource Exhaustion
- **`qubes/api/misc.py:79, 124, 162, 175` (`qubes_features_request`, `qubes_notify_tools`, `qubes_notify_updates`) — FINDING (`LEAD Q44-G-0107-02`)**:
  - `qubes_features_request` (`misc.py:79`) and `qubes_notify_tools` (`misc.py:124`) unconditionally call synchronous `self.app.save()` (full `qubes.xml` XML serialization + two blocking `fsync()` calls at `qubes/utils.py:244,261` on `qubesd`'s single-threaded asyncio event loop) even on empty QubesDB requests with zero state changes; `qubes_notify_updates` (`misc.py:162,175`) likewise calls `self.app.save()` on every call with `count > 0` from any non-outdated AppVM/DispVM. All three are `@anyvm -> dom0 allow` by default (`90-default.policy:25,28,45`), allowing persistent `qubesd` event-loop stall and dom0 disk-I/O DoS (and completely bypassing `#1023`'s entry-count cap).
- **`qubes/api/misc.py:56` (`qubes_features_request` unbounded key count)**:
  - No cap on `len(keys)` from `untrusted_qdb.list("/features-request/")`. **Duplicate**: already submitted as open PR `QubesOS/qubes-core-admin#1023` (`[open/bug:low] Limit the number of features in qubes.FeaturesRequest`).
- **`qubes/api/internal.py:346-359, 450-462` (`suspend_pre`, `suspend_post`) — FINDING (`LEAD Q44-G-0107-04`)**:
  - `asyncio.wait_for(p.wait(), qubes.config.suspend_timeout)` cancels only `p.wait()` on timeout and never calls `p.terminate()`/`p.kill()`, leaking live dom0 `qrexec-client` subprocesses, FDs, and `qrexec-daemon` client/vchan slots whenever an untrusted guest hangs `qubes.SuspendPreAll` or `qubes.SuspendPostAll`.
- **`qubes/api/internal.py:415-419` (`suspend_post`)**:
  - `await asyncio.wait(coros)` never calls `coro.result()`, silently dropping exceptions from `vm.resume()` (minor dom0 logging/error-handling bug, not cross-boundary security).
- **`qubes/api/internal.py:272-282` (`vm_volume_import_end`)**:
  - Properly fires `domain-volume-import-end` with `success=False` in the `except:` block before re-raising. Clean.

## (i) Historical QSB & Duplicate Check
Searched `/srv/lanes/qubeswave/history.tsv` and `/srv/lanes/qubeswave/ref/tracker/`:
- `QSB-066` (XML injection into libvirt domain config): checked `misc.py:68` `safe_set` (no `<>&"'`) and `qubes/app.py` Jinja autoescape — no XML injection regression.
- `QubesOS/qubes-core-admin#1022` (`api/admin: do not send features-request on admin.Events`): covers `admin.Events` broadcasting `features-request` fired by `misc.py:77,121`.
- `QubesOS/qubes-core-admin#1023` (`Limit the number of features in qubes.FeaturesRequest`, `EXP-U7`): caps `len(keys) <= 1024` in `misc.py:56`; **does NOT** fix unvalidated `untrusted_key` (`LEAD-01`), unconditional `self.app.save()` (`LEAD-02`), or `read(key)` `NoneType` TOCTOU (`LEAD-05`).
- `QubesOS/qubes-core-admin#1036` (`Drop expired firewall rules on resume`): touches `internal.SuspendPost` for firewall rule expiry; unrelated to `LEAD-04`.
- `tracker/audit/phase1/core-admin.md:89-96`: already notes `misc.py:145` >4300-digit `ValueError` in `qubes_notify_updates` (not re-filed as a new lead).
- `tracker/verification/verified-patches/post-saturation/reviews/verify-fable-p6.md:214-224`: already covers missing `is_halted()` in `vm_volume_import_end` (legacy `file` pool reliability bug only).
- `tracker/verification/adversarial-review/04-cross-software-interactions.md:364-366` and `03-gpt62-astra-cross-component-invariants.md:248-250`: already cover unawaited `remove_preload_excess(0)` in `suspend_pre` and `52qubes-pause-vms` `tr` exit-code masking; **do NOT** cover unkilled timed-out `qrexec-client` subprocesses (`LEAD-04`) or `SystemInfoCache` `property-reset:default_guivm` staleness (`LEAD-03`).
