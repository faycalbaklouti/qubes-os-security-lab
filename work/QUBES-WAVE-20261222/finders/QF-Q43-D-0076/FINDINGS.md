# Findings — Chunk Q43-D-0076

Chunk: `Q43-D-0076` (`trees/r43`, `qubes-core-admin/qubes/tools/{qmemmand.py,qubes_create.py,qubesd.py}`).
Two leads were identified in `qubes-core-admin/qubes/tools/qmemmand.py` (`XSWatcher.meminfo_changed` and `XSWatcher.watch_loop`). `qubes_create.py` and `qubesd.py` had no cross-boundary leads.

---

## LEAD Q43-D-0076-01 | qubes-core-admin/qubes/tools/qmemmand.py:144 | Unthrottled guest memory/meminfo watch loop allows GLOBAL_LOCK starvation, VM-start DoS, and watch-queue backlog

- **Trust boundary:** `guest -> dom0` (compromised AppVM, DispVM, or TemplateVM -> dom0 `qmemmand` daemon, affecting memory balancing and VM startup for all other qubes).
- **Exact call chain:**
  1. `qubes-core-admin/qubes/vm/qubesvm.py:2833-2838`: on domain creation (when `qmemman_present and self.maxmem`), dom0 creates `/local/domain/<xid>/memory/meminfo` and grants XenStore ownership to the guest (`set_permissions("", f"{xs_basedir}/memory/meminfo", [{"dom": self.xid}])`).
  2. `qubes-core-admin/qubes/tools/qmemmand.py:73-79,119-123`: `XSWatcher.__init__()` registers `@introduceDomain` and `@releaseDomain` on a single `xen.lowlevel.xs.xs()` connection (`self.handle`), and `XSWatcher.domain_list_changed()` registers per-domain watches on `/local/domain/<domid>/memory/meminfo` on the same `self.handle`.
  3. `qubes-core-admin/qubes/tools/qmemmand.py:169-175`: `XSWatcher.watch_loop()` reads watch events synchronously one at a time via `self.handle.read_watch()` and invokes `token.func(self, token.param)` without inspecting `result[0]`, coalescing duplicate events, or throttling per domain.
  4. `qubes-core-admin/qubes/tools/qmemmand.py:144-166`: `XSWatcher.meminfo_changed(domid)` reads `/local/domain/<domid>/memory/meminfo`, acquires `GLOBAL_LOCK`, and calls `system_state.refresh_meminfo(domid, untrusted_meminfo_key)`.
  5. `qubes-core-admin/qubes/qmemman/systemstate.py:386-396,490-559`: `SystemState.refresh_meminfo()` calls `algo.refresh_meminfo_for_domain()` and `self.do_balance()`. Inside `do_balance()`, `self.refresh_mem_actual()` calls `xc.domain_getinfo()` plus `2 * N_domains` XenStore reads (`hotplug-max`, `static-max`), `self.clear_outdated_error_markers()` (`systemstate.py:160-175`) clears `dom.no_progress = False` whenever `dom.mem_actual < algo.pref_mem(dom)`, and when `is_balance_req_significant()` is true, `do_balance()` loops up to `ntries = 5` calling `time.sleep(BALLOON_DELAY)` (`0.5s`) per donor/acceptor while holding `GLOBAL_LOCK` (`systemstate.py:514-547`).
  6. `qubes-core-admin/qubes/tools/qmemmand.py:186-242,317`: `QMemmanReqHandler.handle()` runs in a single-threaded `socketserver.UnixStreamServer` and blocks on `GLOBAL_LOCK.acquire()` (`qmemmand.py:209`) for every `QMemmanClient.request_mem()` (`qubesvm.py:2104`, starting any new qube) and `QMemmanClient.set_mem()` (`dispvm.py:615`, pausing preloaded disposables).

