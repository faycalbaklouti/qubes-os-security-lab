# Security Audit Findings - Chunk Q44-G-0128

Chunk: `Q44-G-0128` (tree `r44`, class `G`, 656 lines, 15 functions)
Files:
- `qubes-core-admin/qubes/tools/qmemmand.py:1-344`
- `qubes-core-admin/qubes/tools/qubesd.py:1-113`
- `qubes-core-admin/qubes/tools/qubesd_query.py:1-199`

---

## LEAD Q44-G-0128-01 | qubes-core-admin/qubes/tools/qmemmand.py:146 | Oversized guest XenStore memory/meminfo poisons qmemmand state and persistently stalls global memory balancing and VM starts

- **Trust boundary & call chain:**
  `guest -> dom0` (any running unprivileged qube with memory balancing enabled -> dom0 `qmemmand` service).
  1. On VM start, dom0 grants the guest ownership/write permissions on `/local/domain/<xid>/memory/meminfo` (`qubes-core-admin/qubes/vm/qubesvm.py:3264-3270`).
  2. `XSWatcher.domain_list_changed()` watches `/local/domain/<domid>/memory/meminfo` (`qubes-core-admin/qubes/tools/qmemmand.py:120-126`).
  3. On a guest write, `XSWatcher.watch_loop()` (`qubes-core-admin/qubes/tools/qmemmand.py:171-177`) invokes `XSWatcher.meminfo_changed(domid)` (`qubes-core-admin/qubes/tools/qmemmand.py:146-169`).
  4. `meminfo_changed()` passes `untrusted_meminfo_key` directly to `system_state.refresh_meminfo(domid, untrusted_meminfo_key)` (`qubes-core-admin/qubes/tools/qmemmand.py:165` -> `qubes-core-admin/qubes/qmemman/systemstate.py:452-462`).
  5. `refresh_meminfo()` calls `qubes.qmemman.algo.refresh_meminfo_for_domain()` (`qubes-core-admin/qubes/qmemman/algo.py:37-51`), which parses any ASCII-digit string without a length/range cap and stores `dom.mem_used = int(untrusted_meminfo) * 1024`, then calls `self.do_balance()` (`systemstate.py:462`).
  6. `do_balance()` -> `algo.balance()` -> `algo.mem_info()` -> `algo.needed_mem()` -> `algo.pref_mem()` (`algo.py:54-60`) computes `dom.mem_used * CACHE_FACTOR` (float `1.3`), raising `OverflowError: int too large to convert to float` once `dom.mem_used` reaches ~309 digits (input >= 306 digits).
  7. `meminfo_changed()` catches `BaseException` (`qmemmand.py:166-167`), logs the exception, and returns **without reverting or clearing `dom.mem_used`**. Every future `do_balance()` call (from any qube's meminfo update or domain lifecycle event) and every `QMemmanReqHandler.handle()` `do_balloon()` / `claim_mem()` call when starting a new VM that needs memory reclamation hits the same `OverflowError` on the poisoned `dom` entry.

- **Attacker-controlled data, vulnerable code, and failure mode:**
  The attacker controls the byte string stored in `/local/domain/<domid>/memory/meminfo` (up to the XenStore per-node quota, default 2048 bytes).

  Vulnerable code in `qubes-core-admin/qubes/tools/qmemmand.py:146-169`:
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
  ```

  Paired with `qubes-core-admin/qubes/qmemman/algo.py:37-60`:
  ```python
  def sanitize_and_parse_meminfo(untrusted_meminfo) -> Optional[int]:
      if not untrusted_meminfo:
          return None
      if not untrusted_meminfo.isdigit():
          return None
      return int(untrusted_meminfo) * 1024
  ...
  def pref_mem(dom) -> int:
      mem_used = dom.mem_used * CACHE_FACTOR
  ```

  Because neither `meminfo_changed()` nor `sanitize_and_parse_meminfo()` enforces an upper bound on digit length or value (and `meminfo_changed()` catches and swallows the resulting `OverflowError` without clearing `dom.mem_used`), a single write from one untrusted qube permanently wedges global memory balancing and causes `do_balloon()` (`QMemmanReqHandler.handle`, `qmemmand.py:218-222`) to abort with `OverflowError` (returning no reply / closing the socket, so `QMemmanClient.request_mem()` fails with `QubesMemoryError`) whenever another qube starts and requires memory reclamation, until the attacking qube is shut down.

- **Preconditions under Qubes OS defaults & unverified assumptions:**
  - Precondition: Any running qube with `maxmem > 0` (the Qubes OS default for standard AppVMs/DispVMs/TemplateVMs) and root inside that qube (required to access `/dev/xen/xenbus` to write XenStore). No user interaction is needed.
  - Note on threat model: Availability-only (cross-boundary persistent DoS against dom0 `qmemmand` affecting other qubes' memory allocation and startup); no cross-qube confidentiality or integrity breach.
  - Unverified assumption in this source-only review: live guest-to-dom0 XenStore write of >=306 digits under current xenstored quota (default xenstored node size quota is 2048 bytes, which easily accommodates 310 digits, and prior advisory `ADV:06` confirmed the `OverflowError` in installed dom0 Python code but noted a live guest write was not yet executed end to end).

- **Decisive observation for verification:**
  From a running default AppVM with `maxmem > 0`, write a 310-digit ASCII decimal string to XenStore key `memory/meminfo`. Observe in dom0 `qmemmand` logs `OverflowError: int too large to convert to float` on that update and on subsequent meminfo updates from *other* healthy qubes, and observe a subsequent `qvm-start` of another qube (when Xen free memory is below the new VM's boot requirement so `do_balloon()` runs) failing with `QubesMemoryError` / closed qmemman socket until the offending qube is shut down.

- **Duplicate check (`history.tsv` & `ref/tracker/`):**
  **Already reported in tracker, still unfixed upstream.** Documented as Part 1 of `ADV:06-LOW-DOS-qmemman-freeze-and-qubesdb-dom0-memory-exhaustion` (`ref/tracker/advisories/02-outside-threat-model-worth-fixing/06-LOW-DOS-qmemman-freeze-and-qubesdb-dom0-memory-exhaustion.md`) and `ref/tracker/audit/phase1/core-admin.md:18`. Checked `trees/r44`: upstream `qubes-core-admin` has not fixed either `qmemmand.py` or `algo.py`.

- **Other tree (`r43`) status:**
  **Present in `r43` as well.** `r43/qubes-core-admin/qubes/tools/qmemmand.py:146-169` and `r43/qubes-core-admin/qubes/qmemman/algo.py:37-60` contain the exact same unbounded parsing, float multiplication, and bare `except:` without state rollback.

- **Cross-repo variant check (`qubesidx.py`):**
  - `qubesidx.py similar r44:qubes-core-admin/qubes/tools/qmemmand.py:XSWatcher.meminfo_changed -k 10`:
    Checked top hits: `qubes/qmemman/algo.py:refresh_meminfo_for_domain` (part of this chain), `qubes/qmemman/systemstate.py:refresh_meminfo` (part of this chain), `qubes/tools/qmemmand.py:XSWatcher.domain_list_changed` (reads dom0-owned `/local/domain/<domid>/domid`), `qubes/qmemman/systemstate.py:refresh_mem_actual` (reads dom0-owned `hotplug-max`/`static-max`), `qubes-linux-utils/qmemman/meminfo-writer.c:update` (guest-side writer).
  - `qubesidx.py query --tree r44 -k 10 "xenstore watch untrusted guest memory meminfo parse int overflow"`:
    Checked top hits, including **`qubes-core-admin/qubes/app.py:564-583` (`QubesHost.get_vm_stats.query_xs_memory`)**:
    - Inspected `qubes/app.py:564-583`: reads guest-writable `/local/domain/<domid>/memory/meminfo` and `memory/swapinfo`, checks `untrusted_value.isascii() and untrusted_value.isdigit()`, and converts `int(untrusted_value)` with no upper bound on digit count. Unlike `qmemmand`, `get_vm_stats` does not multiply it by a float (so it avoids `OverflowError`), though a guest can report an arbitrarily large integer (~2000 digits) into `admin.vm.Stats` responses (`memory_with_swap_used` / `swap_used`). Noted as a minor sibling (no crash in `qubesd` itself).

- **Confidence:** `high` — The exact code path from guest-owned XenStore node `memory/meminfo` through `meminfo_changed()` to `OverflowError` and persistent state poisoning is verified line-by-line in both `r44` and `r43` and already confirmed in dom0 Python execution in `ADV:06`.

---

## LEAD Q44-G-0128-02 | qubes-core-admin/qubes/tools/qmemmand.py:171 | Unthrottled single-threaded XenStore watch loop allows a compromised guest to flood memory/meminfo watches and starve qmemmand GLOBAL_LOCK and domain lifecycle handling

- **Trust boundary & call chain:**
  `guest -> dom0` (any running unprivileged qube with `maxmem > 0` -> dom0 `qmemmand` service).
  1. Dom0 grants each running qube with `maxmem > 0` ownership of `/local/domain/<xid>/memory/meminfo` (`qubes-core-admin/qubes/vm/qubesvm.py:3264-3270`).
  2. `XSWatcher.domain_list_changed()` registers a XenStore watch on `/local/domain/<domid>/memory/meminfo` (`qubes-core-admin/qubes/tools/qmemmand.py:120-125`). In XenStore, watches fire on every write to the watched node *and* any child node created beneath it.
  3. `XSWatcher.watch_loop()` (`qubes-core-admin/qubes/tools/qmemmand.py:171-177`) runs in a single thread (the main thread started at `qmemmand.py:344`), reading watch events one-by-one from `self.handle.read_watch()` and synchronously dispatching `token.func(self, token.param)` without coalescing queued events or applying any per-domain rate limit.
  4. Each event invokes `XSWatcher.meminfo_changed(domid)` (`qmemmand.py:146-169`), which acquires `GLOBAL_LOCK`, calls `system_state.refresh_meminfo()` -> `do_balance()` (`systemstate.py:452-462,553-623`).
  5. Inside `do_balance()` (while still holding `GLOBAL_LOCK`), `qmemmand` invokes `xc.domain_getinfo()`, reads `hotplug-max` and `static-max` from XenStore for every domain, invokes `xc.physinfo()`, computes `algo.balance()`, and—whenever the guest alternates its reported `memory/meminfo` by enough to satisfy `is_balance_req_significant()` (`total_mem_transfer > 150 MiB` or `0 < last_target < pref` with `mem_change > 15 MiB`)—enters the retry loop at `systemstate.py:576-604` that sleeps up to `5 * BALLOON_DELAY` (`0.5 s`) per acceptor domain **while holding `GLOBAL_LOCK`**, and writes `/var/run/qubes/qmemman-avail-mem` and syslog entries.
  6. Meanwhile, `QMemmanReqHandler.handle()` (`qmemmand.py:188-254`, running on the single-threaded `socketserver.UnixStreamServer` thread started at `qmemmand.py:343`) must acquire `GLOBAL_LOCK` (`qmemmand.py:212`) to serve `qubesd` requests (`request_mem`, `save_mem`, `claim_mem`, `set_mem`). Moreover, `@introduceDomain` and `@releaseDomain` events share the exact same FIFO XenStore watch queue as guest `memory/meminfo` events.

- **Attacker-controlled data, vulnerable code, and failure mode:**
  The attacker controls the write rate, values (oscillating between small and large valid `mem_used` values to repeatedly trigger `is_balance_req_significant()` and slow-balloon sleep cycles), and child nodes under `/local/domain/<domid>/memory/meminfo`.

  Vulnerable code in `qubes-core-admin/qubes/tools/qmemmand.py:146-177`:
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
  1. **FIFO watch queue backlog & lifecycle starvation:** Every guest write to `memory/meminfo` (or `memory/meminfo/<child>`) enqueues a watch event in `xenstored` for dom0's `qmemmand` connection (note: dom0's watch connection is exempt from guest watch quotas). Because `watch_loop()` never drains/coalesces duplicate pending `meminfo` events for the same `domid` and never throttles per-domain updates, a guest can build an unbounded backlog of watch events ahead of `@introduceDomain` and `@releaseDomain`, delaying domain addition/removal tracking and causing `qmemmand` to execute thousands of redundant `do_balance()` passes.
  2. **`GLOBAL_LOCK` starvation & VM startup blocking:** When the guest oscillates valid `memory/meminfo` values (and/or refuses to balloon promptly while reporting changes, or triggers repeated `0.5 s` waits per acceptor in `do_balance()`), `meminfo_changed()` holds `GLOBAL_LOCK` for prolonged periods and immediately re-acquires it on the next queued watch event in a tight loop. Because `QMemmanReqHandler.handle()` contends for the same unqueued `threading.Lock()` (`GLOBAL_LOCK`), `qubesd` calls to `request_mem()`, `save_mem()`, `claim_mem()`, and preloaded-DispVM `set_mem()` can be severely delayed or starved, stalling VM starts/reboots across the host.
  3. **Dom0 CPU / syslog / xenstored amplification:** Each guest write triggers full hypervisor + XenStore scans across all domains and `INFO`/`WARNING` syslog writes (`systemstate.py:501-551,568`) with zero rate limiting.

- **Preconditions under Qubes OS defaults & unverified assumptions:**
  - Precondition: Any running qube with `maxmem > 0` (Qubes OS default) and root inside that qube (to write XenStore directly via `/dev/xen/xenbus`). No user interaction required.
  - Note on threat model: Availability / cross-boundary DoS (dom0 `qmemmand` responsiveness, `qubesd` VM start latency, dom0 CPU/log load); no confidentiality or integrity break. Under Qubes OS's XSA/QSB policy, pure DoS is generally prioritized as low/outside QSB bar, though persistent cross-qube VM-start disruption in dom0 is still a notable cross-boundary availability defect.
  - Unverified assumptions: Exact rate at which `xenstored` delivers watch events from a single guest domain under Xen's per-guest xenstored transaction/quota limits, and whether Python's `threading.Lock` fairness on Linux prevents total indefinite starvation vs. multi-second/multi-minute blocking when `do_balance()` sleeps inside `GLOBAL_LOCK`.

- **Decisive observation for verification:**
  In a running default AppVM (`maxmem > 0`), continuously write alternating valid decimal values (e.g., `100000` and `4000000`) to XenStore `memory/meminfo` in a tight loop while measuring (a) `qmemmand` CPU usage, syslog volume, and XenStore watch backlog in dom0, (b) time taken for `qvm-start` of an unrelated qube to complete `request_mem()`, and (c) delay in `qmemmand` processing `@introduceDomain` / `@releaseDomain` events for another qube.

- **Duplicate check (`history.tsv` & `ref/tracker/`):**
  **New.** Checked `history.tsv` and `ref/tracker/`:
  - `ADV:06` covers only the 310-digit `OverflowError` crash in `algo.py:56` / `qmemmand.py:167` (and QubesDB unbounded memory growth).
  - Closed PR `QubesOS/qubes-core-admin#1006` (`qmemman: do not re-balance surplus on every meminfo update`) was a benign performance optimization for surplus rebalancing; it did not address adversarial watch-queue flooding, missing per-domain rate limiting/coalescing in `XSWatcher.watch_loop`/`meminfo_changed`, or `GLOBAL_LOCK` starvation.

- **Other tree (`r43`) status:**
  **Present in `r43` as well.** `r43/qubes-core-admin/qubes/tools/qmemmand.py:146-177` has identical `meminfo_changed()` and `watch_loop()` implementations with no event coalescing or per-domain rate limiting.

- **Cross-repo variant check (`qubesidx.py`):**
  - `qubesidx.py similar r44:qubes-core-admin/qubes/tools/qmemmand.py:XSWatcher.watch_loop -k 10`:
    Checked top hits:
    - `qubes-core-admin/qubes/vm/__init__.py:650-669` (`LocalVM._qdb_watch_reader`): watches per-VM QubesDB in `qubesd`'s asyncio event loop. Each guest can write to watched QubesDB paths (if any exist for that VM) triggering `read_watch()` callbacks on `qubesd`'s single asyncio loop, though QubesDB watches are registered per-path (e.g. `/qubes-keyboard`, `/qubes-tools` — generally dom0-written or sparse) and `qubes-core-qubesdb#88` separately targets QubesDB write caps.
    - `qubes-core-agent-linux/qubesagent/firewall.py:344-405` (`FirewallWorker.main`): watches QubesDB inside `sys-firewall`, where `/qubes-firewall/` entries are written by trusted dom0, not downstream AppVMs.
    - `qubes-core-admin/qubes/api/__init__.py:554-561` (`QubesDaemonProtocol.watch_hangup`): monitors local Unix socket hangup only.
  - `qubesidx.py query --tree r44 -k 10 "read_watch xenstore watch loop untrusted guest flood global lock starvation"`:
    Checked top hits:
    - `qubes-linux-utils/not-script/not-script.c:370-551` (`main`): stubdom/guest helper watching a single xenstore path (`OPENED_KEY`) until opened once, then exiting.
    - `qubes-core-vchan-xen/vchan/io.c:149-171` (`libvchan__arm_death_watch`): watches `@releaseDomain` (hypervisor-triggered only).
    - `qubes-core-qubesdb/client/qdb-client.c:780-812` & `python/qubesdb.c:291-362`: QubesDB watch client bindings (no global lock contention comparable to `qmemmand`).

- **Confidence:** `medium` — The lack of event coalescing, lack of per-domain rate limiting, synchronous `do_balance()` (with up to `0.5s` sleeps per acceptor under `GLOBAL_LOCK`), and shared FIFO watch queue with `@introduceDomain`/`@releaseDomain` are all directly confirmed in source (`r44` and `r43`). Rated `medium` rather than `high` because actual blocking severity under real `xenstored` guest-rate limits and Linux `threading.Lock` scheduling requires live measurement, and the impact is availability-only (DoS).
