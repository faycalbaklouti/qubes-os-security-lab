# Triage Summary — `QUBES-SKIP-HI-1-NEON` (Rows 1..36 of `skipped-hi-nodup.tsv`)

**Scope & Caveat:** Intermediate **deduplication and live-queue triage** of rows 1..36 (1-indexed data rows) of `<lanes>/qubeswave/skipped-hi-nodup.tsv` against `<lanes>/qubeswave/trees/{r44,r43}` and all deduplication corpora (`live-qubes-queue.tsv`, `tracker-push/docs/submissions.md`, `history.tsv`, `QUBES-HARNESS-BATCH1..12`, `QUBES-CLAIM-AUDIT-*`, and `tracker-push/{advisories,audit,docs,proofs}`). Because this pass runs in the same model family as the finder, **every surviving item is marked `needs-second-family-or-live` and is NOT a final cross-family verdict**.

## Verdict Counts (36 / 36 Triaged)

| Verdict | Count | Row Indices |
|---|---:|---|
| `queue-p1-sec` | **3** | 24, 26, 27 |
| `queue-p2-sec` | **12** | 4, 5, 6, 7, 11, 12, 16, 19, 22, 23, 28, 32 |
| `bug-note` | **1** | 15 |
| `duplicate` | **20** | 1, 2, 3, 8, 9, 10, 13, 14, 17, 18, 20, 21, 25, 29, 30, 31, 33, 34, 35, 36 |
| `refuted` | **0** | (Note: Row 18 duplicates `Q43-D-0063-01`, whose `maxmem`-bypass claim was refuted in `QUBES-CLAIM-AUDIT-B6-ASTRA`; Row 27's `backup-restore-in-progress` boot sub-claim is refuted by tag inheritance at `dispvm.py:451` + `backup_restore.py:37`, while its policy-bypass and paranoid-restore `dispid`/disk-storm claims survive.) |
| **Total** | **36** | 1..36 |

---

## `queue-p1-sec` Leads (3 items — all `needs-second-family-or-live`)

### 1. Row 26 — `Q44-G-0139-02` (`qubes-core-admin/qubes/vm/remotevm.py:34`) — `needs-second-family-or-live`
- **Trees affected:** `r44=yes`, `r43=yes` (`remotevm.py:34`, `ext/relay.py:49-65`, `qrexec/policy/parser.py:854-876` / `r43:844-857`, `daemon/qrexec-daemon.c:1234-1258`).
- **Attacker & control:** Delegated Admin API caller (e.g., GuiVM or scoped management qube) granted `admin.vm.property.Set` on a `RemoteVM` (denied dom0 RPCs), controlling the `relayvm` property payload (`b"dom0"`).
- **Boundary:** `delegated Admin API caller / RemoteVM caller -> dom0`.
- **Precondition:** Opt-in `RemoteVM` configured and caller permitted `admin.vm.property.Set+relayvm` on that `RemoteVM` (plus any non-dom0 policy allowing a call to that `RemoteVM`).
- **Source-verified mechanism:** `RemoteVM.relayvm` (`remotevm.py:34-40`) omits `vmclass=QubesVM` and inherits `VMProperty`'s default `vmclass=LocalVM` (`qubes/vm/__init__.py:707`). Because `AdminVM` subclasses `LocalVM` (`adminvm.py:67`) and `ext/admin.py:37-40,67-107` does not restrict `relayvm`, `admin.vm.property.Set+relayvm` accepts `dom0`. `Relay.on_property_set` (`ext/relay.py:58-65`) adds `relayvm-dom0` and writes `/remote/<subject.name>` into `dom0.untrusted_qdb` (`adminvm.py:321-326`). On any policy-allowed call targeting the `RemoteVM`, `AllowResolution.execute` (`parser.py:854-876`) rewrites the verdict to `target=dom0`, `service={transport_rpc}+{request.target}+{request.service}{request.argument}`, which `qrexec-daemon.c:1234-1258` routes to `run_qrexec_to_dom0()`, bypassing dom0 qrexec policy (and chaining with `Q44-G-0139-01` `transport_rpc` injection for arbitrary dom0 execution).
- **Dedup check:** Distinct from `Q44-G-0139-01` (`BATCH9`, `transport_rpc` injection at `:42`), `VAR-05`/`VAR-06` (`AUDIT-VAR1`), and `ADV:20` / `qubes-core-qrexec#263`.
- **Live verification needed:** Live R4.3/R4.4 test creating a `RemoteVM`, setting `relayvm=dom0` from a scoped caller, verifying `/remote/<name>` write in dom0 QubesDB and execution of `transport_rpc` in dom0 when calling a non-dom0 service on the `RemoteVM`.

### 2. Row 27 — `Q44-G-0140-01` (`qubes-core-admin/qubes/vm/mix/dvmtemplate.py:517`) — `needs-second-family-or-live`
- **Trees affected:** `r44=yes`, `r43=yes` (`r44` `dvmtemplate.py:219-270,517-600`; `r43` `dvmtemplate.py:219-270,482-560`).
- **Attacker & control:**
  - *Boundary 1 (Admin API policy bypass):* Delegated MgmtVM/GuiVM permitted `admin.vm.feature.Set` (and/or `admin.vm.property.Set`) on a non-restoring AppVM/dvm-template while explicitly denied `admin.vm.CreateDisposable` and `admin.vm.Start`.
  - *Boundary 2 (default paranoid restore):* Untrusted backup / `@tag:backup-restore-mgmt` DispVM under shipped `85-admin-backup-restore.policy:18,20` (`admin.vm.feature.Set *` and `admin.vm.property.Set *` on `@tag:backup-restore-in-progress`), setting `memory=1`, `template_for_dispvms=True`, and `preload-dispvm-max=9999`.
- **Boundary:** `delegated Admin API caller / paranoid-restore DispVM -> dom0 (qubesd)`.
- **Precondition:** Boundary 1 requires scoped `feature.Set`/`property.Set` without `CreateDisposable`/`Start`; Boundary 2 works under default shipped `85-admin-backup-restore.policy` during `qvm-backup-restore --paranoid-mode`.
- **Source-verified mechanism & sub-claim caveat:** `on_feature_pre_set_preload_dispvm_max` (`dvmtemplate.py:242-246`) checks only `value.isdigit()` (no upper cap), and `on_feature_set_preload_dispvm_max` (`:268`) / `__on_set_dvmtemplate` (`:459-473`) asynchronously launch `on_domain_preload_dispvm_used` -> `asyncio.gather(*[DispVM.from_appvm(self, preload=True) for _ in range(can_preload)])` (`:595-600`), with `can_preload` dividing available memory by `memory` (accepting `1` MiB via `_setter_positive_int` at `qubesvm.py:110-118`, or unbounded if `qmemman_avail_mem_file` is absent).
  - Under Boundary 1 (non-restoring VM), `DispVM.gen_disposable` (`dispvm.py:1033-1042`) creates and **boots** unauthorized running `DispVM`s, bypassing `CreateDisposable` and `Start` policy.
  - Under Boundary 2 (paranoid restore), **source verification refutes the sub-claim that restored VMs actually boot**: `DispVM.__init__` copies `self.tags.update(template.tags)` (`dispvm.py:451`), so the spawned `DispVM` inherits `backup-restore-in-progress` and `BackupRestoreExtension.on_domain_pre_start` (`ext/backup_restore.py:37-40`) rejects `dispvm.start()`. However, `DispVM.gen_disposable` STILL runs `app.add_new_vm` (consuming 7-day `_recent_dispids` at `app.py:847,891-907`), `dispvm.create_on_disk()`, and `app.save()` concurrently for `can_preload` VMs before `start()` fails — bypassing `CreateDisposable` denial to cause a dom0 I/O storm and 7-day `dispid` exhaustion.
- **Dedup check:** Distinct from `Q44-G-0087-01` / `audit/phase1/core-admin.md L2` / `VAR-13` (which only checked >4300-digit `int()` conversion errors and threshold parsing).
- **Live verification needed:** Live Qubes test confirming unauthorized `DispVM` boot under scoped policy (Boundary 1) and concurrent `create_on_disk()` + `_recent_dispids` depletion under `85-admin-backup-restore.policy` (Boundary 2).

### 3. Row 24 — `Q44-G-0136-01` (`qubes-core-admin/qubes/vm/qubesvm.py:1732`) — `needs-second-family-or-live`
- **Trees affected:** `r44=yes`, `r43=no` (`r43` lacks `cancel_start()` and `async_shield(self.kill())`).
- **Attacker & control:** Compromised booting guest (or downstream guest triggering `WaitForNetworkUplink` failure on a starting NetVM) causing a non-`QubesVMError` exception during `QubesVM.start()` after `libvirt_domain.resume()` (`qubesvm.py:1711`), e.g., `QubesException` from `DispVM.wait_operational_preload()` (`dispvm.py:676,688,756`) or `CalledProcessError`/`TimeoutError` from `NetVMMixin.apply_deferred_netvm()` (`net.py:349,390-395`).
- **Boundary:** `guest -> dom0 (qubesd VM lifecycle / teardown isolation)`.
- **Precondition:** R4.4 `qubesd` starting a VM where a post-resume step raises a non-`QubesVMError` exception (also external `cancel_start()` during pre-spawn leaves `_power_state = "Transient"` via `CancelledError` bypassing `except Exception:` at `:1583,1624,1679`).
- **Source-verified mechanism:** Inside `QubesVM.start()` (`:1548-1549`), Task T holds `self.startup_lock` with `self.startup_task = T`. On exception (`:1727-1738`), Task T calls `await qubes.utils.async_shield(self.kill())` (`:1735`), which spawns Task K (`utils.py:611`). `kill()` (`:2117`) calls `await self.cancel_start()` (`:1516-1529`), which cancels `self.startup_task` (Task T itself!) and awaits `T`. Inside `async_shield` (`utils.py:612-618`), `with suppress(asyncio.CancelledError):` swallows the cancellation, `K.result()` raises `InvalidStateError` (caught -> returns `None`), and Task T re-raises `exc` (`:1738`) and finishes. Task K then receives `exc` from `await self.startup_task` (`:1526`); because `:1527` only catches `(qubes.exc.QubesVMError, asyncio.CancelledError)`, any non-`QubesVMError` aborts `kill()` **before `self.libvirt_domain.destroy()` runs**, leaving the failed untrusted VM running in Xen without completed post-start hooks or teardown.
- **Dedup check:** Distinct from `Q44-G-0136-04` (`BATCH9`), `AUDIT:exp-u36-2026-12-14`, and `QubesOS/qubes-core-admin#1045`.
- **Live verification needed:** Live R4.4 `qubesd` test triggering a post-resume non-`QubesVMError` failure during `start()` and confirming `xl list` still shows the failed VM running while `qubesd` reports startup failure.

---

## `queue-p2-sec` Leads (12 items — all `needs-second-family-or-live`)

### 1. Row 4 — `Q44-G-0040-02` (`qubes-core-qrexec/libqrexec/remote.c:109`) — `needs-second-family-or-live`
- **Trees:** `r44=yes`, `r43=yes` (identical `remote.c`).
- **Boundary & Precondition:** `guest -> dom0` (default policy; any AppVM calling an allowed-by-default dom0 service such as `qubes.FeaturesRequest`, `qubes.NotifyTools`, `qubes.GetDate`).
- **Mechanism:** Unlike `MSG_DATA_STDIN`/`STDOUT` (`remote.c:79-83`, guarded by `!msg_data_warned`), `MSG_DATA_STDERR` (`:109-113`) and `MSG_DATA_EXIT_CODE` (`:123-127`) unconditionally execute `LOG(ERROR, ...)` and `continue` inside `while (libvchan_data_ready(data_vchan) > 0)` when `is_service == true`. Dom0 `qrexec-daemon` redirects fd 1/2 to `/var/log/qubes/qrexec.<vm>.log` (`qrexec-daemon.c:368-385`) on dom0 rootfs, inherited by `handle_execute_service_child()` -> `run_qrexec_to_dom0()` (`qrexec-daemon.c:1252`). Streaming 8-byte headers fills dom0 rootfs and starves relay I/O.
- **Live check:** Verify dom0 service child holds `data_vchan` open (e.g. `qubes.FeaturesRequest` reading stdin) and measure write rate to `/var/log/qubes/qrexec.<vm>.log`.

### 2. Row 5 — `Q44-G-0048-02` (`qubes-core-qrexec/qrexec/tools/qrexec_policy_agent.py:591`) — `needs-second-family-or-live`
- **Trees:** `r44=yes`, `r43=yes` (identical).
- **Boundary & Precondition:** `guest -> dom0/GuiVM` (default `90-default.policy` `ask` services: `qubes.Filecopy`, `qubes.OpenURL`, `qubes.OpenInVM`, `qubes.GetImageRGBA`).
- **Mechanism:** `SocketService._client_connected` (`qrexec/server.py:50-72`) and `PolicyAgent.handle_ask` (`qrexec_policy_agent.py:591-614`) impose no concurrency limit or per-source serialization; one guest can spawn up to 256 (`MAX_FDS`) simultaneous keep-above GTK confirmation windows (`_show:531-533`) in dom0/GuiVM.
- **Live check:** Measure Xorg/GTK memory and desktop usability impact under concurrent guest `ask` calls in live dom0.

### 3. Row 6 — `Q44-G-0048-03` (`qubes-core-qrexec/qrexec/tools/qrexec_policy_agent.py:628`) — `needs-second-family-or-live`
- **Trees:** `r44=yes`, `r43=yes` (identical).
- **Boundary & Precondition:** `guest -> dom0/GuiVM` (zero qrexec permissions required; `AccessDenied.notify` defaults to `True`).
- **Mechanism:** Denied `MSG_TRIGGER_SERVICE3` calls release their `policy_pending` slot immediately and call `PolicyAgent.notify` (`:628-671`), which formats attacker-controlled `service+argument` (up to ~65 KB) with no truncation, no rate limit, and `send_notification(None, notification)` (`id=None`, uncoalesced), flooding dom0 D-Bus and `xfce4-notifyd` and obscuring legitimate alerts.
- **Live check:** Measure D-Bus/`xfce4-notifyd` CPU/memory growth and alert suppression under sustained guest denied calls in dom0.

### 4. Row 7 — `Q44-G-0053-02` (`qubes-core-qubesdb/client/qdb-client.c:325`) — `needs-second-family-or-live`
- **Trees:** `r44=yes`, `r43=yes` (identical `qdb-client.c` and `db-daemon.c`).
- **Boundary & Precondition:** `guest -> dom0 (qubesd)`; conditional on `qubesd` registering multiple watches on an active guest (`start_qdb_watch()` at `qubes/vm/__init__.py:693-694` during `qubesd` restart or boot race, or dynamic `watch_qdb_path()` at `:648`).
- **Mechanism & Dedup note:** The partial-read desync half duplicates `audit/phase1/qubesdb.md §6` and `Q44-G-0053-04`, but the unbounded `do { ... } while (hdr->type == QDB_RESP_WATCH)` drain loop (`qdb-client.c:325-359`) allocating `malloc`+`strdup` nodes while `db-daemon.c:461-464` suppresses `POLLIN` whenever `client->write_queue` is non-empty is net-new and can synchronously freeze/OOM `qubesd`.
- **Live check:** Reproduce `start_qdb_watch()` on an actively flooding guest in live dom0 and confirm `qubesd` hang/RSS growth.

### 5. Row 11 — `Q44-G-0057-01` (`qubes-core-qubesdb/daemon/db-daemon.c:541`) — `needs-second-family-or-live`
- **Trees:** `r44=yes`, `r43=yes` (identical `db-daemon.c`).
- **Boundary & Precondition:** `guest -> dom0 (qubesdb-daemon -> qubesd)`; default Qubes install (`qubes.FeaturesRequest` / `qubes.NotifyTools` allowed for `@anyvm`).
- **Mechanism:** `mainloop()` runs an unbounded `while (libvchan_data_ready(d->vchan))` loop (`db-daemon.c:541-560`) with no iteration budget and no `sigterm_received` check before serving local Unix clients (`:563-575`). Continuous small vchan writes from a guest starve local dom0 QubesDB clients and `SIGTERM`; triggering `qubes.FeaturesRequest` (`qubes/api/misc.py:56`) then blocks single-threaded `qubesd` synchronously in `qdb_list()`/`get_response()`.
- **Live check:** Test on live Xen whether a guest vchan writer outpaces dom0 `handle_vchan_data()` continuously enough to stall `qubesdb-read` / `qubesd` and block `SIGTERM`.

### 6. Row 12 — `Q44-G-0057-02` (`qubes-core-qubesdb/daemon/db-daemon.c:729`) — `needs-second-family-or-live`
- **Trees:** `r44=yes`, `r43=yes` (identical `db-daemon.c`).
- **Boundary & Precondition:** `guest -> dom0` global `xen_gntalloc` grant pool (default install; any unprivileged AppVM — distinct from `ADV:61` / `qubes-issues#11373` which required compromised `clockvm`).
- **Mechanism:** Guest disconnects (`cli_live=0`) or malformed vchan headers trigger unthrottled `init_vchan()` (`db-daemon.c:509-552,707-737`), calling `libvchan_close()` + `libvchan_server_init(..., 4096, 4096)` (3 new dom0 `xen_gntalloc` pages per cycle) and logging to stderr. If the guest keeps each cycle's 3 grant refs mapped via `xen-gntdev`, dom0's `gntalloc` cannot reclaim them, exhausting the default 1024-page global `xen_gntalloc` pool in ~341 cycles and breaking all new vchans/qrexec/VM starts host-wide.
- **Live check:** Verify on live Xen dom0 that pinned `gntalloc` pages remain charged against `xen_gntalloc.limit` across `qubesdb-daemon` `init_vchan()` reconnects until new qrexec calls fail.

### 7. Row 16 — `Q44-G-0109-04` (`qubes-core-admin/qubes/ext/block.py:356`) — `needs-second-family-or-live`
- **Trees:** `r44=yes`, `r43=yes` (`r43` `block.py:357-434` identical).
- **Boundary & Precondition:** `guest -> dom0 (qubesd)`; default install (`on_domain_init_load` watches `/qubes-block-devices` on every VM at `block.py:340`).
- **Mechanism:** Every guest write to `/qubes-block-devices` synchronously invokes `BlockDeviceExtension.on_qdb_change` (`:356-365`) on `qubesd`'s single-threaded asyncio loop: `get_device_attachments` (`:368-387`) runs synchronous blocking `vm.libvirt_domain.XMLDesc()` + `lxml.etree.fromstring()` for every running VM, and `on_device_list_block` (`:410-434`) calls `device_get()` per key (`O(N^2)` linear list scans in `qubesdb-daemon`). (Row 20 `Q44-G-0129-01` is the dispatcher side of this same chain and is deduplicated against Row 16.)
- **Live check:** Populate `N` dummy keys under `/qubes-block-devices/<id>/d`, write `/qubes-block-devices` in a loop from an AppVM, and measure `qubesd` Admin API latency/unresponsiveness.

### 8. Row 19 — `Q44-G-0115-05` (`qubes-core-admin/qubes/qmemman/systemstate.py:318`) — `needs-second-family-or-live`
- **Trees:** `r44=yes`, `r43=yes` (`r43` `systemstate.py:256`).
- **Boundary & Precondition:** `guest -> dom0 (qmemmand)`; host memory pressure where starting a new VM requires ballooning donors. (Distinct from `Q44-G-0115-04` in `BATCH5`, which targeted `do_balance()`'s 0.5s `GLOBAL_LOCK` hold.)
- **Mechanism:** In `do_balloon()` (`:285-337`), `dom.no_progress = True` is set only when `prev_mem == dom.mem_actual` (`:318`, exact equality). A malicious donor advertising low `mem_used` and releasing 4 KiB every `0.1 s` avoids `no_progress = True`, keeping its donor quota unredistributed until `CHECK_PERIOD = 30` (3 s) fails `xenfree < xenfree_ring[ring_slot] + CHECK_DELTA` (`300 MiB`, `:48,311-314`), returning `False` and aborting `qvm-start`.
- **Live check:** Live KSM-free dom0 `qmemmand` test with one trickling donor guest and a `qvm-start` requiring memory reclamation.

### 9. Row 22 — `Q44-G-0132-06` (`qubes-core-admin/qubes/vm/dispvm.py:615`) — `needs-second-family-or-live`
- **Trees:** `r44=yes`, `r43=no` (`r43` `dispvm.py:449-481` lacks `ephemeral-storage` check and deferred template changes).
- **Boundary & Precondition:** `disk-forensics / outdated-template isolation vs user expecting ephemeral-storage or updated TemplateVM`; requires R4.4 preloaded disposables plus admin setting `ephemeral-storage=1` on a `TemplateVM` or switching `template` on a running disposable template.
- **Mechanism:** (1) `is_preload_outdated()` (`dispvm.py:615-619`) checks non-recursive `appvm.features.get("ephemeral-storage", False)` instead of `check_with_template()` (used by `_update_ephemeral_storage()` at `:506`), so waiting preloads created before `ephemeral-storage=1` was set on the `TemplateVM` are handed out without ephemeral encryption (and newly preloaded ones evaluate `True != False` and get discarded on every request). (2) After a deferred template switch on a running disposable template, `template_changed_update_storage_tree` (`appvm.py:56`) skips paused preloaded disposables (`if not qube.is_halted(): continue`), leaving `disp.volumes["root"].source` pointing to the old `TemplateVM`, which `vol.is_outdated()` does not flag.
- **Live check:** Live R4.4 test verifying (a) a preloaded disposable handed out without ephemeral-storage after setting `ephemeral-storage=1` on its `TemplateVM`, and (b) a preloaded disposable booting with the old `TemplateVM` root after a deferred template switch completes.

### 10. Row 23 — `Q44-G-0133-01` (`qubes-core-admin/qubes/vm/dispvm.py:1206`) — `needs-second-family-or-live`
- **Trees:** `r44=yes`, `r43=no` (`r43` lacks `cancel_start()` in `_domain_stopped_coro()`).
- **Boundary & Precondition:** `guest -> dom0 (qubesd)`; any booting R4.4 disposable (or `@dispvm` call) that halts/crashes during `DispVM.start()` after resume (`qubesvm.py:1711-1725`). Distinct from `QubesOS/qubes-core-admin#1045` (R4.3 `DispVM.cleanup()` lock race).
- **Mechanism:** `on_libvirt_domain_stopped` spawns `_domain_stopped_coro()` (Task S), which acquires `_domain_stopped_lock` (`qubesvm.py:1940`) and awaits `cancel_start()` (`:1944`) before setting `_domain_stopped_event_handled = True` (`:1948`). `cancel_start()` cancels `DispVM.start()` (Task T) and awaits Task T. `CancelledError` escapes `QubesVM.start()`'s `except Exception:` (`:1727`) and hits `DispVM.start()`'s bare `except:` (`dispvm.py:1206`), which calls `kill()` -> `QubesVMNotStartedError` -> `_delete_domain()` -> `del app.domains[self]` -> `remove_from_disk()` (`qubesvm.py:2706-2707`) -> `_ensure_shutdown_handled()`, blocking forever on `_domain_stopped_lock`. Both tasks deadlock permanently, leaking LVM volumes and hanging `admin.vm.Start`/`qrexec-daemon` slots.
- **Live check:** Live R4.4 test halting a disposable during `start_qrexec_daemon()`/`domain-start` and verifying hung `admin.vm.Start` task and leaked LVM volumes.

### 11. Row 28 — `Q44-G-0141-01` (`qubes-core-admin/qubes/vm/mix/net.py:349`) — `needs-second-family-or-live`
- **Trees:** `r44=yes`, `r43=yes` (`r43` `net.py:353-357,394-399` identical).
- **Boundary & Precondition:** `downstream guest -> dom0 (qubesd) -> NetVM (sys-firewall/sys-net) & peer qubes`; requires downstream guest to have `deferred-netvm-original` set (e.g., paused during NetVM restart, `netvm` changed while paused, or preloaded `DispVM` when NetVM was stopped). Distinct from `Q43-D-0088-01` (`BATCH6`, unpause skip).
- **Mechanism:** During NetVM `domain-start`, `on_domain_started_net()` (`net.py:342-353`) awaits `vm.apply_deferred_netvm()`, which runs `asyncio.wait_for(self.run_service_for_stdio("qubes.WaitForNetworkUplink", user="root"), timeout=10)` (`:390-395`). A compromised downstream guest returning non-zero or stalling 10s raises `subprocess.CalledProcessError` or `TimeoutError`, neither caught by `except (qubes.exc.QubesException, libvirt.libvirtError):` (`:352`). The exception escapes `domain-start` into `QubesVM.start()` (`qubesvm.py:1727-1738`), killing the starting NetVM (or hitting Row 24's self-cancellation on R4.4) and aborting network attachment for all remaining peer qubes.
- **Live check:** Live Qubes test where a downstream VM with `deferred-netvm-original` exits 1 or sleeps 15s in `qubes.WaitForNetworkUplink` while its NetVM starts.

### 12. Row 32 — `Q44-G-0163-02` (`qubes-desktop-linux-common/qubesappmenusext/__init__.py:74`) — `needs-second-family-or-live`
- **Trees:** `r44=yes`, `r43=yes` (identical `qubesappmenusext/__init__.py:59-105`).
- **Boundary & Precondition:** `untrusted paranoid-restore DispVM (@tag:backup-restore-mgmt) / compromised GuiVM -> dom0 (qubesd)`; default shipped `85-admin-backup-restore.policy:5,20` during `qvm-backup-restore --paranoid-mode` (or opt-in GuiVM).
- **Mechanism & Dedup note:** Partially overlaps `Q44-G-0137-01` (`live-qubes-queue.tsv` P1 / `BATCH5`, generic unbounded `run_service_for_stdio`/`run_for_stdio`), but adds a **net-new default-policy trigger**: neither `ext/admin.py` nor `ext/gui.py:66-73` stops `@tag:backup-restore-mgmt` from calling `admin.vm.property.Set+guivm` on a restored VM `R` to assign **itself** as `R.guivm`. That immediately fires `property-set:guivm` -> `AppmenusExtension.provides_network_setter` (`:184-193`) -> `update_appmenus(R)` (`:59-84`), causing dom0 `qubesd` to invoke `guivm.run_for_stdio("qvm-appmenus ...")` (`:81`) or `guivm.run_service_for_stdio("qubes.UpdateAppMenusFor+...")` (`:74`) against the untrusted DispVM with no stdout/stderr byte limit, no timeout, and only `CalledProcessError` caught (uncaught `QubesVMError`), enabling dom0 `qubesd` OOM-kill or lifecycle hang. Distinct from `Q44-G-0163-01`/`0163-03`/`0163-04`.
- **Live check:** Live Qubes paranoid-restore test verifying `admin.vm.property.Set+guivm` self-assignment triggers dom0 `qubesd` `run_for_stdio` against `@tag:backup-restore-mgmt` and confirming unbounded memory/hang behavior.

---

## `bug-note` Leads (1 item — `needs-second-family-or-live`)

- **Row 15 — `Q44-G-0097-02` (`qubes-core-admin/qubes/events.py:129`, `r44=yes`, `r43=no`):** `Emitter._get_event_funcs` (`:220-238`) includes instance `self.__handlers__` (holding per-connection `QubesMgmtEventsDispatcher` bound methods from `admin.Events` at `api/admin.py:1365-1393`) in `handlers_tuple` passed to `@functools.cache` `_match_event_handlers` (`:179`) and `_get_handler_funcs` (`:190`). `Emitter.remove_handler()` (`:129-142`) never clears those caches, permanently pinning disconnected `QubesMgmtEventsDispatcher`/`QubesDaemonProtocol` objects in `qubesd` memory on R4.4. Distinct from `Q44-G-0097-01` (event-name rotation); requires `admin.Events` permission or dom0 client reconnects -> tracker-only reliability/memory-leak bug.

---

## `duplicate` Rows (20 items)

| Row | `lead_id` | Location | Other tree | Duplicate of |
|---:|---|---|---|---|
| 1 | `Q44-G-0010-01` | `qubes-gui-daemon/gui-daemon/xside.c:2771` | `yes` | `U10-02` (`proofs/QubesOS__qubes-gui-daemon__trayicon-bounded-pixmap`) |
| 2 | `Q44-G-0011-01` | `qubes-gui-daemon/gui-daemon/xside.c:3973` | `yes` | `U10-01` (`proofs/QubesOS__qubes-gui-daemon__window-dump-grant-cap`) |
| 3 | `Q44-G-0017-02` | `qubes-gui-daemon/pulse/pacat-simple-vchan.c:454` | `yes` | `ADV:05` (`02-qubes-gui-daemon-pacat-all-fixes.diff`), `qubes-gui-daemon#198`/`#200`, `AUDIT:entry-points-2026-12-17:140-145` |
| 8 | `Q44-G-0054-02` | `qubes-core-qubesdb/daemon/buffer.c:63` | `yes` | `Q44-G-0054-01` (`BATCH10`), `Q44-G-0055-02` (`BATCH2`/`AUDIT-B2`), `audit/phase1/qubesdb.md §4`, `ADV:06` |
| 9 | `Q44-G-0055-03` | `qubes-core-qubesdb/daemon/db-cmds.c:346` | `yes` | `audit/phase1/qubesdb.md §4`, `ADV:06`, `Q44-G-0055-02` (`BATCH2`/`AUDIT-B2`) |
| 10 | `Q44-G-0056-01` | `qubes-core-qubesdb/daemon/db-core.c:244` | `yes` | `audit/phase1/qubesdb.md §4`, `ADV:06`, `Q44-G-0055-02` (`BATCH2`/`AUDIT-B2`) |
| 13 | `Q44-G-0057-04` | `qubes-core-qubesdb/daemon/db-daemon.c:508` | `yes` | `Q44-G-0002-01 + Q43-D-0001-01` (`BATCH4` #4 / `AUDIT-B4`) |
| 14 | `Q44-G-0092-01` | `qubes-core-admin/qubes/backup.py:790` | `yes` | `Q44-G-0137-01 + Q44-G-0093-01` (`live-qubes-queue.tsv` P1 / `BATCH5` #9b / `AUDIT-B5`) |
| 17 | `Q44-G-0110-02` | `qubes-core-admin/qubes/ext/core_features.py:119` | `no` | `Q44-G-0097-01` (`BATCH1` #6 / `AUDIT-PILOT`) |
| 18 | `Q44-G-0115-02` | `qubes-core-admin/qubes/qmemman/systemstate.py:612` | `yes` | `Q43-D-0063-01` (`BATCH6` #8 / `AUDIT-B6`, refuted), `qmemman-balance-guards`, `1006-withdraw` |
| 20 | `Q44-G-0129-01` | `qubes-core-admin/qubes/vm/__init__.py:650` | `yes` | `Q44-G-0109-04` (Row 16), `ADV:06` / `phase1/qubesdb.md §4` / `Q44-G-0055-02`, `AUDIT:entry-points-2026-12-17:140-145` |
| 21 | `Q44-G-0132-04` | `qubes-core-admin/qubes/vm/dispvm.py:437` | `no` | `AUDIT:exp-u36-2026-12-14` Finding #2 (`proofs/QubesOS__qubes-core-admin__disposable-copies-active-template`) |
| 25 | `Q44-G-0136-02` | `qubes-core-admin/qubes/vm/qubesvm.py:2100` | `no` | `AUDIT:exp-u36-2026-12-14` Finding #3 (`proofs/QubesOS__qubes-core-admin__shutdown-timeout-stale-running-state`) |
| 29 | `Q44-G-0141-02` | `qubes-core-admin/qubes/vm/mix/net.py:686` | `yes` | `Q43-D-0088-03` (`BATCH6` #3 / `AUDIT-B6`), `VAR-14` (`AUDIT-VAR2`), `ADV:02` |
| 30 | `Q44-G-0141-03` | `qubes-core-admin/qubes/vm/mix/net.py:544` | `yes` | `Q43-D-0088-04` (`live-qubes-queue.tsv` P2 / `BATCH6` / `AUDIT-B6`), `ADV:02` / `XSW-02` |
| 31 | `Q44-G-0162-02` | `qubes-desktop-linux-common/qubesappmenus/receive.py:332` | `yes` | `AUDIT:entry-points-2026-12-17:196-217`, `DOM0-BOM-07` |
| 33 | `Q43-D-0004-01` | `qubes-gui-daemon/gui-daemon/xside.c:1177` | `yes` | `Q44-G-0008-01` (`BATCH3` #9 / `AUDIT-B3`) |
| 34 | `Q43-D-0004-03` | `qubes-gui-daemon/gui-daemon/xside.c:1190` | `yes` | `Q43-D-0003-01` (`live-qubes-queue.tsv` P2 / `BATCH9` #5 / `AUDIT-B9`), `AUDIT:entry-points-2026-12-17:81-110` |
| 35 | `Q43-D-0005-01` | `qubes-gui-daemon/gui-daemon/xside.c:2235` | `yes` | `Q44-G-0009-01` (`BATCH3` #10 / `AUDIT-B3`), `GUID-01` / `XORG-X11-01` (`AUDIT:input-diversion-2026-12-18`) |
| 36 | `Q43-D-0005-03` | `qubes-gui-daemon/gui-daemon/xside.c:1863` | `yes` | `ADV:23` (`H03-02`), `proofs/QubesOS__qubes-gui-daemon__stale-frame-extents-abort-and-move-loop`, `QSB-132` / `qubes-gui-daemon#193` |