- **Attacker-controlled input and vulnerable code:**
  An untrusted guest controls the contents, write frequency, and descendant subkeys of `/local/domain/<domid>/memory/meminfo`, and (as a compromised guest kernel) controls whether it complies with balloon-down targets in `/local/domain/<domid>/memory/target`.

  Verbatim vulnerable code in `qubes-core-admin/qubes/tools/qmemmand.py:144-175`:
  ```python
    def meminfo_changed(self, domid):
        self.log.debug("meminfo_changed(domid={!r})".format(domid))
        untrusted_meminfo_key = self.handle.read(
            "", get_domain_meminfo_key(domid)
        )
        if untrusted_meminfo_key is None or untrusted_meminfo_key == b"":
            return

        self.log.debug("acquiring GLOBAL_LOCK")
        with GLOBAL_LOCK:
            self.log.debug("GLOBAL_LOCK acquired")
            try:
                global force_refresh_domain_list
                if force_refresh_domain_list:
                    self.domain_list_changed(refresh_only=True)
                    force_refresh_domain_list = False
                if domid not in self.watch_token_dict:
                    # Domain was just destroyed.
                    return

                system_state.refresh_meminfo(domid, untrusted_meminfo_key)
            except:  # pylint: disable=bare-except
                self.log.exception("Updating meminfo for %s failed", domid)
        self.log.debug("GLOBAL_LOCK released")

    def watch_loop(self):
        self.log.debug("watch_loop()")
        while True:
            result = self.handle.read_watch()
            self.log.debug("watch_loop result={!r}".format(result))
            token = result[1]
            token.func(self, token.param)
  ```

  What goes wrong:
  1. `watch_loop()` processes every queued XenStore watch event strictly FIFO on a single handle shared with `@introduceDomain` and `@releaseDomain`, without coalescing duplicate pending events for the same domain and without checking `result[0] == get_domain_meminfo_key(domid)` (so creating, modifying, or deleting child keys under `/local/domain/<domid>/memory/meminfo/<child>` also fires `meminfo_changed(domid)` even while the `meminfo` value itself never changed).
  2. `meminfo_changed()` has no per-domain rate limit, debounce interval, or unchanged-value short-circuit before acquiring `GLOBAL_LOCK` and running `system_state.refresh_meminfo()` -> `do_balance()`.
  3. Even using small, valid integers (independent of the 306-digit `OverflowError` in `algo.py`), an uncooperative guest that alternates `memory/meminfo` between low and high values while ignoring balloon-down targets triggers `do_balance()`'s `5 * 0.1s = 0.5s` blocking sleep loop while holding `GLOBAL_LOCK`, gets marked `no_progress = True`, and immediately resets `no_progress = False` on the next high `meminfo` write via `clear_outdated_error_markers()` (`systemstate.py:170-175`: `or dom.mem_actual < qubes.qmemman.algo.pref_mem(dom)`). Repeating this continuously holds `GLOBAL_LOCK`, starves `QMemmanReqHandler.handle()` (blocking new VM startups and DispVM preloading on the single-threaded `UnixStreamServer`), delays `@introduceDomain`/`@releaseDomain` and legitimate qubes' memory updates behind the guest's watch backlog, and forces repeated dom0 hypercalls, XenStore reads, and `/var/run/qubes/qmemman.avail_mem` file replacements.

- **Preconditions under Qubes OS defaults & unverified assumptions:**
  - Preconditions: default Qubes OS 4.3 installation with `qmemmand` running and an attacker-controlled qube with dynamic memory balancing enabled (`maxmem != 0`, which is the default for AppVMs, DispVMs, and TemplateVMs; `maxmem` defaults to 4000 MiB). Root/kernel access inside the guest (or access to `/dev/xen/xenbus`) is required to write XenStore keys directly.
  - Unverified assumptions (source review only): live throughput of XenStore watch delivery under C `xenstored` on Xen 4.19 in Qubes 4.3.2, exact `GLOBAL_LOCK` hold-time percentage and VM startup delay under multi-qube memory pressure, and whether `xenstored` coalesces identical back-to-back writes on the same key (mutating alternating values or distinct child paths under `memory/meminfo/` bypasses any same-value optimization in any case). Note also that under Qubes OS XSA policy, availability-only DoS is classified outside the confidentiality/integrity core threat model, though cross-boundary persistent DoS wedging dom0 services is explicitly in scope for this audit.

- **Decisive verification observation:**
  On a live Qubes OS 4.3.2 system with at least two running dynamic-memory qubes, measure baseline `qmemman` CPU usage, `do_balance()` frequency, and `QMemmanClient.request_mem()` latency when starting a new qube. Then have one unprivileged guest rapidly alternate valid numeric writes to `/local/domain/<xid>/memory/meminfo` (and/or write child nodes under `/local/domain/<xid>/memory/meminfo/<child>`) while holding its memory allocation steady; observe whether `qmemmand` processes every event synchronously under `GLOBAL_LOCK`, resets `no_progress` across alternating writes, delays or times out concurrent `QMemmanClient.request_mem()` calls and `@introduceDomain`/`@releaseDomain` handling, and elevates dom0 `qmemmand` CPU usage. After adding exact-path filtering, watch coalescing, and per-domain rate limiting/backoff, observe that `QMemmanClient.request_mem()` and other qubes' balancing remain responsive under the same guest write rate.

