# Security Audit Findings: Q43-D-0063

Chunk: `qubes-core-admin/qubes/qmemman/systemstate.py:1-559` (tree `r43`, class `R43D`).

---

## LEAD Q43-D-0063-01 | qubes-core-admin/qubes/qmemman/systemstate.py:538 | Uncapped stuck-balance fallback raises `xc.domain_setmaxmem` above `dom.mem_max` (permanent `maxmem` bypass / host RAM theft) and can shrink acceptors including dom0 below `dom.mem_actual`

- **Trust boundary:** `guest -> dom0` (compromised AppVM / DispVM / TemplateVM, or two colluding qubes, attacking dom0 `qmemmand` and host-wide memory isolation / dom0 availability).
- **Exact call chain:**
  1. Guest writes `/local/domain/<domid>/memory/meminfo` (guest-writable via `qubes/vm/qubesvm.py:2837`).
  2. `qubes/tools/qmemmand.py:174` (`XSWatcher.watch_loop`) -> `qubes/tools/qmemmand.py:164` (`XSWatcher.meminfo_changed`).
  3. `qubes/qmemman/systemstate.py:396` (`SystemState.refresh_meminfo`) -> `qubes/qmemman/systemstate.py:490` (`SystemState.do_balance`).
  4. `qubes/qmemman/systemstate.py:517-544` (wait loop + timeout fallback) -> `qubes/qmemman/systemstate.py:88-117` (`SystemState.get_free_xen_mem`) and `qubes/qmemman/systemstate.py:178-205` (`SystemState.mem_set`).
