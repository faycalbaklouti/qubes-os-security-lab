# Findings: Q44-G-0115 (`qubes-core-admin/qubes/qmemman/systemstate.py:1-633`, tree `r44`)

## LEAD Q44-G-0115-01 | qubes-core-admin/qubes/qmemman/systemstate.py:459 | Unbounded guest `memory/meminfo` integer persistently breaks dom0 `qmemman` with `OverflowError`

- **Trust boundary & call chain:** `guest -> dom0` (any untrusted AppVM, DispVM, TemplateVM, NetVM, or USBVM with default memory balancing -> dom0 `qmemmand`).
  - `qubes-core-admin/qubes/vm/qubesvm.py:3266-3270` (`QubesVM.create_xs_entries`) creates `/local/domain/<domid>/memory/meminfo` writable by the guest (`{"dom": xid}`) whenever `vm.maxmem > 0`.
  - Guest writes a >=306-digit ASCII decimal string (within XenStore's 2048-byte entry limit) to `memory/meminfo`.
  - `qubes-core-admin/qubes/tools/qmemmand.py:146-168` (`XSWatcher.meminfo_changed`) reads the value under `GLOBAL_LOCK` and calls `system_state.refresh_meminfo(domid, untrusted_meminfo_key)`.
  - `qubes-core-admin/qubes/qmemman/systemstate.py:459-462` (`SystemState.refresh_meminfo`) calls `qubes.qmemman.algo.refresh_meminfo_for_domain(self.dom_dict[domid], untrusted_meminfo_key)` (`algo.py:47-51` -> `sanitize_and_parse_meminfo`, `algo.py:37-44`), then `self.do_balance()` (`systemstate.py:563`).
  - `do_balance()` calls `clear_outdated_error_markers()` (`systemstate.py:232`) and `algo.balance()` (`algo.py:281` -> `algo.mem_info()` -> `needed_mem()` -> `pref_mem()`, `algo.py:56`). Subsequent `do_balloon()` calls for any new VM start also hit `algo.balloon()` (`algo.py:82` -> `needed_mem()` -> `pref_mem()`).
- **Attacker control & vulnerable code:** The guest fully controls the byte string stored in `/local/domain/<domid>/memory/meminfo`. Neither `refresh_meminfo` nor `algo.sanitize_and_parse_meminfo` bounds its digit length or clamps it to `dom.mem_max`:
  ```python
  # qubes-core-admin/qubes/qmemman/systemstate.py:452-462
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
  ```python
  # qubes-core-admin/qubes/qmemman/algo.py:37-60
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
  For any input with >=306 digits (e.g., `"9" * 306`, so `dom.mem_used > sys.float_info.max` ~ `1.797e308`), `dom.mem_used * CACHE_FACTOR` raises `OverflowError: int too large to convert to float`. `qmemmand.py:167` catches and logs the exception without clearing `dom.mem_used` or excluding the domain, so the poisoned integer remains in `self.dom_dict[domid].mem_used`. Every subsequent `do_balance()` (from any qube's `meminfo` update or `@introduceDomain`/`@releaseDomain`) and every `do_balloon()` / `claim_mem()` (from `qubesd` starting any new VM) raises `OverflowError` and fails (returning `FAIL` over `qmemman.sock`, which raises `QubesMemoryError` in `qubesd`) until the offending qube is shut down or killed.
- **Preconditions under Qubes OS defaults:** Any single running qube with default `maxmem > 0` (4000 MiB by default for AppVMs/DispVMs/Templates). No user interaction or non-default configuration required.
- **Decisive verification observation:** Write `"9" * 306` to `memory/meminfo` from an unprivileged/root process in a default AppVM; observe `OverflowError: int too large to convert to float` logged by `qmemmand` on that update and on subsequent `meminfo` updates from other qubes, and observe starting a new qube that requires ballooning fail with `QubesMemoryError` (`qmemmand` returning `FAIL`) until the offending qube is shut down.
- **Duplicate check:** **Already reported in tracker (unfixed upstream).** Documented in `/srv/lanes/qubeswave/history.tsv` and `/srv/lanes/qubeswave/ref/tracker/advisories/02-outside-threat-model-worth-fixing/06-LOW-DOS-qmemman-freeze-and-qubesdb-dom0-memory-exhaustion.md` (Part 1; fix commit exists only in tracker `patches/qubes-core-admin.patch`, not merged upstream in `r44` or `r43`).
- **`r43` comparison:** Identical vulnerable code exists in `r43` (`qubes-core-admin/qubes/qmemman/systemstate.py:386-396` and `algo.py:37-60`).
- **Cross-repo variant check:**
  - `qubesidx.py similar r44:qubes-core-admin/qubes/qmemman/systemstate.py:SystemState.refresh_meminfo` top hits: `qmemmand.py:XSWatcher.meminfo_changed` (caller), `algo.py:refresh_meminfo_for_domain` (callee, shares defect), `qubes/app.py:QubesHost.get_vm_stats` (reads `memory/meminfo` and `memory/swapinfo` via `query_xs_memory` at `app.py:564-583`).
  - `qubesidx.py query 'parse untrusted xenstore memory integer without upper bound float overflow'` checked hits:
    - `qubes-core-admin/qubes/app.py:564-583` (`query_xs_memory`): also parses guest-writable `memory/meminfo` and `memory/swapinfo` with `isascii()` + `isdigit()` and no digit-length cap, but stores integer directly without float multiplication (no `OverflowError`, though can send arbitrary 2000-digit ints in `admin.vm.Stats`).
    - `qubes-core-admin/qubes/api/__init__.py:357-379` (`AbstractQubesAPI.validate_number`): safe, explicitly enforces `len(untrusted_number) >= 20`.
    - `qubes-app-linux-split-gpg2/splitgpg2/__init__.py:184-199` (`sanitize_int`): safe, checks `1 <= length <= len(str(max_value))` and `min_value <= res <= max_value`.
    - `qubes-core-admin/qubes/vm/adminvm.py:41-64` (`_default_maxmem`): reads dom0-only `/local/domain/0/memory/static-max` and uses integer floor division `// 1024`; safe.
- **Confidence:** `high` — directly confirmed by reading `systemstate.py:452-462`, `algo.py:37-60`, `qmemmand.py:146-168`, and executing the exact `algo.py` math on `b"9" * 306`; already confirmed on live dom0 code in tracker advisory `06-LOW-DOS`.

---

## LEAD Q44-G-0115-02 | qubes-core-admin/qubes/qmemman/systemstate.py:612 | Unclamped timeout fallback in `do_balance()` can exceed configured `dom.mem_max` (raising Xen `maxmem` past policy) or shrink waiting acceptors below `mem_actual`

- **Trust boundary & call chain:** `guest -> dom0` (one or two untrusted qubes triggering memory balancing -> dom0 `qmemmand` -> Xen `xc.domain_setmaxmem` / `xc.domain_set_target_mem` and XenStore `memory/target` / `memory/static-max`).
  - Guest writes `/local/domain/<domid>/memory/meminfo` -> `qubes/tools/qmemmand.py:146-166` (`XSWatcher.meminfo_changed`) -> `systemstate.py:452-462` (`SystemState.refresh_meminfo`) -> `systemstate.py:563-622` (`SystemState.do_balance`).
  - On timeout (`ntries <= 0`), `do_balance()` calls `self.mem_set(domid, self.get_free_xen_mem() + dom.mem_actual - XEN_FREE_MEM_LEFT)` (`systemstate.py:612-617`) -> `systemstate.py:247-266` (`SystemState.mem_set`), which calls `self.xc.domain_setmaxmem(int(domid), int(val / 1024) + 1024)`, `self.xc.domain_set_target_mem(int(domid), int(val / 1024))`, and (if `dom.use_hotplug`) writes `memory/static-max`.
- **Attacker control & vulnerable code:** A guest controls its own `memory/meminfo` (choosing whether it is a donor or acceptor), observes the exact timestamp when dom0 writes `/local/domain/<domid>/memory/target` (guest-readable XenStore watch), and controls when it executes `XENMEM_decrease_reservation` to return pages to Xen:
  ```python
  # qubes-core-admin/qubes/qmemman/systemstate.py:590-619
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
  Two distinct security/isolation defects arise from lines 604-618:
  1. **Upper-bound `maxmem` bypass (`new_val > dom.mem_max`):** Because `if ntries <= 0:` executes immediately after sleep #5 without re-checking the `while` condition and without clamping the argument to `min(mem, dom.mem_max)`, any memory freed during the 0.1s window of sleep #5 (`t = 0.4s..0.5s`) is handed in full to `domid` even above its configured `dom.mem_max`. With two colluding guests `A` (acceptor, e.g. `maxmem = 1000 MiB`, `mem_actual = 500 MiB`) and `B` (donor holding `4000 MiB`, `last_target` lowered to `500 MiB` at `t = 0.0s`), `B` watches its own `memory/target`, holds its pages through sleeps #1-#4 (`0.0s..0.4s`), and frees `3500 MiB` via `XENMEM_decrease_reservation` during sleep #5 (`t ~ 0.42s`). When sleep #5 ends, `get_free_xen_mem()` jumps to `~3500 MiB`, so `do_balance()` calls `mem_set(A, ~3950 MiB)` -> `xc.domain_setmaxmem(A, ~3951 MiB)` (and raises `memory/static-max` if `use_hotplug=True`), bypassing `A`'s configured `1000 MiB` `maxmem` ceiling in Xen. Even a single untrusted acceptor can hit this whenever an honest donor or exiting domain frees memory during sleep #5.
  2. **Lower-bound acceptor shrinking (`new_val < dom.mem_actual`):** Whenever `get_free_xen_mem() < XEN_FREE_MEM_LEFT` (50 MiB) at timeout — which occurs routinely after VM boot (`XEN_FREE_MEM_MIN = 25 MiB`) or when a guest voluntarily lowers `mem_current` (causing `MEM_OVERHEAD_FACTOR` to shave ~0.775% of freed RAM off `get_free_xen_mem()`) — the fallback computes `new_val < dom.mem_actual` and actively shrinks the first waiting acceptor (typically `dom0`, domid `"0"`, or another honest qube needing RAM) instead of growing it. Furthermore, when `mem < dom.mem_actual` (a donor entry in `memset_reqs`), the `while` loop lacks a `mem > dom.mem_actual` guard and can mistakenly wait on a donor itself if `get_free_xen_mem() < 45 MiB`.
- **Preconditions under Qubes OS defaults:** Default Qubes OS memory balancing (`maxmem > 0`). Upper-bound bypass deterministically requires two colluding guests (or one guest racing an honest donor/exiting VM) where the acceptor has `mem_actual < mem_max` and `mem_used` high enough to be an acceptor. For HVM/non-hotplug PVH domains, Xen's `xc.domain_setmaxmem` raises `d->max_pages` immediately, allowing the guest to allocate host RAM above its `maxmem` limit via `XENMEM_populate_physmap` (subject to physical memory available and P2M/E820 layout; unverified whether `dom.use_hotplug=True` PVH guests can also hotplug above `hotplug-max` once `static-max` and `d->max_pages` are raised). Lower-bound shrinking requires only one untrusted donor guest refusing to balloon while `get_free_xen_mem() < 50 MiB`.
- **Decisive verification observation:** With guest `A` (`maxmem=1000 MiB`, `mem_actual=500 MiB`) requesting `meminfo=1000 MiB` and donor `B` (`mem_actual=4000 MiB`, `meminfo=100 MiB`) freeing `3000 MiB` ~450 ms after seeing its `memory/target` update, observe `qmemmand` calling `mem_set(A, > 1000 MiB)` and Xen's `xl list` / `xc.domain_getinfo(A)["maxmem_kb"]` exceeding `A`'s configured `1000 MiB` `maxmem`. For the lower-bound defect, observe an acceptor `dom0` with `xenfree = 25 MiB` receiving a `mem_set` target `< dom0.mem_actual` when a donor refuses to balloon.
- **Duplicate check:** **Partially reported in tracker (reliability framing only; unfixed upstream).** The lower-bound shrinking bug and the `mem > dom.mem_actual` guard are tracked in `/srv/lanes/qubeswave/ref/tracker/proofs/QubesOS__qubes-core-admin__qmemman-balance-guards/` (unsubmitted tracker-only `[bug:low]`), and the upper-bound `target > mem_max` timeout case was noted as an open reliability edge case in `proofs/QubesOS__qubes-core-admin__1006-withdraw/README.md` (`repro-round3.py`). Neither has been submitted or fixed upstream in `r44` or `r43`, and the adversarial guest-timed `xc.domain_setmaxmem` `maxmem`-policy bypass was not previously analyzed.
- **`r43` comparison:** Identical vulnerable code exists in `r43` (`qubes-core-admin/qubes/qmemman/systemstate.py:517-545`).
- **Cross-repo variant check:**
  - `qubesidx.py similar r44:qubes-core-admin/qubes/qmemman/systemstate.py:SystemState.do_balance` and `qubesidx.py query 'set domain maxmem target memory xenstore without clamping upper lower bound'` checked:
    - `qubes-core-admin/qubes/qmemman/algo.py:111-176` (`balance_when_enough_mem`) and `181-216` (`balance_when_low_on_mem`): both clamp normal computed targets against `dom.mem_max`, so only `do_balance`'s timeout fallback and `algo.balloon()`'s `REQ_SAFETY_NET_FACTOR` path (see `Q44-G-0115-03`) bypass bounds.
    - `qubes-core-admin/qubes/qmemman/systemstate.py:339-450` (`do_balloon_dom`): only sets `pref_mem(dom)` (bounded by `[MIN_PREFMEM, dom.mem_max]`) or dom0-supplied `memset`, and has no timeout fallback `mem_set`.
    - `qubes-core-admin/qubes/vm/qubesvm.py:3342-3355` (`on_property_set_maxmem`): only writes `hotplug-max` on admin property change; clean.
- **Confidence:** `high` — exact control flow confirmed in `systemstate.py:591-618` and `mem_set:247-266`; both the upper-bound `target > maxmem` behavior (`repro-round3.py`) and lower-bound acceptor shrink (`test_finding_06.py` and our simulation) reproduce deterministically against `r44` `systemstate.py`.

---

## LEAD Q44-G-0115-03 | qubes-core-admin/qubes/qmemman/systemstate.py:247 | `mem_set()` lacks lower-bound clamping, allowing `algo.balloon()` safety factor to write negative `memory/target` and near-zero/negative `maxmem` to honest donors

- **Trust boundary & call chain:** `guest -> dom0 -> peer qube` (untrusted guest manipulating its own `memory/meminfo` and/or ballooning to shape donor scaling during any VM start -> dom0 `qmemmand` -> honest donor qube's Xen `maxmem` and XenStore `memory/target`).
  - `qubes/vm/qubesvm.py:2537-2550` (`QubesVM.request_mem`) -> `qmemman.sock` -> `qubes/tools/qmemmand.py:221,239` (`QMemmanReqHandler.handle`) -> `systemstate.py:115-129` (`claim_mem`) / `systemstate.py:285-337` (`do_balloon`).
  - `do_balloon()` calls `qubes.qmemman.algo.balloon(mem_size + XEN_FREE_MEM_LEFT - xenfree, self.dom_dict)` (`systemstate.py:325-327` -> `algo.py:73-106`), then passes each `(domid, memset)` directly to `self.mem_set(domid, memset)` (`systemstate.py:333` -> `systemstate.py:239-266`).
- **Attacker control & vulnerable code:** An untrusted qube controls its `memory/meminfo` (allowing it to opt out of being a donor by reporting `mem_used >= mem_max`, forcing `scale = mem_size / available` close to `1.0` across remaining honest donors) and can hold `mem_max` RAM. Neither `algo.balloon()` nor `SystemState.mem_set()` enforces a lower bound (`>= MIN_PREFMEM` or even `>= 16 MiB` / `>= 0`):
  ```python
  # qubes-core-admin/qubes/qmemman/algo.py:99-106
      scale = 1.0 * mem_size / available
      for donors_iter in donors:
          domid, mem = donors_iter
          mem_borrowed = mem * scale * REQ_SAFETY_NET_FACTOR
          log.info("borrow {:,.0f} from {}".format(mem_borrowed, domid))
          mem_target = int(dom_dict[domid].mem_actual - mem_borrowed)
          request.append((domid, mem_target))
      return request
  ```
  ```python
  # qubes-core-admin/qubes/qmemman/systemstate.py:239-266
      def mem_set(self, domid, val) -> None:
          self.log.info("mem-set domain {} to {:,}".format(domid, val))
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
          if dom.use_hotplug:
              self.xs.write(
                  "",
                  self.get_xs_path(domid, "static-max"),
                  str(int(val / 1024)),
              )
  ```
  In `algo.balloon()`, `mem = dom.mem_actual - pref_mem(dom)`. When `scale` approaches `1.0` (`mem_size ~ available`), `mem_target = dom.mem_actual - 1.05 * (dom.mem_actual - pref_mem) = 1.05 * pref_mem - 0.05 * dom.mem_actual`.
  - For a default AppVM donor with `dom.mem_actual = 4000 MiB` (default `maxmem`) and `pref_mem = 200 MiB` (`MIN_PREFMEM`), `mem_target = 210 - 200 = 10 MiB`, so `mem_set` sets `xc.domain_setmaxmem` to `11 MiB` (far below the `200 MiB` `MIN_PREFMEM` floor, triggering guest OOM kills) and writes `"-6144"` (`-6 MiB`) to `/local/domain/<domid>/memory/target`!
  - For any donor with `dom.mem_actual > 4200 MiB` (e.g., a high-RAM VM or dom0 with `mem_actual > 4200 MiB`, or any VM with `maxmem > 4200 MiB`), `mem_target` itself becomes **negative** (e.g., `-190 MiB` at `8000 MiB`), passing negative integers to `xc.domain_setmaxmem()` / `xc.domain_set_target_mem()` (which wrap to huge unsigned `uint64_t` values if `xc.c` parses unsigned, or throw an exception caught and silently swallowed at line 251) while still setting `dom.last_target < 0` and writing a negative string to `memory/target` (and `memory/static-max` when `use_hotplug=True`).
  - Linux `drivers/xen/balloon.c` parses `memory/target` via `xenbus_scanf(..., "%llu", &new_target)`: a negative string either fails to parse (causing the donor to stop ballooning and fail VM start) or, if `val` is positive `< 200 MiB` (e.g. `20..100 MiB`), drives the honest victim qube well below `MIN_PREFMEM`, triggering OOM kills of victim processes.
- **Preconditions under Qubes OS defaults:** Host under moderate memory pressure where a VM start requests memory close to `available` (`scale ~ 1.0`) and an idle honest donor holds `>= 3880 MiB` (within default `maxmem = 4000 MiB`) with `pref_mem = 200 MiB`. An untrusted qube can increase the likelihood of `scale ~ 1.0` by reporting inflated `memory/meminfo` (holding its own `4000 MiB` out of the donor pool) when another qube starts. Unverified assumption: exact C argument parsing in Xen's `pyxc_domain_setmaxmem` (`"iK"` vs `"iL"`) for negative Python ints was not inspected because Xen source is outside this wave's `r44` tree.
- **Decisive verification observation:** Call `algo.balloon(3800 * MiB, {"1": dom(actual=4000 MiB, used=100 MiB, max=4000 MiB)})` followed by `mem_set("1", target)` and observe `target = 10 MiB` (`< MIN_PREFMEM = 200 MiB`) and `/local/domain/1/memory/target` written as `"-6144"`; with `actual = 4500 MiB, req = 4300 MiB`, observe `target = -15 MiB`, negative KiB passed to `xc.domain_setmaxmem`/`xc.domain_set_target_mem`, and `"-31744"` written to `memory/target`.
- **Duplicate check:** **New.** No matching entry in `/srv/lanes/qubeswave/history.tsv` or `/srv/lanes/qubeswave/ref/tracker/`.
- **`r43` comparison:** Identical vulnerable code exists in `r43` (`qubes-core-admin/qubes/qmemman/systemstate.py:178-205` and `algo.py:97-104`).
- **Cross-repo variant check:**
  - `qubesidx.py similar r44:qubes-core-admin/qubes/qmemman/systemstate.py:SystemState.mem_set` and `qubesidx.py query 'set domain maxmem target memory xenstore without clamping upper lower bound'` checked:
    - `qubes-core-admin/qubes/qmemman/algo.py:73-106` (`balloon`): shares root cause (`REQ_SAFETY_NET_FACTOR = 1.05` not clamped to `>= pref_mem(dom)` or `>= MIN_PREFMEM`).
    - `qubes-core-admin/qubes/qmemman/algo.py:111-216` (`balance_when_enough_mem`, `balance_when_low_on_mem`): targets stay `>= 0.999 * pref_mem(dom) >= 199.8 MiB`, so they do not underflow below `16 MiB`.
    - `qubes-core-admin/qubes/qmemman/systemstate.py:612-617` (`do_balance` fallback): can also pass a low/negative `val` into `mem_set` if `get_free_xen_mem() + dom.mem_actual < XEN_FREE_MEM_LEFT` (covered in `Q44-G-0115-02`).
- **Confidence:** `medium` — the arithmetic underflow below `MIN_PREFMEM` and negative `memory/target` write is 100% deterministic and verified against `r44` code, but triggering it on an honest peer qube requires tight memory pressure (`scale` near `1.0`) combined with a large idle donor (`>= 3880 MiB`) and a concurrent VM start; impact is victim OOM/DoS rather than confidentiality or code execution.

---

## LEAD Q44-G-0115-04 | qubes-core-admin/qubes/qmemman/systemstate.py:232 | Guest can bypass `no_progress` exclusion via `clear_outdated_error_markers()` or 4 KiB trickle in `debug_stuck_balance()`, repeatedly holding `GLOBAL_LOCK` for 0.5 s per `meminfo` write

- **Trust boundary & call chain:** `guest -> dom0` (any single untrusted qube -> dom0 `qmemmand` `XSWatcher` thread holding `GLOBAL_LOCK`, starving all other qubes' memory balancing and `qmemman.sock` requests from `qubesd`).
  - Guest writes `/local/domain/<domid>/memory/meminfo` -> `qubes/tools/qmemmand.py:146-168` (`XSWatcher.meminfo_changed`) acquires `GLOBAL_LOCK` -> `systemstate.py:452-462` (`refresh_meminfo`) -> `systemstate.py:563-623` (`do_balance`).
  - `do_balance()` runs `clear_outdated_error_markers()` (`systemstate.py:219-235`), enters the `ntries = 5` blocking `time.sleep(0.1)` loop (`systemstate.py:590-605`), and on timeout calls `debug_stuck_balance()` (`systemstate.py:529-561`).
- **Attacker control & vulnerable code:** A compromised guest controls its own `memory/meminfo` (and thus `algo.pref_mem(dom)`) and controls whether it returns 0 pages vs 1 page (4 KiB) to Xen when dom0 requests balloon-down:
  ```python
  # qubes-core-admin/qubes/qmemman/systemstate.py:219-235
      def clear_outdated_error_markers(self) -> None:
          # Clear outdated errors.
          for dom in self.dom_dict.values():
              if dom.mem_used is None or dom.paused:
                  continue
              assert isinstance(dom.mem_actual, int)
              if (
                  dom.mem_actual <= dom.last_target + XEN_FREE_MEM_LEFT / 2
                  or dom.mem_actual < qubes.qmemman.algo.pref_mem(dom)
              ):
                  dom.slow_memset_react = False
                  dom.no_progress = False
  ```
  ```python
  # qubes-core-admin/qubes/qmemman/systemstate.py:540-561
              if dom.mem_actual > dom.last_target + XEN_FREE_MEM_LEFT / 4:
                  # VM didn't react to memory request at all, remove from donors.
                  if prev_mem_actual[domid] == dom.mem_actual:
                      ...
                      dom.no_progress = True
                  else:
                      ...
                      dom.slow_memset_react = True
  ```
  `no_progress` is the sole mechanism `qmemman` uses to exclude a non-cooperative guest from future donor plans so it cannot keep stalling `do_balance()`. Two independent flaws defeat it completely:
  1. **Self-clearing `no_progress` via `meminfo` (`systemstate.py:232`):** If `dom.mem_actual < dom.mem_max`, whenever `debug_stuck_balance()` marks the malicious donor `dom.no_progress = True`, the guest simply writes a high `memory/meminfo` value (`>= dom.mem_max / 1.3`, so `pref_mem(dom) == dom.mem_max > dom.mem_actual`). On the very next `do_balance()`, line 232 evaluates `dom.mem_actual < pref_mem(dom)` as `True` and immediately clears `dom.no_progress = False`. The guest then writes a low `memory/meminfo` value (`"1"`) to become a donor again, refuses to balloon down, and forces another 0.5 s `GLOBAL_LOCK` sleep and early abort.
  2. **Evading `no_progress` permanently via 4 KiB trickle (`systemstate.py:542,561`):** Even if `dom.mem_actual == dom.mem_max` (so `pref_mem` cannot exceed `mem_actual`), releasing just 1 page (`4 KiB`) during the 0.5 s wait makes `prev_mem_actual[domid] != dom.mem_actual` (line 542). `debug_stuck_balance()` takes the `else` branch and sets `dom.slow_memset_react = True` instead of `dom.no_progress = True`. However, `dom.slow_memset_react` is **never checked** in `algo.py` or `systemstate.py` (it is only printed in `print_stats()` at line 520). Thus the guest stays in the donor pool and can trigger a 0.5 s `GLOBAL_LOCK` stall on every XenStore `meminfo` write (~1,000,000 stalls from a 4 GiB guest at 4 KiB/stall, or indefinitely by alternating with `mem_actual < mem_max`).
  Because `XSWatcher` holds `GLOBAL_LOCK` across the entire `0.5 s` sleep and queues XenStore watch events in XenStore's ring, continuous writes from one compromised qube monopolize `GLOBAL_LOCK`, prevent honest acceptors from receiving freed memory (every balance aborts on the first waiting acceptor and returns before updating `/var/run/qubes/qmemman-avail-mem`), and delay/starve `qmemman.sock` requests (`QMemmanReqHandler.handle`, `qmemmand.py:211`).
- **Preconditions under Qubes OS defaults:** Any single compromised qube with default `maxmem > 0` holding more memory than `MIN_PREFMEM` (200 MiB) while at least one other domain (e.g., `dom0` or another running qube) can accept >150 MiB (or is under `pref_mem` by >15 MiB) and Xen free memory is below the acceptor's requested increase + 45 MiB (standard state on a balanced Qubes OS system where `qmemman` leaves ~50 MiB free in Xen).
- **Decisive verification observation:** From one guest holding >500 MiB (with `dom0` or another qube below `mem_max` and Xen free memory near 50 MiB), alternate `memory/meminfo` between low (`"100000"`) and high (`"4096000"`) while ignoring `memory/target` (or write low `"100000"` repeatedly while releasing 4 KiB per `memory/target` write). Observe `qmemmand` logs showing `dom '<id>' did not react` / `still holds more memory` followed immediately by renewed 5x `0.1s` sleeps under `GLOBAL_LOCK` on every cycle without persistent exclusion, while other qubes' balancing stalls and `qmemman-avail-mem` stops updating.
- **Duplicate check:** **New.** Not listed in `/srv/lanes/qubeswave/history.tsv` or `/srv/lanes/qubeswave/ref/tracker/`. (Distinct from `ADV:06-LOW-DOS`, which is the 306-digit `OverflowError`, and distinct from `qmemman-balance-guards`, which only fixed the fallback target math on timeout.)
- **`r43` comparison:** Identical vulnerable code exists in `r43` (`qubes-core-admin/qubes/qmemman/systemstate.py:158-174`, `456-487`, `490-548`).
- **Cross-repo variant check:**
  - `qubesidx.py similar r44:qubes-core-admin/qubes/qmemman/systemstate.py:SystemState.clear_outdated_error_markers` and `SystemState.debug_stuck_balance`, plus `qubesidx.py query 'qmemman balance balloon loop sleep lock stuck domain progress marker'` checked:
    - `systemstate.py:285-337` (`do_balloon`): has the exact sibling 4 KiB trickle defect at line 318 (reported separately as `Q44-G-0115-05` due to distinct trigger path and VM-start failure impact).
    - `systemstate.py:339-450` (`do_balloon_dom`): properly uses a rate threshold (`transfer_speed_mib < CHECK_MB_S` = 100 MiB/s over `LAST_SECOND` after `CHECK_PERIOD = 3s`, lines 430-441) instead of exact equality, so it is immune to 4 KiB trickle evasion.
    - No other module in `r44` uses `no_progress` or `slow_memset_react`.
- **Confidence:** `high` — both the self-clearing condition (`dom.mem_actual < pref_mem(dom)` at line 232) and the dead `slow_memset_react` marker (set at line 561, never read except logging at line 520) are directly verified in `r44` source and confirmed via simulation.

---

## LEAD Q44-G-0115-05 | qubes-core-admin/qubes/qmemman/systemstate.py:318 | Exact-equality stuck check in `do_balloon()` lets a guest trickling 4 KiB/0.1 s abort new VM starts via `CHECK_DELTA`

- **Trust boundary & call chain:** `guest -> dom0` (any single untrusted qube -> dom0 `qmemmand` `do_balloon()` / `claim_mem()` called when `qubesd` starts or reboots any other qube).
  - User or `qubesd` starts any qube -> `qubes/vm/qubesvm.py:2537-2550` (`QubesVM.request_mem`) -> `qmemman.sock` -> `qubes/tools/qmemmand.py:221,239` (`QMemmanReqHandler.handle`) acquires `GLOBAL_LOCK` -> `systemstate.py:285-337` (`SystemState.do_balloon`).
  - `do_balloon()` resets `dom.no_progress = False` for all unpaused domains (lines 291-293) and loops every `BALLOON_DELAY = 0.1 s` calling `algo.balloon()` and `mem_set()`.
- **Attacker control & vulnerable code:** A compromised guest controls its own `memory/meminfo` (advertising `mem_used = 0` or `1 KiB` so `algo.balloon()` counts up to `dom.mem_actual - 200 MiB` as available donor capacity) and controls how many pages it frees in response to `/local/domain/<domid>/memory/target`:
  ```python
  # qubes-core-admin/qubes/qmemman/systemstate.py:309-337
              ring_slot = niter % CHECK_PERIOD
              if (
                  niter >= CHECK_PERIOD
                  and xenfree < xenfree_ring[ring_slot] + CHECK_DELTA
              ):
                  return False
              xenfree_ring[ring_slot] = xenfree
              for domid, prev_mem in prev_mem_actual.items():
                  dom = self.dom_dict[domid]
                  if prev_mem == dom.mem_actual:
                      # domain not responding to memset requests, remove it
                      #  from donors
                      dom.no_progress = True
                      self.log.info(
                          "domain {} stuck at {:,}".format(domid, dom.mem_actual)
                      )
              memset_reqs = qubes.qmemman.algo.balloon(
                  mem_size + XEN_FREE_MEM_LEFT - xenfree, self.dom_dict
              )
              self.log.info("memset_reqs={!r}".format(memset_reqs))
              if len(memset_reqs) == 0:
                  return False
              prev_mem_actual = {}
              for domid, memset in memset_reqs:
                  self.mem_set(domid, memset)
                  prev_mem_actual[domid] = self.dom_dict[domid].mem_actual
              self.log.debug("sleeping for {} s".format(BALLOON_DELAY))
              time.sleep(BALLOON_DELAY)
              niter = niter + 1
  ```
  Unlike `do_balloon_dom()` (lines 430-441), which enforces a minimum per-domain ballooning speed (`CHECK_MB_S = 100 MiB/s`), `do_balloon()` checks only **exact equality** `if prev_mem == dom.mem_actual:` (line 318). If a malicious guest holding e.g. `4000 MiB` (default `maxmem`) advertises `mem_used = 1 KiB` (claiming `3800 MiB` freeable) and frees just 1 page (`4 KiB`) whenever `memory/target` is written, `prev_mem != dom.mem_actual` holds on every iteration so `dom.no_progress` stays `False`. On every iteration, `algo.balloon()` assigns the attacker the lion's share (`3800 / (3800 + honest_avail)`) of the remaining deficit, diluting requests to honest donors. Even when honest donors have enough freeable memory to satisfy the new VM's `mem_size` (for example, `honest_avail = 600 MiB`, `attacker_actual = 4000 MiB`, `mem_size = 500 MiB`), the diluted exponential convergence slows total freed RAM below `CHECK_DELTA = 300 MiB / 3 s`, tripping lines 310-314 at `~3.0-3.5 s` and returning `False` (causing `qubesd` to fail the new VM start with `QubesMemoryError`), while holding `GLOBAL_LOCK` for >3 seconds per start attempt.
- **Preconditions under Qubes OS defaults:** Any single compromised qube with default `maxmem = 4000 MiB` that has grown to hold a large share of host RAM (normal on an idle/lightly loaded host where `do_balance` distributes surplus RAM proportionally) when another qube starts and honest donors' remaining freeable surplus is near the new qube's boot memory (`honest_avail` comparable to `mem_size`, e.g., `600 MiB` honest surplus vs `500 MiB` boot request, or `800 MiB` vs `750 MiB`). When honest surplus is much larger than `mem_size` (e.g., `1500 MiB` vs `500 MiB`), honest donors still satisfy the request within ~2 seconds (delayed, not failed).
- **Decisive verification observation:** On a host with honest donors having `600 MiB` above `pref_mem`, Xen free memory `50 MiB`, and an attacker qube holding `4000 MiB` advertising `memory/meminfo = "1"`, start a new qube requesting `500 MiB` while the attacker frees `4 KiB` per `memory/target` update. Observe `do_balloon()` never setting `no_progress = True` on the attacker and returning `False` after `niter >= 30` (~3.3 s) due to `CHECK_DELTA`, failing VM startup even though honest domains alone could have supplied `600 MiB`.
- **Duplicate check:** **New.** Not listed in `/srv/lanes/qubeswave/history.tsv` or `/srv/lanes/qubeswave/ref/tracker/`.
- **`r43` comparison:** Identical vulnerable code exists in `r43` (`qubes-core-admin/qubes/qmemman/systemstate.py:224-275`, exact equality at line 256).
- **Cross-repo variant check:**
  - `qubesidx.py similar r44:qubes-core-admin/qubes/qmemman/systemstate.py:SystemState.do_balloon` and `qubesidx.py query 'qmemman balance balloon loop sleep lock stuck domain progress marker'` checked:
    - `systemstate.py:529-561` (`debug_stuck_balance`): has the exact same equality check (`prev_mem_actual[domid] == dom.mem_actual` at line 542), reported in `Q44-G-0115-04`.
    - `systemstate.py:339-450` (`do_balloon_dom`): checks `transfer_speed_mib < CHECK_MB_S` (lines 433-436), so it does not share this defect.
- **Confidence:** `high` — directly verified in `systemstate.py:309-337` and `algo.py:73-106`, and confirmed via deterministic simulation across multiple Qubes memory configurations.