- **Duplicate check (`history.tsv` and `ref/tracker/`):**
  **New.** Checked `/srv/lanes/qubeswave/history.tsv` (636 entries) and `/srv/lanes/qubeswave/ref/tracker/`:
  - `ADV:06-LOW-DOS-qmemman-freeze-and-qubesdb-dom0-memory-exhaustion` covered only the >=306-digit `OverflowError` in `qubes/qmemman/algo.py:42-56` (and exception swallowing at `qmemmand.py:167`). It did not report unthrottled watch-event flooding, missing `result[0]` child-path filtering, shared lifecycle/guest XenStore watch queue starvation, `GLOBAL_LOCK` starvation via `do_balance()` sleep loops, or `no_progress` reset via `clear_outdated_error_markers()`.
  - `QubesOS/qubes-core-admin#1006` (closed PR, `perf:mid`) was a performance patch to avoid surplus rebalancing on every meminfo update, not a watch-loop rate-limit, coalescing, or DoS fix.
  - `ADV:60-MEDIUM-xenstored-send-event-stall-xsa514-pad-and-xenconsoled-log-cap` addressed C `xenstored` internal watch stalls (different component, which compounds this `qmemmand.py` issue).

- **Status in `r44`:**
  **Present (identical vulnerable code).** Verified in `/srv/lanes/qubeswave/trees/r44/qubes-core-admin/qubes/tools/qmemmand.py:146-177` (`XSWatcher.meminfo_changed` at 146-169 and `XSWatcher.watch_loop` at 171-177 are byte-for-byte identical to `r43`, and `r44/qubes-core-admin/qubes/qmemman/systemstate.py` retains `clear_outdated_error_markers()` and `do_balance()` blocking sleeps).