- **Attacker control, vulnerable code, and what goes wrong:**
  An untrusted guest controls its XenStore `/local/domain/<domid>/memory/meminfo` value, its timing of voluntary Xen page releases (`XENMEM_decrease_reservation`), and whether it populates newly allowed pages (`XENMEM_populate_physmap`) and refuses later balloon-down requests.

  Vulnerable code in `qubes/qmemman/systemstate.py:516-544`:
  ```python
            ntries = 5
            while (
                self.get_free_xen_mem() - (mem - dom.mem_actual)
                < 0.9 * XEN_FREE_MEM_LEFT
            ):
                self.log.debug(
                    "do_balance dom={!r} sleeping ntries={}".format(
                        domid, ntries
                    )
                )
                time.sleep(BALLOON_DELAY)
                self.refresh_mem_actual()
                if dom.paused:
                    break
                ntries -= 1
                if ntries <= 0:
                    # Waiting hasn't helped. Find which domain got stuck and
                    # abort balance (after distributing what we have).
                    self.debug_stuck_balance(
                        domid, memset_reqs, prev_mem_actual
                    )
                    assert isinstance(dom.mem_actual, int)
                    self.mem_set(
                        domid,
                        self.get_free_xen_mem()
                        + dom.mem_actual
                        - XEN_FREE_MEM_LEFT,
                    )
                    return
  ```
  Called `mem_set` in `qubes/qmemman/systemstate.py:187-190`:
  ```python
        try:
            self.xc.domain_setmaxmem(
                int(domid), int(val / 1024) + 1024
            )  # LIBXL_MAXMEM_CONSTANT=1024
            self.xc.domain_set_target_mem(int(domid), int(val / 1024))
  ```
  And `get_free_xen_mem` in `qubes/qmemman/systemstate.py:89-100`:
  ```python
        xen_free = int(
            self.xc.physinfo()["free_memory"] * 1024 * MEM_OVERHEAD_FACTOR
        )
        ...
        assigned_but_unused = functools.reduce(
            lambda acc, dom: acc + max(0, dom.last_target - dom.mem_current),
            self.dom_dict.values(),
            0,
        )
  ```

  Two opposing failures occur because the fallback target `self.get_free_xen_mem() + dom.mem_actual - XEN_FREE_MEM_LEFT` is never clamped to `[dom.mem_actual, min(mem, dom.mem_max)]`, and `while` is not re-checked after the 5th sleep:
  1. **Upward `maxmem` cap bypass (permanent host RAM theft):** On the 5th iteration (`ntries == 1`), `do_balance()` enters `time.sleep(0.1)` because `get_free_xen_mem()` was still insufficient before the sleep. If free Xen memory jumps during that 5th 0.1s window (deterministically when a colluding donor qube `M1` waits ~0.42s before releasing memory via `XENMEM_decrease_reservation`, or opportunistically when honest donors releasing memory for multiple acceptors finish during `M`'s 5th sleep, or another VM exits), `ntries` hits `0` and `do_balance()` immediately calls `self.mem_set(domid, get_free_xen_mem() + dom.mem_actual - 50 MiB)` without capping at `mem` or `dom.mem_max`. `mem_set()` calls `xc.domain_setmaxmem()`, raising Xen's hypervisor `d->max_pages` limit above the qube's configured `maxmem` (potentially granting all free host RAM). A compromised guest can immediately invoke `XENMEM_populate_physmap` to claim the raised pages and refuse all subsequent voluntary balloon-down requests; later `xc.domain_setmaxmem()` reductions do not reclaim already-populated pages in Xen, so the qube permanently retains host RAM far beyond its `maxmem` quota (even when an administrator explicitly lowered `maxmem` to constrain an untrusted qube), starving dom0 and other qubes.
  2. **Downward acceptor shrink (including `dom0`), donor deadlock, and dom0 `ERROR` log flood:** Conversely, whenever `get_free_xen_mem() < XEN_FREE_MEM_LEFT` (50 MiB), the fallback computes `target < dom.mem_actual`, shrinking an acceptor (including `dom0`) below its current allocation and ignoring `pref_mem(dom)` and `MIN_PREFMEM` (even going negative if `get_free_xen_mem() + dom.mem_actual < 50 MiB`). Worse, donors whose reduction `dom.mem_actual - mem` does not bring `xenfree` to `45 MiB` also deadlock in the `while` loop before being asked to free memory. A single default 4000 MiB AppVM can actively push `get_free_xen_mem()` from `50 MiB` down to `~20.5 MiB` (`< XEN_FREE_MEM_MIN = 25 MiB`) by voluntarily releasing ~3800 MiB via `XENMEM_decrease_reservation` while reporting high `mem_used` (`last_target = 4000 MiB`), because `get_free_xen_mem()` scales `free_memory` by `MEM_OVERHEAD_FACTOR = 1/1.00781` while subtracting unscaled `assigned_but_unused` (~29.5 MiB phantom deficit). That also triggers `self.log.error(... dom_dict=...)` at `systemstate.py:110-116` on every `get_free_xen_mem()` call, flooding dom0 syslog with full `dom_dict` dumps.
- **Preconditions under Qubes OS defaults & unverified assumptions:**
  - Defaults: `qmemmand` runs in dom0 with dynamic memory balancing enabled for default AppVMs (`maxmem = 4000 MiB`, `XEN_FREE_MEM_LEFT = 50 MiB`, `XEN_FREE_MEM_MIN = 25 MiB`, `BALLOON_DELAY = 0.1s`).
  - Upward bypass: deterministic with two colluding memory-balanced qubes (donor `M1` + acceptor `M2` with `M2.mem_actual < M2.mem_max`), or timing-dependent with one compromised acceptor qube when honest donors are releasing memory for multiple acceptors.
  - Unverified assumption (source-only review): exact Xen 4.19 `XENMEM_populate_physmap` ceiling behavior for PVH/HVM guests when `d->max_pages` is raised above XenStore `static-max` without `use_memory_hotplug` (Xen's `populate_physmap` checks `d->tot_pages + nr <= d->max_pages`, not XenStore `static-max`, and for `use_memory_hotplug=True` `mem_set` also raises XenStore `static-max`).
- **Decisive observation for verification:**
  - Upward: With donor `D` and acceptor `M` (`M.mem_max = 1000 MiB`, `M.mem_actual = 500 MiB`), trigger `do_balance()` where `D` releases `2000 MiB` during `M`'s 5th `0.1s` sleep; observe `xc.domain_setmaxmem(M, > 1000 MiB)` (e.g., `~2450 MiB`) called in `qmemmand`, verify `M` populates pages above `1000 MiB` (`xl list` / `xc.domain_getinfo` shows `mem_kb > 1024000`), and confirm `M` retains >1000 MiB after subsequent `do_balance()` attempts to shrink it back.
  - Downward / `MEM_OVERHEAD_FACTOR`: From one 4000 MiB AppVM with `xenfree = 50 MiB`, voluntarily decrease reservation by 3800 MiB while keeping `meminfo` at `4000000`; observe `get_free_xen_mem()` drop below `25 MiB`, `qmemmand` emit `ERROR: Xen free = ... too small to satisfy assignments!`, and a subsequent stuck balance shrink an acceptor (e.g., `dom0`) below its pre-balance `mem_actual`.
- **Duplicate check:**
  - `ref/tracker/proofs/QubesOS__qubes-core-admin__qmemman-balance-guards` (`EXP-U17/finding-06`, tracker-only `[bug:low]`, never submitted upstream) reported the downward acceptor shrink and donor wait in `do_balance:517-544`, and its unsubmitted patch clamped `min(mem, dom.mem_actual + avail)`.
  - `ref/tracker/proofs/QubesOS__qubes-core-admin__1006-withdraw` observed the upward overshoot (`target1 3041.476 MiB > maxmem1 3000 MiB`) in mocked tests only as a transient perf/correctness glitch assuming honest guests would shrink back.
  - **New security aspect & new sub-bug:** Neither tracker record identified the adversarial `maxmem` bypass / permanent host RAM retention via `XENMEM_populate_physmap` or the guest-triggerable `MEM_OVERHEAD_FACTOR` phantom deficit + `ERROR` log flood in `get_free_xen_mem`. Not fixed in `r43` or `r44`.
- **Present in `r44`?** Yes — identical vulnerable code at `trees/r44/qubes-core-admin/qubes/qmemman/systemstate.py:142-176` (`get_free_xen_mem`), `:239-266` (`mem_set`), and `:591-619` (`do_balance`).
- **Cross-repo variant check:**
  - `qubesidx.py similar r43:qubes-core-admin/qubes/qmemman/systemstate.py:SystemState.do_balance` (top hits: `algo.py:balance`, `systemstate.py:debug_stuck_balance`, `is_balance_req_significant`, `do_balloon`, `do_balloon_dom`) and `similar SystemState.get_free_xen_mem` (top external hit: `qubes-core-admin/qubes/app.py:QubesHost.get_free_xen_memory:345-354`, checked — returns raw `physinfo()["free_memory"]` without `assigned_but_unused`, clean).
  - `qubesidx.py query --tree all "domain_setmaxmem mem_set unclamped target exceed maxmem xenfree fallback"` (top hits: `r44`/`r43` `systemstate.py:SystemState.mem_set`, `r44` `qubesvm.py:on_property_set_maxmem:3342-3355` — checked, dom0-only property handler writing `hotplug-max`, clean) and `query --tree all "MEM_OVERHEAD_FACTOR free_memory assigned_but_unused physinfo"` (hits confined to `r43`/`r44` `systemstate.py:get_free_xen_mem` and `app.py:get_free_xen_memory`).
- **Confidence:** `high` — the unclamped arithmetic, missing post-sleep re-check, `xc.domain_setmaxmem` call, and `MEM_OVERHEAD_FACTOR` mismatch are directly verified in source, and both upward overshoot and downward shrink were already reproduced in mocked `qmemman` runs in the tracker.

---

## LEAD Q43-D-0063-02 | qubes-core-admin/qubes/qmemman/systemstate.py:469 | Guest bypass of stuck-domain exclusion (`slow_memset_react` unused, exact-equality progress checks, and guest-resettable `no_progress`) enables persistent `GLOBAL_LOCK` starvation, VM-start DoS, and dom0 syslog flooding

- **Trust boundary:** `guest -> dom0` (single compromised AppVM / DispVM / TemplateVM attacking dom0 `qmemmand`, memory balancing for all qubes, new VM starts, and dom0 syslog).
- **Exact call chain:**
  1. Path A (balancing lock starvation & syslog flood): Guest writes `/local/domain/<domid>/memory/meminfo` -> `qubes/tools/qmemmand.py:164` (`XSWatcher.meminfo_changed`, holding `GLOBAL_LOCK` at `:153`) -> `systemstate.py:396` (`refresh_meminfo`) -> `systemstate.py:497` (`clear_outdated_error_markers`) -> `systemstate.py:517-544` (`do_balance` 0.5s wait loop) -> `systemstate.py:456-488` (`debug_stuck_balance`).
  2. Path B (new VM start failure): dom0 `qubes/vm/qubesvm.py:2117` (`request_mem`) -> `qubes/tools/qmemmand.py:219` (`QMemmanReqHandler.handle`, holding `GLOBAL_LOCK`) -> `systemstate.py:224-275` (`do_balloon`) -> `systemstate.py:254-262` (exact-equality progress check).
- **Attacker control, vulnerable code, and what goes wrong:**
  A compromised guest controls `/local/domain/<domid>/memory/meminfo` writes and its voluntary Xen page releases (`XENMEM_decrease_reservation`).

  Vulnerable code in `qubes/qmemman/systemstate.py:467-488` (`debug_stuck_balance`):
  ```python
            if dom.mem_actual > dom.last_target + XEN_FREE_MEM_LEFT / 4:
                # VM didn't react to memory request at all, remove from donors.
                if prev_mem_actual[domid] == dom.mem_actual:
                    self.log.warning(
                        "dom {!r} did not react to memory request (holds {}, "
                        "requested balloon down to {})".format(
                            domid,
                            dom.mem_actual,
                            mem,
                        )
                    )
                    dom.no_progress = True
                else:
                    self.log.warning(
                        "dom {!r} still holds more memory than assigned ({} > "
                        "{})".format(
                            domid,
                            dom.mem_actual,
                            mem,
                        )
                    )
                    dom.slow_memset_react = True
  ```
  Vulnerable code in `qubes/qmemman/systemstate.py:169-174` (`clear_outdated_error_markers`):
  ```python
            if (
                dom.mem_actual <= dom.last_target + XEN_FREE_MEM_LEFT / 2
                or dom.mem_actual < qubes.qmemman.algo.pref_mem(dom)
            ):
                dom.slow_memset_react = False
                dom.no_progress = False
  ```
  Vulnerable code in `qubes/qmemman/systemstate.py:254-262` (`do_balloon`):
  ```python
            for domid, prev_mem in prev_mem_actual.items():
                dom = self.dom_dict[domid]
                if prev_mem == dom.mem_actual:
                    # domain not responding to memset requests, remove it
                    #  from donors
                    dom.no_progress = True
                    self.log.info(
                        "domain {} stuck at {}".format(domid, dom.mem_actual)
                    )
  ```

  Three compounding state-machine defects completely break stuck/malicious-donor exclusion:
  1. **`slow_memset_react` is a dead flag:** Grepping all of `r43` and `r44` confirms `dom.slow_memset_react` is initialized (`domainstate.py:43`), cleared (`systemstate.py:173`), logged (`systemstate.py:448`), and set (`systemstate.py:488`), and NEVER checked anywhere in `algo.py` or `systemstate.py`. When `do_balance()` asks a malicious donor to shrink and sleeps `5 * 0.1s = 0.5s` holding `GLOBAL_LOCK`, releasing a single 4 KiB page makes `prev_mem_actual[domid] == dom.mem_actual` false, so `debug_stuck_balance()` sets only the unused `slow_memset_react = True` and leaves `no_progress = False`. The guest is never excluded, and `do_balance()` returns early at line 544 without balancing remaining qubes or updating `/var/run/qubes/qmemman-avail-mem`.
  2. **Guest-resettable `no_progress`:** Even if a guest releases 0 pages so `no_progress = True` is set, writing a high `memory/meminfo` value immediately satisfies `dom.mem_actual < algo.pref_mem(dom)` in `clear_outdated_error_markers:171`, clearing `dom.no_progress = False`. The guest then writes a low `memory/meminfo` value to re-enter donors and repeat another 0.5s `GLOBAL_LOCK` stall. Because `refresh_meminfo` has no rate limit and default `/etc/qubes/qmemman.conf` sets `log-level = 30` (`WARNING`), the guest can continuously pin `GLOBAL_LOCK` in back-to-back 0.5s sleeps, starve memory balancing for dom0 and all peer qubes, keep `qmemman-avail-mem` permanently stale (disrupting preloaded DispVMs in `dvmtemplate.py:530`), and flood dom0 syslog at `WARNING` level.
  3. **4 KiB trickle defeats `do_balloon()` (new VM starts):** In `do_balloon:256`, per-domain stall detection likewise uses exact equality `prev_mem == dom.mem_actual` with no minimum per-domain release rate. A guest holding surplus memory (e.g., 4000 MiB with low reported `meminfo`, appearing to have 3800 MiB available) that releases 4 KiB every 0.1s via `XENMEM_decrease_reservation` never gets `no_progress = True`. It keeps absorbing a large fraction of `algo.balloon()`'s proportional request across iterations until the global `CHECK_DELTA` (300 MiB over 3s) check at `systemstate.py:248-252` returns `False`, failing `qvm-start` (`QubesMemoryError`) even when honest qubes held enough reclaimable memory to start the new VM.
- **Preconditions under Qubes OS defaults & unverified assumptions:**
  - Default Qubes OS 4.3 installation: any single running memory-balanced AppVM (`maxmem = 4000 MiB` default) with root inside the VM (standard Qubes guest privilege model: guest root is untrusted).
  - Requires at least one other domain needing memory (normal state under memory contention, or when starting a new VM via `do_balloon`).
  - No unverified assumptions in the Python logic; exact XenStore watch queue pacing under sustained 2 Hz toggling has not been measured live.
- **Decisive observation for verification:**
  - Balancing stall / syslog flood: In a single test qube holding >500 MiB above `MIN_PREFMEM`, write low `memory/meminfo`, release 4 KiB during the 0.5s balance window (or alternate high/low `memory/meminfo` without releasing), and observe repeated `WARNING` entries in `journalctl -u qubes-qmemman`, `dom.no_progress` remaining `False` (or immediately resetting), other qubes failing to receive memory, and `qmemman-avail-mem` mtime stalling.
  - `do_balloon` failure: With honest qubes having enough freeable memory for a new VM and the test qube holding larger nominal surplus while trickling 4 KiB every 0.1s, run `qvm-start` and observe `do_balloon()` return `False` (`QubesMemoryError`) without marking the trickling qube `no_progress = True`.
- **Duplicate check:** **New** — not in `/srv/lanes/qubeswave/history.tsv` or `/srv/lanes/qubeswave/ref/tracker/`. (Grepping `ref/tracker/{advisories,proofs,docs}` for `slow_memset_react`, `debug_stuck_balance`, and `prev_mem_actual` shows only raw journal captures and `EXP-U17/finding-06`'s unrelated `mem_actual is None` guard.)
- **Present in `r44`?** Yes — identical vulnerable code at `trees/r44/qubes-core-admin/qubes/qmemman/systemstate.py:219-235` (`clear_outdated_error_markers`), `:316-324` (`do_balloon`), `:529-561` (`debug_stuck_balance`), and `:591-619` (`do_balance`), with `slow_memset_react` likewise never checked in `r44` `algo.py` or `systemstate.py`.
- **Cross-repo variant check:**
  - `qubesidx.py similar r43:qubes-core-admin/qubes/qmemman/systemstate.py:SystemState.debug_stuck_balance` and `similar SystemState.do_balloon` (top hits: `systemstate.py:do_balance`, `do_balloon`, `do_balloon_dom`, `inhibit_balloon_up`, `algo.py:balance`, `algo.py:balloon` — note `do_balloon_dom:365-374` checks per-domain rate `transfer_speed_mib < CHECK_MB_S` rather than exact equality, confirming `do_balloon` and `debug_stuck_balance` lack the rate check).
  - `qubesidx.py query --tree all "no_progress slow_memset_react prev_mem_actual balloon stall timeout"` (top hits: `r44`/`r43` `systemstate.py:do_balloon`, `do_balloon_dom`, `inhibit_balloon_up` — no sibling outside `qmemman`).
- **Confidence:** `high` — every branch, lock scope, and default log-level setting is directly verified in source (`systemstate.py`, `algo.py`, `qmemmand.py`, `etc/qmemman.conf`).

---

## LEAD Q43-D-0063-03 | qubes-core-admin/qubes/qmemman/systemstate.py:394 | Unbounded guest `memory/meminfo` integer causes persistent `OverflowError` across `do_balance`, `do_balloon`, `do_balloon_dom`, `clear_outdated_error_markers`, and `print_stats`, wedging `qmemman`

- **Trust boundary:** `guest -> dom0` (any single compromised AppVM / DispVM / TemplateVM persistently wedging dom0 `qmemmand` memory balancing, new VM starts, and preloaded DispVM pauses).
- **Exact call chain:**
  1. Guest writes `>=306` ASCII digits (e.g., 310 `'9'`s; XenStore permits entries up to 2048 bytes) to `/local/domain/<domid>/memory/meminfo`.
  2. `qubes/tools/qmemmand.py:164` (`XSWatcher.meminfo_changed`) -> `systemstate.py:393-396` (`SystemState.refresh_meminfo`) -> `algo.py:47-51` (`refresh_meminfo_for_domain`) -> `algo.py:37-44` (`sanitize_and_parse_meminfo`, storing `int * 1024` in `dom.mem_used`).
  3. Subsequent `algo.pref_mem(dom)` (`algo.py:56`: `dom.mem_used * CACHE_FACTOR`) raises `OverflowError: int too large to convert to float` at:
     - `systemstate.py:171` (`clear_outdated_error_markers`, called from `do_balance:497`);
     - `systemstate.py:499` (`do_balance` -> `algo.balance`);
     - `systemstate.py:418` (`is_balance_req_significant`, called from `do_balance:502`);
     - `systemstate.py:443` (`print_stats`, eagerly evaluated before log-level check even for paused/`no_progress` domains, called from `do_balance:505`);
     - `systemstate.py:264` (`do_balloon` -> `algo.balloon`, after `do_balloon:231-233` clears `no_progress = False`);
     - `systemstate.py:310,341` (`do_balloon_dom` when `memset == 0` for preloaded disposables).
- **Attacker control, vulnerable code, and what goes wrong:**
  Vulnerable code in `qubes/qmemman/systemstate.py:386-396`:
  ```python
    def refresh_meminfo(self, domid, untrusted_meminfo_key) -> None:
        self.log.debug(
            "refresh_meminfo(domid={}, untrusted_meminfo_key={!r})".format(
                domid, untrusted_meminfo_key
            )
        )

        qubes.qmemman.algo.refresh_meminfo_for_domain(
            self.dom_dict[domid], untrusted_meminfo_key
        )
        self.do_balance()
  ```
  And eager evaluation in `qubes/qmemman/systemstate.py:436-450` (`print_stats`):
  ```python
    def print_stats(self, xenfree, memset_reqs) -> None:
        for domid, dom in self.dom_dict.items():
            if dom.mem_used is not None:
                self.log.info(
                    "stat: dom {!r} act={} pref={} last_target={}"
                    "{}{}{}".format(
                        domid,
                        dom.mem_actual,
                        qubes.qmemman.algo.pref_mem(dom),
  ```
  Because `algo.sanitize_and_parse_meminfo` validates only `.isdigit()` with no length or maximum bound, `dom.mem_used` stores a >=309-digit integer (`int * 1024`). Every subsequent float multiplication in `algo.pref_mem(dom)` raises `OverflowError`. `qmemmand.py:136,166,236` catches and logs the exception without restarting the daemon or clearing `dom.mem_used`, so memory balancing stops globally, `do_balloon()` fails (preventing any new VM from starting when ballooning is needed, and disconnecting the socket without replying), and `do_balloon_dom()` fails on preloaded DispVM pause until the offending qube is shut down or overwrites `meminfo`. Even if the offending qube is paused or marked `no_progress`, `print_stats:443` still invokes `pref_mem(dom)` eagerly before log-level filtering and crashes `do_balance()`.
- **Preconditions under Qubes OS defaults & unverified assumptions:**
  - Any single compromised memory-balanced qube on a default Qubes OS 4.3 install; no user interaction needed.
  - Note on threat model: pure availability / DoS across `guest -> dom0` (Qubes security policy tracks availability-only DoS outside QSB scope, though still a persistent cross-boundary dom0 DoS).
- **Decisive observation for verification:**
  - Write a 310-digit numeric string to `/local/domain/<domid>/memory/meminfo` from an unprivileged test qube; observe `OverflowError: int too large to convert to float` in `journalctl -u qubes-qmemman` on every subsequent balance event and observe `qvm-start` of another qube fail with `QubesMemoryError` when ballooning is required.
- **Duplicate check:** **Already reported in tracker, still unfixed upstream** — `history.tsv` entry `ADV:06-LOW-DOS-qmemman-freeze-and-qubesdb-dom0-memory-exhaustion` (`ref/tracker/advisories/02-outside-threat-model-worth-fixing/06-LOW-DOS-qmemman-freeze-and-qubesdb-dom0-memory-exhaustion.md`) documented the `algo.py:56` `OverflowError` on `r43`. Additional unmentioned sites inside `systemstate.py` are `print_stats:443` (eager evaluation even for paused/`no_progress` domains) and `do_balloon_dom:310,341`. Still unfixed in both `r43` and `r44`.
- **Present in `r44`?** Yes — identical unbounded parsing in `trees/r44/qubes-core-admin/qubes/qmemman/algo.py:37-44` and identical calls in `trees/r44/qubes-core-admin/qubes/qmemman/systemstate.py:232,326,373,406,452-462,484,511,568-578`.
- **Cross-repo variant check:**
  - `qubesidx.py similar r43:qubes-core-admin/qubes/qmemman/systemstate.py:SystemState.get_free_xen_mem` and `similar SystemState.refresh_meminfo` surfaced a **live sibling variant** in `qubes-core-admin/qubes/vm/qubesvm.py:2907-2925` (`QubesVM.get_pref_mem`), which reads guest-writable `/local/domain/{xid}/memory/meminfo`, calls `algo.refresh_meminfo_for_domain`, and calls `algo.pref_mem(domain) / 1024` inside `qubesd`, raising the same `OverflowError` in `qubesd`!
  - `qubesidx.py query --tree all "sanitize_and_parse_meminfo pref_mem isdigit xenstore meminfo float overflow"` (hits: `r43`/`r44` `algo.py:sanitize_and_parse_meminfo`, `refresh_meminfo_for_domain`, and `qubes-linux-utils/qmemman/meminfo-writer.c:parse` which runs in the untrusted guest).
- **Confidence:** `high` — directly verified in source and already reproduced on shipped dom0 code in `ADV:06`.

---

## LEAD Q43-D-0063-04 | qubes-core-admin/qubes/qmemman/systemstate.py:429 | Unthrottled guest `memory/meminfo` watch handler plus `is_balance_req_significant` surplus term allows continuous full `do_balance()` / `mem_set()` spam across all domains

- **Trust boundary:** `guest -> dom0` (and indirectly `guest -> peer qubes` via continuous `memory/target` XenStore wakeups across all running domains).
- **Exact call chain:**
  1. Guest writes `/local/domain/<domid>/memory/meminfo` in a tight loop (even writing an identical value repeatedly; XenStore fires watches on every write).
  2. `qubes/tools/qmemmand.py:164` (`XSWatcher.meminfo_changed`, acquiring `GLOBAL_LOCK` at `:153`) -> `systemstate.py:396` (`SystemState.refresh_meminfo`) -> `systemstate.py:490` (`SystemState.do_balance`).
  3. `systemstate.py:502` -> `systemstate.py:400-434` (`SystemState.is_balance_req_significant`) -> `systemstate.py:548` (`mem_set` on every domain) + `systemstate.py:554-559` (atomic rewrite of `/var/run/qubes/qmemman-avail-mem`).
- **Attacker control, vulnerable code, and what goes wrong:**
  Vulnerable code in `qubes/qmemman/systemstate.py:386-396` (`refresh_meminfo`) and `410-434` (`is_balance_req_significant`):
  ```python
        # If xenfree to low, return immediately.
        if XEN_FREE_MEM_LEFT - xenfree > MIN_MEM_CHANGE_WHEN_UNDER_PREF:
            self.log.debug("xenfree is too low, returning")
            return True
        ...
        ret = (
            total_mem_transfer + abs(xenfree - XEN_FREE_MEM_LEFT)
            > MIN_TOTAL_MEMORY_TRANSFER
        )
        self.log.debug("is_balance_req_significant return {}".format(ret))
        return ret
  ```
  `refresh_meminfo()` performs no per-domain rate limiting and does not skip unchanged or invalid values before calling `do_balance()` under `GLOBAL_LOCK`. Furthermore, `is_balance_req_significant()` adds `abs(xenfree - XEN_FREE_MEM_LEFT)` to `total_mem_transfer` (`:430`), which is unconditionally `> MIN_TOTAL_MEMORY_TRANSFER` (`150 MiB`) whenever free host RAM exceeds `200 MiB` (the common steady state whenever running VMs are at `maxmem`), and line 410 unconditionally returns `True` whenever `xenfree < 35 MiB`. Consequently, every single XenStore write by a malicious guest forces `qmemmand` to execute a full rebalance: `xc.domain_getinfo()`, `2*N` XenStore reads, `xc.domain_setmaxmem()` + `xc.domain_set_target_mem()` + XenStore `memory/target` writes for every running domain (waking every peer qube's kernel balloon watch), plus creating/chmodding/replacing `/var/run/qubes/qmemman-avail-mem` in dom0. Even when `35 MiB <= xenfree <= 200 MiB`, alternating `memory/meminfo` between low and high achieves the same flood.
- **Preconditions under Qubes OS defaults & unverified assumptions:**
  - Any single compromised memory-balanced qube on a default Qubes OS 4.3 install.
  - Note: XenStore per-domain quota / rate behavior limits raw write throughput, so impact is sustained dom0 CPU / XenStore / hypercall churn and `GLOBAL_LOCK` contention (availability / resource exhaustion, not memory corruption or data leak).
- **Decisive observation for verification:**
  - From one test qube on a host with >200 MiB free Xen RAM, write the same valid string to `/local/domain/<domid>/memory/meminfo` at e.g. 50 Hz and verify `qmemmand` executes full `do_balance()` + `mem_set()` calls across all domains and rewrites `/var/run/qubes/qmemman-avail-mem` on every write, measuring dom0 CPU consumption and `qmemman.sock` request latency.
- **Duplicate check:** **Partially related to closed perf PR `QubesOS/qubes-core-admin#1006`** (listed in `history.tsv` and `ref/tracker/proofs/QubesOS__qubes-core-admin__1006-withdraw`, withdrawn 16 Dec 2026), which targeted the benign surplus-rebalance performance issue (`QubesOS/qubes-issues#11121`) rather than adversarial per-domain write throttling in `refresh_meminfo`/`qmemmand`. Still present in both `r43` and `r44`.
- **Present in `r44`?** Yes — identical code at `trees/r44/qubes-core-admin/qubes/qmemman/systemstate.py:452-500`.
- **Cross-repo variant check:**
  - `qubesidx.py similar r43:qubes-core-admin/qubes/qmemman/systemstate.py:SystemState.refresh_meminfo` (hits: `qmemmand.py:XSWatcher.meminfo_changed:144-167`, `algo.py:refresh_meminfo_for_domain:47-51`, `meminfo-writer.c:update:119-146`).
  - `qubesidx.py query --tree all "xenstore watch untrusted guest write loop lock contention balance rate limit"` (hits: `r44`/`r43` `qmemmand.py:XSWatcher.watch_loop:169-175`, which has no rate limiting on watch dispatch; `r44` `qubes-core-admin/qubes/vm/__init__.py:LocalVM.start_qdb_watch:671-694` checked in `r43:636-659`, watches QubesDB paths asynchronously in `qubesd`).
- **Confidence:** `high` — zero rate limiting in `watch_loop`/`meminfo_changed`/`refresh_meminfo` and the unconditional `abs(xenfree - XEN_FREE_MEM_LEFT) > 150 MiB` trigger in `is_balance_req_significant` are directly verified in source.

---

## LEAD Q43-D-0063-05 | qubes-core-admin/qubes/qmemman/systemstate.py:195 | Unclamped `mem_set` writes negative `memory/target` (and stores negative `last_target`) when `algo.balloon` overshoots via `REQ_SAFETY_NET_FACTOR = 1.05`

- **Trust boundary:** `guest -> dom0` / `guest -> peer qubes` (indirect: compromised guest inflating its own `meminfo` increases balloon pressure on honest donors during dom0 `qvm-start`, driving `mem_set` to write negative or dangerously low `memory/target` to honest victim qubes or dom0).
- **Exact call chain:**
  1. dom0 `qubes/vm/qubesvm.py:2117` (`request_mem`) -> `qubes/tools/qmemmand.py:219` (`QMemmanReqHandler.handle`).
  2. `systemstate.py:264-271` (`SystemState.do_balloon`) -> `qubes/qmemman/algo.py:90-97` (`balloon`, multiplying by `REQ_SAFETY_NET_FACTOR = 1.05` without floor clamp) -> `systemstate.py:178-205` (`SystemState.mem_set`).
- **Attacker control, vulnerable code, and what goes wrong:**
  Vulnerable code in `qubes/qmemman/systemstate.py:178-205`:
  ```python
    def mem_set(self, domid, val) -> None:
        self.log.info("mem-set domain {} to {}".format(domid, val))
        dom = self.dom_dict[domid]
        assert not dom.paused
        dom.last_target = val
        # Can happen in the middle of domain shutdown apparently xc.lowlevel
        # throws exceptions too.
        try:
            self.xc.domain_setmaxmem(
                int(domid), int(val / 1024) + 1024
            )  # LIBXL_MAXMEM_CONSTANT=1024
            self.xc.domain_set_target_mem(int(domid), int(val / 1024))
        except Exception:  # pylint: disable=broad-exception-caught
            pass
        # VM sees about 16MB memory less, so adjust for it here - qmemman
        #  handle Xen view of memory
        # handle Xen view of memory.
        self.xs.write(
            "",
            self.get_xs_path(domid, "target"),
            str(int(val / 1024 - 16 * 1024)),
        )
  ```
  In `algo.balloon()` (`algo.py:90-96`), `mem_target = int(dom.mem_actual - (dom.mem_actual - pref_mem(dom)) * scale * 1.05)` has no lower clamp (`>= pref_mem(dom)` or `>= MIN_PREFMEM`), and `mem_set()` performs no lower-bound check before storing `dom.last_target = val`, calling `xc.domain_setmaxmem`, and subtracting `16 * 1024` KiB for XenStore `memory/target`. For a default `4000 MiB` Qubes AppVM (`dom.mem_actual = 4000 MiB`, `pref_mem = 200 MiB`), when `scale` approaches `1.0`, `mem_target = 4000 - 1.05 * 3800 = 10 MiB`, causing `mem_set()` to set `xc.domain_setmaxmem` to `11 MiB` and write `"-6144"` (negative KiB) to `/local/domain/<victim>/memory/target`. For any donor with `mem_actual > 4200 MiB` and `pref_mem = 200 MiB`, `val` itself becomes negative: `xc.domain_setmaxmem`/`xc.domain_set_target_mem` failures are silently swallowed at `:191-192`, `dom.last_target` becomes negative, and XenStore `memory/target` receives a negative integer. Even at `mem_actual = 3800 MiB`, `mem_target = 20 MiB` (`target = 4 MiB`), pushing an honest victim domain far below `MIN_PREFMEM = 200 MiB` toward guest OOM. A compromised guest holding memory and reporting inflated `meminfo` reduces `available` during a user's `qvm-start`, pushing `scale` toward `1.0` for honest donors.
- **Preconditions under Qubes OS defaults & unverified assumptions:**
  - Requires dom0 to invoke `do_balloon` (e.g., starting a VM) when `mem_size + XEN_FREE_MEM_LEFT - xenfree` is close to `available` (`scale` near `1.0`) and an honest donor holds `>= 4000 MiB` (default AppVM `maxmem`) while reporting low usage (`pref_mem = 200 MiB`).
  - Unverified assumption: exact Linux `xen-balloon` guest driver reaction to a negative ASCII string in `memory/target` (`xenbus_scanf("%llu", ...)` behavior on `"-6144"` vs clamping to `balloon_minimum_target()`).
- **Decisive observation for verification:**
  - Configure a donor domain with `mem_actual = 4000 MiB` and `pref_mem = 200 MiB` (or `4400 MiB` / `200 MiB`), invoke `do_balloon()` with `mem_size + XEN_FREE_MEM_LEFT - xenfree == 3800 MiB` (so `scale == 1.0`), and observe `mem_set()` write `"-6144"` to `/local/domain/<donor>/memory/target` (or negative `dom.last_target` and swallowed `xc` error when `mem_actual = 4400 MiB`).
- **Duplicate check:** **New** — not in `/srv/lanes/qubeswave/history.tsv` or `/srv/lanes/qubeswave/ref/tracker/`.
- **Present in `r44`?** Yes — identical code at `trees/r44/qubes-core-admin/qubes/qmemman/systemstate.py:239-266` and `trees/r44/qubes-core-admin/qubes/qmemman/algo.py:98-105`.
- **Cross-repo variant check:**
  - `qubesidx.py similar r43:qubes-core-admin/qubes/qmemman/systemstate.py:SystemState.mem_set` (hits: `client.py:set_mem`, `domainstate.py:__init__`, `systemstate.py:refresh_mem_actual`, `do_balloon_dom`, `algo.py:refresh_meminfo_for_domain` — no other site writes XenStore `memory/target`).
  - `qubesidx.py query --tree all "domain_setmaxmem mem_set unclamped target exceed maxmem xenfree fallback"` (hits confined to `r43`/`r44` `systemstate.py:mem_set` and dom0 property handlers in `qubesvm.py`/`adminvm.py`).
- **Confidence:** `medium` — the negative-value arithmetic in `algo.balloon` -> `mem_set` is mathematically certain even at default `maxmem = 4000 MiB`, but attacker control is indirect (requires dom0 `qvm-start` near exact memory saturation) and the primary missing clamp is shared with `algo.py:93-95`.

---

## LEAD Q43-D-0063-06 | qubes-core-admin/qubes/qmemman/systemstate.py:312 | `do_balloon_dom` divides `dom.mem_actual` before `refresh_mem_actual` (`TypeError` on `None` via broken `getattr`) and indexes `dom_dict[domid]` without checking presence (`KeyError`)

- **Trust boundary:** `guest -> dom0` (indirect cross-qube trigger when another compromised qube wedges `do_balance` via Lead `Q43-D-0063-03`, or compromised preloaded DispVM template / startup timing disrupting preloaded disposable pausing in dom0 `qubesd`).
- **Exact call chain:**
  1. dom0 `qubes/vm/dispvm.py:618` (`DispVM.on_domain_pre_paused`) -> `qubes/qmemman/client.py:41` (`QMemmanClient.set_mem({self.xid: 0})`) -> `qubes/tools/qmemmand.py:229` (`QMemmanReqHandler.handle`).
  2. `qubes/qmemman/systemstate.py:277-335` (`SystemState.do_balloon_dom`).
- **Attacker control, vulnerable code, and what goes wrong:**
  Vulnerable code in `qubes/qmemman/systemstate.py:297-335`:
  ```python
        for domid, memset in dom_memset.items():
            dom = dom_dict[domid]
            if memset == 0:
                # Domain hasn't sent meminfo back to the server, it is still at
                # the initial amount. pref_mem can't be calculated yet.
                if dom.mem_used is None:
                    self.log.info(
                        "mem requested for dom '%s' is 0 but meminfo was not "
                        + "reported back, skipping ballooning",
                        domid,
                    )
                    succeeded.append(domid)
                    continue
                mem_pref = qubes.qmemman.algo.pref_mem(dom)
                memset_reqs[domid] = mem_pref
                diff = round(getattr(dom, "mem_actual", 0) / mem_pref, 2)
                ...
            else:
                memset_reqs[domid] = memset
                diff = round(dom.mem_actual / memset, 2)
        ...
        actual_mem_ring: dict[str, list[int]] = {}
        while True:
            self.refresh_mem_actual(domid_list)
  ```
  Three defects occur before `self.refresh_mem_actual(domid_list)` is called on line 335:
  1. `DomainState.__init__` (`domainstate.py:29`) initializes `self.mem_actual = None`. Because the attribute exists with value `None`, `getattr(dom, "mem_actual", 0)` at line 312 returns `None` instead of `0`. Whenever a newly added domain has received `meminfo` (or `memset != 0` at line 324) without a prior successful `refresh_mem_actual()` — which happens deterministically if another compromised qube poisoned `do_balance()` via Lead `Q43-D-0063-03` or during a startup race after `domain_list_changed(refresh_only=True)` — `None / mem_pref` raises `TypeError: unsupported operand type(s) for /: 'NoneType' and 'int'`. `QMemmanReqHandler.handle()` catches the exception and closes the socket without sending `OK`/`FAIL`, failing preloaded DispVM memory shrinking before pause.
  2. Line 298 indexes `dom_dict[domid]` directly without checking membership, and `QMemmanReqHandler.handle()` never honors `force_refresh_domain_list`, raising `KeyError` if `set_mem()` arrives before `XSWatcher` processes `@introduceDomain`.
  3. Lines 310 and 341 invoke `algo.pref_mem(dom)` on unbounded `dom.mem_used` (same `OverflowError` vector as Lead `Q43-D-0063-03` if a preloaded DispVM reports >=306 digits).
- **Preconditions under Qubes OS defaults & unverified assumptions:**
  - Preloaded disposables enabled (default or opt-in per disposable template via `preload-dispvm-max` in Qubes 4.3), plus either a concurrent `do_balance` failure (e.g., from another compromised qube via Lead `Q43-D-0063-03`) or a startup race before `refresh_mem_actual` populates `dom.mem_actual`.
  - Primarily a dom0 reliability / preloaded-DispVM DoS bug rather than a standalone isolation break.
- **Decisive observation for verification:**
  - Add a `DomainState` with `mem_used` set and `mem_actual = None` (without running `refresh_mem_actual()` first) and invoke `SystemState.do_balloon_dom({domid: 0})`; observe `TypeError: unsupported operand type(s) for /: 'NoneType' and 'int'` at `systemstate.py:312`. Invoke `do_balloon_dom({"999": 0})` for an unregistered domid and observe `KeyError` at `systemstate.py:298`.
- **Duplicate check:** **New** — `ref/tracker/proofs/QubesOS__qubes-core-admin__qmemman-balance-guards` (`EXP-U17/finding-06`) added `dom.mem_actual is None` guards to `algo.py`, `clear_outdated_error_markers`, and `print_stats`, but missed `do_balloon_dom:298,312,324`.
- **Present in `r44`?** Yes — identical vulnerable code at `trees/r44/qubes-core-admin/qubes/qmemman/systemstate.py:359,375,388`.
- **Cross-repo variant check:**
  - `qubesidx.py similar r43:qubes-core-admin/qubes/qmemman/systemstate.py:SystemState.do_balloon_dom` (hits: `systemstate.py:do_balloon`, `inhibit_balloon_up`, `debug_stuck_balance`, `do_balance`, `algo.py:balloon` — `do_balloon` calls `refresh_mem_actual()` at loop start before reading `dom.mem_actual`, so only `do_balloon_dom` divides `mem_actual` before `refresh_mem_actual`).
  - `qubesidx.py query --tree all "mem_actual None refresh_mem_actual domain_getinfo getattr division"` (hits: `r43`/`r44` `systemstate.py:refresh_mem_actual`, `algo.py:refresh_meminfo_for_domain`, `qmemmand.py:meminfo_changed`).
- **Confidence:** `medium` — the `TypeError` and `KeyError` code defects are certain, while cross-qube triggerability relies on either a secondary `do_balance` failure (Lead `Q43-D-0063-03`) or a startup race and impact is limited to preloaded DispVM pause/shrink failure.
