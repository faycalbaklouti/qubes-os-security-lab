# QUBES-SKIP-HI-2-NEON — Triage Summary (Rows 37..72)

**Status:** Intermediate deduplication and live-queue triage (`needs-second-family-or-live`).
**Important:** This pass uses the same model family as the finder. Every surviving lead below is marked `needs-second-family-or-live` and is **NOT** a final cross-family verdict; each requires independent second-family review and/or live Qubes OS verification before any upstream submission or claim.

## Exact Counts (36/36 Triaged)

| Verdict | Count | Rows (`skipped-hi-nodup.tsv` 1-indexed data rows) |
|---|---:|---|
| `queue-p1-sec` | 4 | 37, 47, 48, 67 |
| `queue-p2-sec` | 6 | 39, 40, 53, 54, 68, 71 |
| `bug-note` | 1 | 66 |
| `duplicate` | 25 | 38, 41, 42, 43, 44, 45, 46, 49, 50, 51, 52, 55, 56, 57, 58, 59, 60, 61, 62, 63, 64, 65, 69, 70, 72 |
| `refuted` | 0 | — |
| **Total** | **36** | **37..72** |

Sources checked for every row:
- Source trees (read-only): `<lanes>/qubeswave/trees/r43/` and `<lanes>/qubeswave/trees/r44/`
- Deduplication corpus: `<lanes>/qubeswave/live-qubes-queue.tsv`, `<lanes>/tracker-push/docs/submissions.md`, `<lanes>/qubeswave/history.tsv`, all 12 `QUBES-HARNESS-BATCH1..12` dirs, all 18 `QUBES-CLAIM-AUDIT-*` dirs, and tracker advisories/audits under `<lanes>/tracker-push/`.

---

## Priority 1 Security Leads (`queue-p1-sec`: 4)

All 4 items below are **`needs-second-family-or-live`**.