- **Cross-repo variant check:**
  - `qubesidx.py similar -k 10 r43:qubes-core-admin/qubes/tools/qmemmand.py:XSWatcher.watch_loop` and `XSWatcher.meminfo_changed`:
    - `qubes-core-admin/qubes/vm/__init__.py:614-658` (`LocalVM._qdb_watch_reader`, `LocalVM.start_qdb_watch`): checked; unlike `qmemmand.py`, it uses a separate QubesDB connection per VM and validates exact-path vs prefix matching (`watched_path == path or (watched_path.endswith("/") and path.startswith(watched_path))`), and does not hold a cross-thread lock across `time.sleep()`. (Still lacks per-VM QubesDB watch rate-limiting inside `qubesd`'s asyncio loop, lower severity since non-blocking.)
    - `qubes-core-admin/qubes/api/__init__.py:436-443` (`QubesDaemonProtocol.watch_hangup`): checked; monitors local socket hangup (`epoll`), not untrusted XenStore/QubesDB keys.
    - `qubes-gui-daemon/window-icon-updater/icon-receiver:250-252` (`IconReceiver.handle_events`): checked; X11 event loop in GUI domain, different mechanism.
  - `qubesidx.py query --tree all -k 10 "xenstore watch loop read_watch untrusted guest key without rate limiting or coalescing"` plus `rg` for `xs_watch`/`read_watch`:
    - `qubes-vmm-xen-stubdom-linux/helpers/vchan-socket-proxy.c:246-265`: checked; calls `xs_watch(xs, path, "path")` and `xs_watch(xs, "@releaseDomain", "release")` in a `xs_read_watch` loop, but runs per-domain during stubdom vchan setup only and exits once connected or domain dies (does not affect other qubes).
    - `qubes-gui-daemon/pulse/pacat-simple-vchan.c:936-965` (`control_socket_callback`): checked; calls `qdb_read_watch` on dom0-owned QubesDB (`/audio-input/<vm>`), not guest-writable.

- **Confidence:** `medium`. The missing rate limiting, missing event coalescing, missing `result[0]` exact-path check, shared handle with `@introduceDomain`/`@releaseDomain`, `GLOBAL_LOCK` holding across `do_balance()`'s `0.5s` sleep loop, and `clear_outdated_error_markers()` `no_progress` reset are all directly verified in source on both `r43` and `r44`. Confidence is `medium` rather than `high` because exact starvation severity and VM-startup stall duration depend on live `xenstored` queueing throughput and multi-qube memory dynamics not measured in a source-only review, and because impact is availability-only (DoS).

---

## LEAD Q43-D-0076-02 | qubes-core-admin/qubes/tools/qmemmand.py:163 | Bare except in XSWatcher.meminfo_changed retains poisoned dom.mem_used and floods dom0 syslog at ERROR level

- **Trust boundary:** `guest -> dom0` (compromised AppVM, DispVM, or TemplateVM -> dom0 `qmemmand` daemon and dom0 syslog/journald).
- **Exact call chain:**
  1. `qubes-core-admin/qubes/vm/qubesvm.py:2833-2838`: dom0 grants the guest XenStore ownership of `/local/domain/<xid>/memory/meminfo`.
  2. `qubes-core-admin/qubes/tools/qmemmand.py:169-175,144-166`: `XSWatcher.watch_loop()` dispatches `XSWatcher.meminfo_changed(domid)` on every write to `/local/domain/<domid>/memory/meminfo` (or descendant key `/local/domain/<domid>/memory/meminfo/<x>`).
  3. `qubes-core-admin/qubes/tools/qmemmand.py:163`: `meminfo_changed()` passes `untrusted_meminfo_key` with no length or range check to `system_state.refresh_meminfo(domid, untrusted_meminfo_key)`.
  4. `qubes-core-admin/qubes/qmemman/systemstate.py:386-396` -> `qubes-core-admin/qubes/qmemman/algo.py:37-59`: `sanitize_and_parse_meminfo()` checks only `untrusted_meminfo.isdigit()` and stores `int(untrusted_meminfo) * 1024` in `dom.mem_used` before `do_balance()` calls `algo.pref_mem(dom)` (`dom.mem_used * CACHE_FACTOR`), raising `OverflowError: int too large to convert to float` for >=306 ASCII digits (well within XenStore's default 2048-byte entry limit).
  5. `qubes-core-admin/qubes/tools/qmemmand.py:164-166`: bare `except:` catches `OverflowError`, logs a full multi-line traceback via `self.log.exception("Updating meminfo for %s failed", domid)` at level `ERROR` (40) to `logging.handlers.SysLogHandler("/dev/log")` (`qmemmand.py:265`), and leaves `dom.mem_used` set to the overflowing integer. Because `/etc/qubes/qmemman.conf` sets `log-level = 30` (`WARNING`), `ERROR` logs always pass the filter.
  6. Subsequent `do_balance()` calls (from any qube's `meminfo` update or `domain_list_changed()`) and `do_balloon()` calls (from `QMemmanReqHandler.handle()` when starting any new qube) all fail with `OverflowError` and log full `ERROR` tracebacks (`qmemmand.py:136,166,236`).

- **Attacker-controlled input and vulnerable code:**
  An untrusted guest controls both the content of `/local/domain/<domid>/memory/meminfo` (up to XenStore quota, e.g., >=306 ASCII digits) and the rate of subsequent writes to `memory/meminfo` or descendant keys under `memory/meminfo/`.

  Verbatim vulnerable code in `qubes-core-admin/qubes/tools/qmemmand.py:163-166` (and syslog setup at `qmemmand.py:265-269,301-302`):
  ```python
                system_state.refresh_meminfo(domid, untrusted_meminfo_key)
            except:  # pylint: disable=bare-except
                self.log.exception("Updating meminfo for %s failed", domid)
  ```
  ```python
    ha_syslog = logging.handlers.SysLogHandler("/dev/log")
    ha_syslog.setFormatter(
        logging.Formatter("%(name)s[%(process)d]: %(message)s")
    )
    logging.root.addHandler(ha_syslog)
  ```

  What goes wrong:
  1. `meminfo_changed()` does not bound the length/range of `untrusted_meminfo_key` and does not clear or restore `dom.mem_used` when `refresh_meminfo()` raises, leaving `system_state.dom_dict[domid].mem_used` poisoned across all later balancing and VM-start `do_balloon()` calls until the guest is stopped.
  2. Unlike debug/info logs suppressed by the default `log-level = 30` (`WARNING`), `self.log.exception(...)` logs at `ERROR` (40) with no rate limiting or deduplication. By repeatedly rewriting the overflowing value (or touching a child key under `/local/domain/<domid>/memory/meminfo/<x>`), a compromised guest can trigger unthrottled multi-line traceback formatting and `/dev/log` syslog emission in dom0 on every XenStore watch event while holding `GLOBAL_LOCK`.

- **Preconditions under Qubes OS defaults & unverified assumptions:**
  - Preconditions: default Qubes OS 4.3 installation (`maxmem != 0`, `qmemman.conf` default `log-level = 30`, `qubes-qmemman.service` running with `SysLogHandler("/dev/log")`), guest able to write its own XenStore `memory/meminfo` key.
  - Unverified assumptions (source review only): dom0 `systemd-journald` default burst rate limiting (`RateLimitIntervalSec`/`RateLimitBurst`) may suppress persisted journal entries during rapid bursts, though `qmemmand` still formats full tracebacks and sends Unix datagrams to `/dev/log` under `GLOBAL_LOCK` on every watch event, and sustained pacing below journald's rate limit still fills dom0 logs continuously.

- **Decisive verification observation:**
  On a live Qubes OS 4.3.2 system, write a >=306-digit ASCII decimal string to a test guest's `/local/domain/<xid>/memory/meminfo`, then touch a child key or rewrite `memory/meminfo` repeatedly; observe (1) `qmemmand` logs repeated `ERROR` tracebacks (`Updating meminfo for <xid> failed` / `OverflowError`) to dom0 journald under default `log-level = 30`, and (2) subsequent `do_balance()` and `QMemmanClient.request_mem()` calls fail until the guest is stopped. After rejecting oversized values before mutating `dom.mem_used` and rate-limiting exception logging, observe zero `OverflowError` tracebacks and uninterrupted balancing and VM starts.

- **Duplicate check (`history.tsv` and `ref/tracker/`):**
  **Partially already reported (`ADV:06`), still unfixed in `r43` and `r44`, with a new syslog-flood amplification aspect.**
  - Checked `/srv/lanes/qubeswave/history.tsv:148` and `/srv/lanes/qubeswave/ref/tracker/advisories/02-outside-threat-model-worth-fixing/06-LOW-DOS-qmemman-freeze-and-qubesdb-dom0-memory-exhaustion.md`: the >=306-digit `OverflowError` in `qubes/qmemman/algo.py:42-56` and the fact that `qmemmand.py:167` swallows the error leaving `dom.mem_used` poisoned were previously reported in `ADV:06` (patch exists only in the tracker repo, NOT merged into `trees/r43` or `trees/r44`).
  - **New aspect not mentioned in `ADV:06`:** unthrottled `ERROR`-level `/dev/log` traceback flooding via `qmemmand.py:165-166` (bypassing default `log-level = 30`, also triggerable via child-node writes under `memory/meminfo/<x>`), plus failure of `qmemmand.py:164-166` itself to roll back/clear `dom.mem_used` on any exception from `refresh_meminfo()`.

- **Status in `r44`:**
  **Present (identical vulnerable code).** Verified in `/srv/lanes/qubeswave/trees/r44/qubes-core-admin/qubes/tools/qmemmand.py:165-168` and `/srv/lanes/qubeswave/trees/r44/qubes-core-admin/qubes/qmemman/algo.py:37-59`.

- **Cross-repo variant check:**
  - `qubesidx.py similar -k 10 r43:qubes-core-admin/qubes/tools/qmemmand.py:XSWatcher.meminfo_changed` and `qubesidx.py query --tree all -k 10 "bare except log.exception untrusted xenstore or guest input meminfo overflow"`:
    - `qubes-core-admin/qubes/vm/qubesvm.py:2907-2923` (`QubesVM.get_pref_mem`): checked; reads `/local/domain/{self.xid}/memory/meminfo` and calls `algo.refresh_meminfo_for_domain()` + `algo.pref_mem(domain)` with no length cap, so the same >=306-digit value triggers unhandled `OverflowError` in `qubesd` if `get_pref_mem()` is invoked.
    - `r44/qubes-core-admin/qubes/app.py:564-583` (`QubesHost.get_vm_stats.query_xs_memory`): checked; validates `untrusted_value.isascii() and untrusted_value.isdigit()` -> `int(untrusted_value)` with no digit-length cap (does not multiply by `float`, so avoids `OverflowError`, though returns an arbitrarily large integer up to 2048 digits).
    - `qubes-core-admin/qubes/tools/qmemmand.py:133-138` (`XSWatcher.domain_list_changed`): checked; same bare `except:` + `self.log.exception("do_balance() failed")` pattern, indirectly triggered whenever a domain starts/stops after `dom.mem_used` is poisoned.
    - `qubes-linux-utils/qmemman/meminfo-writer.c:97-103,119-146`: checked; runs inside the guest (writes `memory/meminfo`), not a higher-trust consumer.

- **Confidence:** `medium`. The code path, `OverflowError` persistence, and unthrottled `ERROR`-level syslog call bypassing `log-level = 30` are directly verified in source on both `r43` and `r44` (and the underlying `OverflowError` was previously live-verified in `ADV:06`). Rated `medium` overall because the core balancing-freeze mechanism is already tracked in `ADV:06` (unfixed upstream), dom0 `systemd-journald` rate-limiting may cap persisted disk growth during rapid bursts, and impact is availability-only (DoS).