### 1. Row 37 — `Q43-D-0006-02` (`qubes-gui-daemon/gui-daemon/xside.c:2995`) — `needs-second-family-or-live`
- **Trees affected:** `r43` (yes) and `r44` (yes — byte-identical `handle_create` at `r44:3249-3307`, `should_keep_on_top` at `r44:3746-3775`, `restack_windows` at `r44:3780-3831`).
- **Attacker:** Any compromised default GUI AppVM or DispVM with control of its own GUI vchan.
- **Control:** Arbitrary volume of 36-byte `MSG_CREATE` frames with unique `uint32_t` remote window IDs (unmapped 1x1 windows never reparented by `xfwm4`, remaining direct children of dom0's shared `g->root_win`).
- **Boundary:** `guest -> dom0/GuiVM shared Xorg & peer qubes' qubes-guid` (plus potential lock-screen restack bypass).
- **Precondition:** Completely default Qubes OS 4.3 and 4.4; zero user interaction beyond a peer qube mapping any override-redirect popup (menu/dropdown/tooltip) or the screen locker running.
- **Exact vulnerable code:**
  - `r43 xside.c:2995-3053` (`r44:3249-3307`): `handle_create()` has zero window-count cap (`windows_count_limit` in `guid.conf:67` is commented out and unimplemented anywhere in `xside.c`). Each `MSG_CREATE` calls `mkwindow()` -> `XCreateWindow(g->display, g->root_win, ...)`.
  - `r43 xside.c:3492-3577` (`r44:3746-3831`): When any peer qube maps an override-redirect popup, `restack_windows()` calls `XQueryTree(g->display, g->root_win, ..., &children_list, &children_count)` and loops `should_keep_on_top()` calling synchronous `XGetWindowAttributes()` on every child below the popup.
  - At `N >= 65,536` root children (well within one X11 client's 20–21 bit XID space), X11 `xQueryTreeReply.nChildren` is a 16-bit `CARD16`, creating a risk of either `BadAlloc` / fatal libX11 reply-length wire desync crashing other qubes' `qubes-guid`, or wrapped/truncated `nChildren` causing `restack_windows()` to miss the screensaver window and leave popups above the lock screen, alongside dom0 Xorg memory growth.
- **Live verification needed (`needs-second-family-or-live`):** Test on live Fedora 41 dom0 Xorg (`xorg-x11-server-Xorg` 21.1.x) at `N = 20,000` and `N = 65,536` unmapped `MSG_CREATE` windows from a throwaway qube while a peer qube opens a normal popup and while `xfce4-screensaver` is locked; observe exact `ProcQueryTree` behavior (`nChildren` wrap vs `BadAlloc`), peer `qubes-guid` latency/exit, and lock-screen stacking.

### 2. Row 47 — `Q43-D-0019-01` (`qubes-core-qrexec/daemon/qrexec-daemon.c:1753`) — `needs-second-family-or-live`
- **Trees affected:** `r43` (yes) and `r44` (yes — byte-identical `main()` at `r44:1746-1812` and `handle_agent_restart()` at `r44:1594-1664`).
- **Attacker:** Any compromised guest with control of its port-512 control vchan and XenStore vchan nodes, **even if every qrexec policy for that qube is `deny`**.
- **Control:** Shared vchan ring contents (`MSG_HELLO` + up to 256 `MSG_TRIGGER_SERVICE3` frames), `srv_live`, XenStore vchan server recreation, and interdomain event-channel notifications (`fds[0]`).
- **Boundary:** `guest -> dom0` (`qrexec-daemon`, shared `qubesd.service` cgroup `TasksMax` / dom0 user `RLIMIT_NPROC`, and peer qubes' `qrexec-daemon`).
- **Precondition:** Completely default Qubes OS 4.3 and 4.4, zero user interaction, no allowed qrexec services needed.
- **Exact vulnerable code:**
  - `r43 qrexec-daemon.c:1753-1756, 1769-1770, 1785` (`r44:1746-1749, 1762-1763, 1778`): `main()` permanently blocks `SIGCHLD` and calls `reap_children()` only at line `1770` when `child_exited != 0` (the sole call site in the daemon).
  - `libqrexec/txrx-vchan.c:32-49` (`ppoll_vchan`): On Linux, `ppoll(2)` polls FDs first; if `fds[0]` (`libvchan_fd_for_select(vchan)`) is already readable, `ppoll` returns `ret > 0` immediately and restores the blocked `SIGCHLD` mask before returning to userspace, so pending `SIGCHLD` is never delivered and `child_exited` stays `0`.
  - Compounded with `handle_agent_restart()` (`r43:1628-1632`, `r44:1620-1625`, separately tracked as `Q44-G-0031-01` / `ADV:25:199`) clearing `policy_pending[i].pid = 0` without reaping, each disconnect/reconnect cycle can leak up to 256 unreaped dom0 zombies until `qubesd.service` `TasksMax` or dom0 user `RLIMIT_NPROC` fails `fork()` in `qubesd` and kills innocent peer qubes' `qrexec-daemon` (`fork() == -1 -> exit(1)` at `:1297-1299`). Distinct root cause (`main()` `SIGCHLD` starvation) from `Q44-G-0031-01` and `#11399`/`#256`.
- **Live verification needed (`needs-second-family-or-live`):** Verify live Xen `/dev/xen/evtchn` `POLLIN` timing across reconnect cycles on Qubes OS 4.3/4.4 dom0 and measure `qubesd.service` cgroup `pids.current` / `TasksMax` and zombie count growth past 256 under a throwaway qube.

### 3. Row 48 — `Q43-D-0030-03` (`qubes-core-qrexec/qubes-rpc-dom0/qubes.WaitForSession:30`) — `needs-second-family-or-live`
- **Trees affected:** `r43` (yes) and `r44` (**no** — `qubes-rpc-dom0/qubes.WaitForSession` was deleted in `r44` and replaced by `qubes-rpc-base/qubes.WaitForSession`, which calls `systemctl --user --wait is-system-running` once instead of polling `/run/qubes/guid-running.<domid>`).
- **Attacker:** Any compromised default qube on Qubes OS 4.3 (any headless or non-dom0-GuiVM qube directly, or any default GUI qube after triggering `qubes-guid` exit via an unknown GUI msg at `xside.c:4120` to unlink `/run/qubes/guid-running.<domid>`).
- **Control:** Frequency of `qubes.WindowIconUpdater` qrexec calls, absence of `/run/qubes/guid-running.<domid>`, `MSG_CONNECTION_TERMINATED` port release, and control-vchan reconnect timing.
- **Boundary:** `guest -> dom0` (`qubesd.service` PIDs / `TasksMax` and dom0 CPU fork storm).
- **Precondition:** Completely default Qubes OS 4.3 (`90-default-gui-daemon.policy:14` sets `qubes.WindowIconUpdater * @anyvm dom0 allow`; `qubes.WindowIconUpdater.config:1` sets `wait-for-session=1`).
- **Exact vulnerable code:**
  - `r43 qrexec-daemon-common.c:372-414, 526`: `run_qrexec_to_dom0()` calls `wait_for_session_maybe()` before opening `data_vchan`, forking `/etc/qubes-rpc/qubes.WaitForSession` and blocking indefinitely in `waitpid()`.
  - `r43 qubes-core-qrexec/qubes-rpc-dom0/qubes.WaitForSession:30-41`: loops `while true; do [ -f "$guid_running" ] && break; [ -e "$qrexec_id_sock" ] || exit 1; sleep 0.5; done` with no timeout, no GUI-enabled check, and path-only socket check.
  - Even in a single batch without reconnects, one qube pins ~250 `qrexec-daemon` children + ~250 `bash` waiters spawning ~500 `sleep 0.5` forks/sec in dom0 indefinitely. Combined with `MSG_CONNECTION_TERMINATED` and fast `handle_agent_restart()` (`< 0.5s`), path-only `[ -e "$qrexec_id_sock" ]` allows waiters to survive socket recreation and accumulate unboundedly past 256 inside `qubesd.service`.
- **Live verification needed (`needs-second-family-or-live`):** On live Qubes OS 4.3.2 dom0 with a throwaway headless (or killed-`qubes-guid`) qube, invoke `K` concurrent `qubes.WindowIconUpdater` calls and verify persistent `bash /etc/qubes-rpc/qubes.WaitForSession` + `sleep 0.5` processes and survival across a fast control-vchan reconnect.

### 4. Row 67 — `Q43-D-0087-01` (`qubes-core-admin/qubes/vm/mix/dvmtemplate.py:478`) — `needs-second-family-or-live`
- **Trees affected:** `r43` (yes) and `r44` (yes — `r44 dvmtemplate.py:242-270, 517-600`, `r44 ext/admin.py:30-35`, `r44 85-admin-backup-restore.policy:18,20`).
- **Sibling note:** `r43` twin of `skipped-hi-nodup.tsv` row 27 (`Q44-G-0140-01`) — consolidate into one live verification task when merging `HI-1` and `HI-2`. Distinct from `Q44-G-0087-01` / `phase1 L2` / `VAR-13` (4300-digit `int()` conversion error), `ADV:20 H02-05` (only tested `preload-dispvm-max=1`), and `Q44-G-0090-01` (normal `@dispvm` random collisions).
- **Attacker:**
  1. Compromised paranoid-mode backup-restore disposable (`@tag:backup-restore-mgmt`, default `85-admin-backup-restore.policy:5,15,17`), OR
  2. Compromised delegated `admin-local-rwx` qube (granted `property.Set`/`feature.Set` on its scoped VMs without `admin.vm.CreateDisposable` or `admin.vm.Start`).
- **Control:** `template_for_dispvms=True`, `memory=1` (1 MiB accepted by `_setter_positive_int`), and unbounded ASCII digit string `preload-dispvm-max` (e.g., `10000`).
- **Boundary:** `backup-restore-mgmt / delegated admin-local-rwx -> dom0` (`qubesd`, dom0 storage, system-wide 7-day `dispid` pool, and `CreateDisposable`/`Start` qrexec policy).
- **Precondition:** Default Qubes OS 4.3/4.4 when user runs `qvm-backup-restore --paranoid-mode` on an untrusted backup, OR opt-in delegated `admin-local-rwx` policy.
- **Exact vulnerable code:**
  - `r43 ext/admin.py:30-35` (`r44:30-35`): `PROHIBITED_FEATURES` omits `preload-dispvm-max`.
  - `r43 dvmtemplate.py:241-269, 478-560` (`r44:242-270, 517-600`): `on_feature_pre_set_preload_dispvm_max` enforces no upper bound; `on_feature_set_preload_dispvm_max` immediately schedules `domain-preload-dispvm-start`; `on_domain_preload_dispvm_used` computes `can_preload = min(int(available_memory / (self.memory * 1024**2)), want_preload)` and runs `await asyncio.gather(*[DispVM.from_appvm(self, preload=True) for _ in range(can_preload)])` without checking `backup-restore-in-progress` or capping fan-out.
  - **Source-verified clarification on paranoid-restore boot:** `DispVM.__init__` (`r43 dispvm.py:405`, `r44:451`) copies `self.tags.update(template.tags)`, so `backup-restore-in-progress` IS inherited and `BackupRestoreExtension.on_domain_pre_start` (`backup_restore.py:33-40`) DOES block `dispvm.start()` during restore (no unauthorized VM code execution during restore). However, `DispVM.gen_disposable` (`r43 dispvm.py:830-842`) still executes `add_new_vm()`, `mark_preload()`, `await dispvm.create_on_disk()`, and `app.save()` `can_preload` times in parallel **before** `dispvm.start()` fails, and `DispVM.start` (`:1009`) deletes each failed DispVM into `app.domains._recent_dispids` (`app.py:457,570`, 7-day retention over `max_dispid = 10000`), causing a dom0 storage/`qubesd` storm and 7-day system-wide DispVM `LookupError` DoS.
  - For a delegated `admin-local-rwx` caller without `backup-restore-in-progress` (and without `CreateDisposable`/`Start` policy), `dispvm.start()` is NOT blocked, yielding an actual **`CreateDisposable`/`Start` policy bypass** and parallel Xen domain boot storm.
- **Live verification needed (`needs-second-family-or-live`):** Test with a bounded safe value (e.g., `preload-dispvm-max=20`, `memory=1`) on a `backup-restore-in-progress` AppVM and a non-restore `admin-local-rwx` AppVM on live Qubes OS 4.3/4.4; verify parallel `DispVM` disk creation, `_recent_dispids` growth, and `CreateDisposable`/`Start` bypass.

---

## Priority 2 Security Leads (`queue-p2-sec`: 6)

All 6 items below are **`needs-second-family-or-live`**.

### 5. Row 39 — `Q43-D-0010-03` (`qubes-gui-daemon/qubesguidaemon/mic.py:213`) — `needs-second-family-or-live`
- **Trees affected:** `r43` (yes) and `r44` (yes — `r44 mic.py:206-242` identical).
- **Attacker & precondition:** Compromised opt-in separate AudioVM (`sys-audio`) while admin switches a running qube's `audiovm` or global `default_audiovm` (e.g., revoking `sys-audio` back to `dom0`).
- **Control & boundary:** `AudioVM (sys-audio) -> dom0 (qubesd)`. Controls `/audio-input-config/<vm>` in `sys-audio`'s own QubesDB.
- **Exact vulnerable code:** `r43 mic.py:201-233` (`r44:210-242`): writing non-ASCII (`b"\xff"`) or non-`0`/`1` ASCII raises `QubesVMError` inside `property-set:audiovm` (`:218,229`), aborting `AUDIO.on_property_set_default_audiovm` (`r43 ext/audio.py:151-158`) mid-loop (leaving remaining running qubes unmigrated with stale `audiovm-sys-audio` tags) and skipping `self.app.save()` (`admin.py:319`). Additionally, lines `201-205` warn on halted `newvalue` without returning, falling through to `newvalue.untrusted_qdb.write(...)` (`AttributeError` when `newvalue.untrusted_qdb is None`).
- **Overlap & verification note:** Shares root cause (reading `oldvalue.untrusted_qdb` during `property-set:audiovm`) with `ADV:23` (whose unmerged tracker patch removes the untrusted QubesDB read, though `ADV:23` did not report the revocation-abort `QubesVMError` or `AttributeError`). Needs live opt-in `sys-audio` test (`needs-second-family-or-live`).

### 6. Row 40 — `Q43-D-0011-02` (`qubes-gui-daemon/window-icon-updater/icon-receiver:337`) — `needs-second-family-or-live`
- **Trees affected:** `r43` (yes) and `r44` (**no** — already fixed upstream in `r44 icon-receiver:56, 367-376` via `MAX_CONNECTIONS_PER_DOMAIN = 2`, whose own comment cites single-qube memory exhaustion).
- **Attacker & precondition:** Any compromised default AppVM/DispVM on Qubes OS 4.3 (`90-default-gui-daemon.policy:14`: `qubes.WindowIconUpdater * @anyvm dom0 allow`).
- **Control & boundary:** `guest -> dom0/GuiVM` (`icon-receiver`). Controls concurrent connection count (up to `MAX_FDS = 256`) and icon header dimensions/pacing.
- **Exact vulnerable code:** `r43 icon-receiver:334-377` has zero per-domain connection cap; each task calls `retrieve_icon_for_window()` -> `Image.get_from_stream_async(reader, 2048, 2048)` -> `await reader.readexactly(width * height * 4)` (up to 16 MiB per stream, ~4 GiB total from one qube).
- **Live verification needed (`needs-second-family-or-live`):** Confirm live R4.3 `icon-receiver` RSS growth under concurrent stalled 2048x2048 streams from one throwaway qube and check whether backport of the `r44` `MAX_CONNECTIONS_PER_DOMAIN = 2` commit is warranted.

### 7. Row 53 — `Q43-D-0052-01` (`qubes-core-admin/qubes/api/__init__.py:425`) — `needs-second-family-or-live`
- **Trees affected:** `r43` (yes) and `r44` (yes — `r44 qubes/api/__init__.py:543-544, 563-577` identical).
- **Attacker & precondition:** Opt-in GuiVM (`sys-gui*`, even read-only `admin-local-ro` / `30-limit-gui-domain.policy`), management VM, or monitoring qube granted `admin.Events` or `admin.vm.Stats` (NOT reachable from a default AppVM).
- **Control & boundary:** `GuiVM / RO-Admin-API qube -> dom0 (qubesd)`. Controls stdout drain rate across up to 256 streaming connections and self-triggered event rate.
- **Exact vulnerable code:** `r43 qubes/api/__init__.py:425-426, 445-459` (`r44:543-544, 563-577`): `QubesDaemonProtocol` never overrides `pause_writing()` and never checks `self.transport.get_write_buffer_size()` before `self.transport.write(...)`, growing CPython asyncio's `_SelectorSocketTransport._buffer` unboundedly in dom0 `qubesd` once the Unix socket buffer fills under vchan backpressure.
- **Live verification needed (`needs-second-family-or-live`):** Measure real `qubesd` RSS growth over a stalled `admin.Events` / `admin.vm.Stats` qrexec stream from an opt-in RO-Admin/GuiVM test qube on live dom0.

### 8. Row 54 — `Q43-D-0056-05` (`qubes-core-admin/qubes/api/misc.py:69`) — `needs-second-family-or-live`
- **Trees affected:** `r43` (yes) and `r44` (yes — `r44 qubes/api/misc.py:80, 124, 162, 175` identical).
- **Attacker & precondition:** Any default unprivileged AppVM/DispVM/TemplateVM under completely default Qubes OS 4.3/4.4 (`90-default.policy:25,28,45`: `qubes.FeaturesRequest`, `qubes.NotifyTools`, `qubes.NotifyUpdates` are all `@anyvm dom0 allow`).
- **Control & boundary:** `guest -> dom0` (`qubesd` single-threaded asyncio event loop + dom0 disk `fsync` I/O).
- **Exact vulnerable code:** `r43 qubes/api/misc.py:69, 103, 131, 144` (`r44:80, 124, 162, 175`): all three handlers unconditionally call synchronous `self.app.save()` (full `qubes.xml` XML serialization + temp-file write + `os.fsync` + `os.rename` + dir `fsync`) even when `/features-request/` or `/qubes-tools/` is empty and zero state changed. Distinct from PR `qubes-core-admin#1023` (which only caps `/features-request/` key count at 1024).
- **Live verification needed (`needs-second-family-or-live`):** Measure `qubesd` event-loop stall, `internal.GetSystemInfo`/`qvm-ls` latency, and `/var/lib/qubes/qubes.xml` rewrite rate on live Qubes OS 4.3/4.4 under a flood of empty `qubes.NotifyTools`/`qubes.FeaturesRequest` calls from an unprivileged AppVM.

### 9. Row 68 — `Q43-D-0088-02` (`qubes-core-admin/qubes/vm/mix/net.py:353,394`) — `needs-second-family-or-live`
- **Trees affected:** `r43` (yes) and `r44` (yes — `r44 net.py:349, 390-395` identical).
- **Sibling note:** `r43` twin of `skipped-hi-nodup.tsv` row 28 (`Q44-G-0141-01`) — consolidate when merging `HI-1` and `HI-2`. (Secondary `run_service_for_stdio` OOM angle overlaps `Q44-G-0137-01` in B5; primary NetVM-kill exception propagation is distinct.)
- **Attacker & precondition:** Compromised downstream guest with `deferred-netvm-original` set (e.g., guest paused while its shared NetVM shut down, or NetVM reassigned while paused and guest unpaused before the new NetVM started) when the shared NetVM (`sys-firewall`/`sys-net`) starts.
- **Control & boundary:** `guest -> dom0 (qubesd) & shared NetVM / sibling downstream qubes`. Guest controls `/etc/qubes-rpc/qubes.WaitForNetworkUplink` exit code and runtime.
- **Exact vulnerable code:** `r43 qubes/vm/mix/net.py:346-357, 394-399` (`r44:342-353, 390-395`): `on_domain_started_net()` wraps `await vm.apply_deferred_netvm()` in `except (qubes.exc.QubesException, libvirt.libvirtError):`, which fails to catch `subprocess.CalledProcessError` (guest exits non-zero) or `asyncio.TimeoutError` (guest sleeps >10s). The uncaught exception aborts attaching remaining sibling qubes and propagates out of `domain-start` into `QubesVM.start()` (`r43 qubesvm.py:1578-1598`), whose rollback executes `await self.kill()`, **killing the starting NetVM**.
- **Live verification needed (`needs-second-family-or-live`):** On live Qubes OS 4.3/4.4 with a throwaway NetVM and two downstream qubes (one with `deferred-netvm-original` set and `qubes.WaitForNetworkUplink` exiting 1), start the NetVM and verify it is killed during startup while the sibling qube remains unattached.

### 10. Row 71 — `Q43-D-0099-02` (`qubes-desktop-linux-common/qubesappmenusext/__init__.py:74`) — `needs-second-family-or-live`
- **Trees affected:** `r43` (yes) and `r44` (yes — `r44 qubesappmenusext/__init__.py:74,81,100,107,127,155-156,184-193,269` identical).
- **Sibling note:** `r43` twin of `skipped-hi-nodup.tsv` row 32 (`Q44-G-0163-02`) — consolidate when merging `HI-1` and `HI-2`. (Underlying `run_service_for_stdio`/`run_for_stdio` unbounded buffering overlaps `Q44-G-0137-01` in B5; paranoid-restore `guivm` self-assignment and `collect_pending_tasks` lifecycle deadlock are net-new caller/policy surfaces.)
- **Attacker & precondition:** Compromised paranoid-mode backup-restore disposable (`@tag:backup-restore-mgmt`, default dom0-GUI `85-admin-backup-restore.policy:17`, NO `sys-gui` required), OR compromised opt-in GuiVM (`sys-gui*`).
- **Control & boundary:** `backup-restore-mgmt / GuiVM -> dom0 (qubesd)`. Controls `R.guivm` property on restored VM `R`, plus stdout/stderr volume, exit status, and duration of `qvm-appmenus` / `qubes.UpdateAppMenusFor` / `qubes.RemoveAppMenusFor`.
- **Exact vulnerable code:**
  - `r43 ext/gui.py:84-90` (`r44:84-90`) only checks for `guivm` cycles, and `admin.vm.property.Set+guivm` has no target authorization check (`r43 ext/admin.py` has no `property.Set` handler; `r44 ext/admin.py:68-107` blocks only `allowed_reboots_counter` and `active_template`). Thus `@tag:backup-restore-mgmt` can set `R.guivm = disp-restore` on a restored qube `R`.
  - `r43/r44 qubesappmenusext/__init__.py:174-183` (`r44:184-193`) immediately schedules `update_appmenus(R)` -> `await guivm.run_service_for_stdio(...)` (`:74`) or `await guivm.run_for_stdio(...)` (`:81`) with no timeout and no stdio cap (same for `remove_appmenus` at `:100,107`), catching only `CalledProcessError` (not `QubesVMError`).
  - `collect_pending_tasks()` (`:122-129`) awaits `asyncio.gather(*tasks, return_exceptions=True)` with no timeout, so `remove_from_disk` (`:155-156`) and `on_domain_shutdown` (`:255`, `r44:269`) hang indefinitely while `guivm` stalls the RPC.
- **Live verification needed (`needs-second-family-or-live`):** Test `R.guivm = disp-restore` under `85-admin-backup-restore.policy` on live Qubes OS 4.3/4.4 dom0 and verify immediate `update_appmenus` invocation on `disp-restore` and `qvm-remove` hang in `collect_pending_tasks()`.

---

## Tracker-Only Reliability Bug (`bug-note`: 1)

- **Row 66 — `Q43-D-0083-02` (`qubes-core-admin/qubes/vm/qubesvm.py:1698`) — `needs-second-family-or-live`**
  - **Trees affected:** `r43` (yes), `r44` (**no** — fixed upstream by commit `c4116451`, `r44 qubesvm.py:1809` `asyncio.shield(waiter)`).
  - **Source finding:** Missed `release4.3` backport of `c4116451` (prior audit skipped it assuming `_lifecycle_waiter` did not exist on `r43`, overlooking `self.__waiter`). On `r43`, `QubesVM.shutdown(wait=True)` runs unshielded `await asyncio.wait_for(waiter, timeout=timeout)` (`:1698`); if a guest ignores ACPI shutdown past `shutdown_timeout`, `self.__waiter` is cancelled. While `kill()` still executes `self.libvirt_domain.destroy()` (`:1724`) and `_domain_stopped_coro()` still fires `domain-stopped` (`storage.stop()`) and `domain-shutdown` (`:1639-1640`) before touching `self.__waiter`, lines `:1643` and `:1647` then raise double `asyncio.InvalidStateError`, preventing `self.__waiter = None` and leaving `shutdown(wait=True)`, `kill()`'s waiter/API reply, and `_ensure_shutdown_handled()` broken for that VM until `qubesd` restarts. Real reliability/backport bug without an isolation break.

---

## Deduplicated Leads (`duplicate`: 25)

| Row | `lead_id` | Location | Other tree | Duplicate of |
|---:|---|---|---|---|
| 38 | `Q43-D-0010-01` | `qubes-gui-daemon/qubesguidaemon/mic.py:139` | yes | `Q44-G-0020-02` (`QUBES-HARNESS-BATCH8`); `Q44-G-0137-01` (`QUBES-HARNESS-BATCH5` / `live-qubes-queue.tsv`) |
| 41 | `Q43-D-0011-03` | `qubes-gui-daemon/window-icon-updater/icon-receiver:313` | yes | `Q44-G-0022-02` (`QUBES-HARNESS-BATCH8` / `QUBES-CLAIM-AUDIT-B8-ASTRA`) |
| 42 | `Q43-D-0012-02` | `qubes-core-qrexec/agent/qrexec-agent-data.c:319` | yes | `Q44-G-0023-02` (`QUBES-HARNESS-BATCH4` / `QUBES-CLAIM-AUDIT-B4-ASTRA` / `live-qubes-queue.tsv`) |
| 43 | `Q43-D-0017-01` | `qubes-core-qrexec/daemon/qrexec-daemon.c:668` | yes | `Q44-G-0031-02` (`QUBES-HARNESS-BATCH3` / `QUBES-CLAIM-AUDIT-B3-ASTRA`); `QubesOS/qubes-issues#11377`; `QubesOS/qubes-core-qrexec#261`; `ADV:25` |
| 44 | `Q43-D-0017-02` | `qubes-core-qrexec/daemon/qrexec-daemon.c:241` | yes | `Q44-G-0030-01` (`QUBES-HARNESS-BATCH5` / `QUBES-CLAIM-AUDIT-B5-ASTRA` / `live-qubes-queue.tsv`) |
| 45 | `Q43-D-0018-01` | `qubes-core-qrexec/daemon/qrexec-daemon.c:1630` | yes | `Q44-G-0031-01` (`QUBES-HARNESS-BATCH5` / `QUBES-CLAIM-AUDIT-B5-ASTRA` / `live-qubes-queue.tsv`); `ADV:25-LOW` |
| 46 | `Q43-D-0018-02` | `qubes-core-qrexec/daemon/qrexec-daemon.c:1364` | yes | `Q44-G-0031-02` (`QUBES-HARNESS-BATCH3` / `QUBES-CLAIM-AUDIT-B3-ASTRA`); `QubesOS/qubes-issues#11377`; `QubesOS/qubes-core-qrexec#261`; row 43 `Q43-D-0017-01` |
| 49 | `Q43-D-0034-03` | `qubes-app-linux-usb-proxy/qubesusbproxy/core3ext.py:244` | yes | `QubesOS/qubes-app-linux-usb-proxy#66`; `QubesOS/qubes-issues#11339`; `Q44-G-0076-03` (`QUBES-HARNESS-BATCH1`); `Q43-D-0034-02` (`QUBES-HARNESS-BATCH7` / `live-qubes-queue.tsv`) |
| 50 | `Q43-D-0037-01` | `qubes-core-admin/qubes/__init__.py:438` | yes | `ADV:11-LOW-dom0-qubesd-startup-and-save-failures` (`history.tsv`); `audit/phase1/core-admin.md M3`; row 72 `Q44-S-0018-01` |
| 51 | `Q43-D-0041-01` | `qubes-core-admin/qubes/backup.py:797` | yes | `Q44-G-0093-01` (`QUBES-HARNESS-BATCH5` / `QUBES-CLAIM-AUDIT-B5-ASTRA` / `live-qubes-queue.tsv`); row 52 `Q43-D-0042-01` |
| 52 | `Q43-D-0042-01` | `qubes-core-admin/qubes/backup.py:883` | yes | `Q44-G-0093-01` (`QUBES-HARNESS-BATCH5` / `QUBES-CLAIM-AUDIT-B5-ASTRA` / `live-qubes-queue.tsv`); row 51 `Q43-D-0041-01` |
| 55 | `Q43-D-0057-02` | `qubes-core-admin/qubes/ext/admin.py:167` | yes | `Q44-G-0108-03` (`QUBES-HARNESS-BATCH5` / `QUBES-CLAIM-AUDIT-B5-ASTRA` / `live-qubes-queue.tsv`) |
| 56 | `Q43-D-0058-01` | `qubes-core-admin/qubes/ext/block.py:265` | yes | `Q44-G-0109-01` (`QUBES-HARNESS-BATCH8`); `ADV:11-LOW-dom0-qubesd-startup-and-save-failures`; `audit/phase1/core-admin.md M4` |
| 57 | `Q43-D-0058-02` | `qubes-core-admin/qubes/ext/block.py:400` | yes | `Q44-G-0109-02` (`QUBES-HARNESS-BATCH8` / `QUBES-CLAIM-AUDIT-B8-ASTRA`); `VAR-24` (`QUBES-CLAIM-AUDIT-VAR3-ASTRA`) |
| 58 | `Q43-D-0058-04` | `qubes-core-admin/qubes/ext/block.py:234` | yes | `QubesOS/qubes-core-admin#1047` (`submissions.md` / `history.tsv`); `ben-grande/qubes-core-admin#1` |
| 59 | `Q43-D-0059-01` | `qubes-core-admin/qubes/ext/gui.py:181` | yes | `Q44-G-0110-01` (`QUBES-HARNESS-BATCH8` / `QUBES-CLAIM-AUDIT-B8-ASTRA` / `live-qubes-queue.tsv`) |
| 60 | `Q43-D-0060-01` | `qubes-core-admin/qubes/ext/pci.py:507` | yes | `Q44-G-0111-01` (`QUBES-HARNESS-BATCH8` / `QUBES-CLAIM-AUDIT-B8-ASTRA`) |
| 61 | `Q43-D-0062-02` | `qubes-core-admin/qubes/qmemman/algo.py:202` | yes | `Q44-G-0114-02` (`QUBES-HARNESS-BATCH1` / `QUBES-CLAIM-AUDIT-PILOT-ASTRA` / `live-qubes-queue.tsv`) |
| 62 | `Q43-D-0063-02` | `qubes-core-admin/qubes/qmemman/systemstate.py:469` | yes | `Q44-G-0115-04` (`QUBES-HARNESS-BATCH5` / `QUBES-CLAIM-AUDIT-B5-ASTRA`) |
| 63 | `Q43-D-0063-04` | `qubes-core-admin/qubes/qmemman/systemstate.py:429` | yes | `QubesOS/qubes-core-admin#1006` (`submissions.md` / `history.tsv`) |
| 64 | `Q43-D-0064-02` | `qubes-core-admin/qubes/storage/__init__.py:709` | yes | `Q44-G-0116-02` (`QUBES-HARNESS-BATCH2` / `QUBES-CLAIM-AUDIT-B2-ASTRA` / `live-qubes-queue.tsv`) |
| 65 | `Q43-D-0083-01` | `qubes-core-admin/qubes/vm/qubesvm.py:1934` | yes | `Q44-G-0137-01` (`QUBES-HARNESS-BATCH5` / `QUBES-CLAIM-AUDIT-B5-ASTRA` / `live-qubes-queue.tsv`) |
| 69 | `Q43-D-0098-02` | `qubes-desktop-linux-common/qubesappmenus/__init__.py:367` | yes | `Q44-G-0161-03` + `Q44-G-0161-04` (`QUBES-HARNESS-BATCH3` / `QUBES-CLAIM-AUDIT-B3-ASTRA`) |
| 70 | `Q43-D-0098-03` | `qubes-desktop-linux-common/qubesappmenus/__init__.py:825` | yes | `Q44-G-0163-01` + `Q43-D-0099-01` (`QUBES-HARNESS-BATCH6` / `QUBES-CLAIM-AUDIT-B6-ASTRA` / `live-qubes-queue.tsv`) |
| 72 | `Q44-S-0018-01` | `qubes-core-admin/qubes/__init__.py:409` | yes | `ADV:11-LOW-dom0-qubesd-startup-and-save-failures` (`history.tsv`); `audit/phase1/core-admin.md M3`; row 50 `Q43-D-0037-01` |
