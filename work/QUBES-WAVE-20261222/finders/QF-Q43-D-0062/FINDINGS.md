# Findings: Q43-D-0062

Chunk: `Q43-D-0062` | tree `r43` | class `R43D` | `qubes-core-admin/qubes/qmemman/{algo.py,client.py,domainstate.py}`

## LEAD Q43-D-0062-01 | qubes-core-admin/qubes/qmemman/algo.py:42 | Unbounded guest XenStore memory/meminfo triggers persistent OverflowError DoS in qmemmand

- **Trust boundary & call chain:** `guest -> dom0` (`qmemmand`, and `qubesd` if `get_pref_mem` is called).
  1. Any running qube with `maxmem > 0` owns its XenStore key `/local/domain/<domid>/memory/meminfo` (`qubes-core-admin/qubes/vm/qubesvm.py:2833-2838` sets permissions `[{"dom": self.xid}]`).
  2. Writing to `memory/meminfo` triggers the watch in `XSWatcher.meminfo_changed()` (`qubes-core-admin/qubes/tools/qmemmand.py:144-164`) -> `SystemState.refresh_meminfo()` (`qubes-core-admin/qubes/qmemman/systemstate.py:386-395`) -> `algo.refresh_meminfo_for_domain()` (`algo.py:47-51`) -> `algo.sanitize_and_parse_meminfo()` (`algo.py:37-44`).
  3. Immediately afterward, `SystemState.refresh_meminfo()` calls `self.do_balance()` (`systemstate.py:395`) -> `clear_outdated_error_markers()` (`systemstate.py:171`) and `algo.balance()` (`algo.py:272-293`) -> `algo.mem_info()` (`algo.py:246,251,253`) -> `algo.needed_mem()` (`algo.py:66`) -> `algo.pref_mem()` (`algo.py:54-60`).
  4. Subsequent VM starts call `QMemmanClient.request_mem()` -> `QMemmanReqHandler.handle()` (`qmemmand.py:214-218`) -> `SystemState.do_balloon()` (`systemstate.py:263`) -> `algo.balloon()` (`algo.py:83`) -> `algo.needed_mem()` -> `algo.pref_mem()`.
  5. Preloaded DispVM pauses call `QMemmanClient.set_mem({xid: 0})` -> `SystemState.do_balloon_dom()` (`systemstate.py:310,341`) -> `algo.pref_mem()`.
  6. `QubesVM.get_pref_mem()` (`qubesvm.py:2907-2925`) also reads `/local/domain/<xid>/memory/meminfo` and calls `refresh_meminfo_for_domain()` then `pref_mem()`.

- **Attacker control, vulnerable code, and defect:**
  The guest controls the exact bytes stored in `/local/domain/<domid>/memory/meminfo` up to XenStore's per-entry quota (2,048 bytes in Xen defaults).
  ```python
  # qubes-core-admin/qubes/qmemman/algo.py:37-60
  def sanitize_and_parse_meminfo(untrusted_meminfo) -> Optional[int]:
      # Untrusted meminfo size is read from xenstore, thus its size is limited
      # and splits do not require excessive memory.
      if not untrusted_meminfo:
          return None
      if not untrusted_meminfo.isdigit():
          return None
      return int(untrusted_meminfo) * 1024


  def refresh_meminfo_for_domain(dom, untrusted_xenstore_key) -> None:
      """
      Called when a domain updates its 'meminfo' xenstore key.
      """
      dom.mem_used = sanitize_and_parse_meminfo(untrusted_xenstore_key)


  def pref_mem(dom) -> int:
      # As dom0 must have large cache for vbds, give it a special boost.
      mem_used = dom.mem_used * CACHE_FACTOR
      if dom.domid == "0":
          mem_used += DOM0_MEM_BOOST
          return int(min(mem_used, dom.mem_max))
      return int(max(min(mem_used, dom.mem_max), MIN_PREFMEM))
  ```
  `sanitize_and_parse_meminfo()` checks only truthiness and `isdigit()` with no length or maximum value check, returning `int(untrusted_meminfo) * 1024`. A 306-digit (or longer, e.g. 310-digit) ASCII digit string parses to an integer >= `2**1024` (~`1.797e308`, exceeding IEEE-754 double `sys.float_info.max`), which `refresh_meminfo_for_domain()` stores on `dom.mem_used`. Then `pref_mem()` multiplies `dom.mem_used` by float `CACHE_FACTOR` (`1.3`) *before* clamping against `dom.mem_max`, raising `OverflowError: int too large to convert to float`.
  Because `qmemmand.py:165-166` catches and logs the exception without rolling back `dom.mem_used`, the poisoned `dom.mem_used` persists in `system_state.dom_dict[domid]`. Every later `do_balance()` (from any domain's meminfo change or domain start/stop) and every `do_balloon()` (when starting any new qube that requires reclaiming memory from existing domains) iterates over `dom_dict`, hits `pref_mem(poisoned_dom)`, and aborts with `OverflowError` (`QMemmanReqHandler.handle()` catches it at `qmemmand.py:235` and closes the socket without replying `OK`, causing `QubesVM.request_mem()` to fail with `QubesMemoryError`). The condition persists system-wide until the offending qube is shut down or overwrites `memory/meminfo` with a valid value.

- **Preconditions under Qubes OS defaults & unverified assumptions:**
  - Any running qube with dynamic memory management enabled (`maxmem > 0`, the default for standard AppVMs/DispVMs/TemplateVMs without PCI passthrough) and root/XenStore write access inside the guest.
  - Assumption not live-tested in this source-only lane: exact XenStore `quota-max-entry-size` on the deployed Qubes 4.3.2 dom0 (prior Xen audit cited 2,048 bytes, well above the 306-byte threshold).

- **Decisive verification observation:**
  Have a running non-privileged test qube write 310 ASCII `'9'` bytes to its own `memory/meminfo` XenStore key. Verify that (1) `qmemmand` logs `OverflowError: int too large to convert to float` at `algo.py:56`, (2) subsequent meminfo updates from other qubes also fail in `do_balance()` with the same `OverflowError`, and (3) starting another qube when Xen free memory is below its initial memory fails (`QubesMemoryError`) until the offending qube is shut down.

- **Duplicate check:**
  - **Already reported in tracker (still unfixed upstream):** Matches `ADV:06-LOW-DOS-qmemman-freeze-and-qubesdb-dom0-memory-exhaustion` in `/srv/lanes/qubeswave/history.tsv` and `/srv/lanes/qubeswave/ref/tracker/advisories/02-outside-threat-model-worth-fixing/06-LOW-DOS-qmemman-freeze-and-qubesdb-dom0-memory-exhaustion.md` (which notes a local tracker patch `1dd5be1` capping length to 16 digits, and notes availability-only DoS falls outside Qubes' QSB bar). Not yet fixed in upstream `r43` or `r44`.

- **Other tree (`r44`) check:**
  - **Vulnerable in `r44` too:** `trees/r44/qubes-core-admin/qubes/qmemman/algo.py:37-60` is identical to `r43`.

- **Cross-repo variant check:**
  - `qubesidx.py similar r43:qubes-core-admin/qubes/qmemman/algo.py:sanitize_and_parse_meminfo` and `similar ...:pref_mem` returned `QubesVM.get_pref_mem` (direct caller, hits same bug), `AbstractQubesAPI.validate_size` (`qubes/api/__init__.py:249-263` — properly caps `len(untrusted_size) < 20`), `AdminVM.get_mem` (reads dom0 `/proc/meminfo`, trusted), `qubes/utils.py:parse_size` (dom0 config only), `qubes-linux-utils/qmemman/meminfo-writer.c:parse` (guest-side writer).
  - `qubesidx.py query "unbounded integer parsed from xenstore or qubesdb multiplied by float OverflowError"` additionally surfaced **`r44` `qubes-core-admin/qubes/app.py:564-583` (`QubesHost.get_vm_stats.query_xs_memory`)**: reads guest-writable `/local/domain/<domid>/memory/meminfo` and `memory/swapinfo`, checks `untrusted_value.isascii()` and `isdigit()`, and converts with `int(untrusted_value)` with no upper bound or length cap (note: stored directly as an integer in stats dict without float multiplication in `get_vm_stats`, though downstream consumers or Python's 4300-digit `int`->`str` limit if XenStore quota permits could be affected; `query_xs_memory` does not exist in `r43`).

- **Confidence:** `high` — directly confirmed by reading `algo.py`, `systemstate.py`, `qmemmand.py`, and `qubesvm.py`, and verified in Python that 306 `'9'` digits immediately raises `OverflowError` in `algo.pref_mem()`.

---

## LEAD Q43-D-0062-02 | qubes-core-admin/qubes/qmemman/algo.py:202 | Inverted sign (`squeezed_mem -= avail`) in `balance_when_low_on_mem` starves acceptors and prevents stuck-donor detection

- **Trust boundary & call chain:** `guest -> dom0` (`qmemmand`, affecting dom0 and peer qubes under memory pressure).
  1. Guest writes to `/local/domain/<domid>/memory/meminfo` (or any domain starts/stops/updates meminfo) -> `XSWatcher.meminfo_changed()` (`qmemmand.py:164`) / `domain_list_changed()` (`qmemmand.py:137`) -> `SystemState.do_balance()` (`systemstate.py:490-548`).
  2. `do_balance()` calls `algo.balance(xenfree - XEN_FREE_MEM_LEFT, self.dom_dict)` (`systemstate.py:499`, `algo.py:272-293`).
  3. When system memory is tight (`total_available_mem <= 0`, i.e., `xen_free_mem <= total_needed_mem`), `balance()` dispatches to `algo.balance_when_low_on_mem()` (`algo.py:287`, `algo.py:179-214`).
  4. `do_balance()` executes the returned `memset_reqs` sequentially (`systemstate.py:512-548`) and only invokes `debug_stuck_balance()` (which marks non-complying donors `no_progress = True`, `systemstate.py:456-488`) if a subsequent acceptor stalls waiting for `get_free_xen_mem()` (`systemstate.py:518-538`).

- **Attacker control, vulnerable code, and defect:**
  Under low-memory conditions (`total_available_mem <= 0`), an untrusted guest controls its reported `memory/meminfo` (hence its `pref_mem` and `avail = -needed_mem(dom)`) and whether it complies with Xen balloon-down requests in its kernel (`dom.mem_actual`).
  ```python
  # qubes-core-admin/qubes/qmemman/algo.py:194-214
      squeezed_mem = xen_free_mem
      for domid in donors:
          dom = dom_dict[domid]
          avail = -needed_mem(dom)
          if avail < 10 * 1024 * 1024:
              # Probably we have already tried making it exactly at pref_mem, give
              # up.
              continue
          squeezed_mem -= avail
          donors_rq.append((domid, pref_mem(dom)))
      # The below condition can happen if initially xen free memory is below 50M.
      if squeezed_mem < 0:
          return donors_rq
      for domid in acceptors:
          dom = dom_dict[domid]
          scale = 1.0 * pref_mem(dom) / total_mem_pref_acceptors
          target_nonint = dom.mem_actual + scale * squeezed_mem
          # Do not try to give more memory than static max.
          target = min(int(0.999 * target_nonint), dom.mem_max)
          acceptors_rq.append((domid, target))
      return donors_rq + acceptors_rq
  ```
  In `mem_info()` (`algo.py:246-248`), domains with `need < 0` (i.e., `mem_actual > pref_mem`) are placed in `donors`. At line 197, `avail = -needed_mem(dom)` is **positive** (the amount of memory to be squeezed out of the donor and added to the pool for acceptors). Yet line 202 executes `squeezed_mem -= avail` instead of `squeezed_mem += avail`, **subtracting** the reclaimed memory from `squeezed_mem`!
  Two concrete failure modes follow:
  1. **Complete starvation of acceptors (including dom0) and broken `no_progress` isolation:** Whenever the sum of `avail` across donors exceeds `xen_free_mem` (the normal low-memory case, and also reliably forceable by a compromised guest that holds > `xen_free_mem + 200 MiB`, reports `meminfo = 0`, and ignores balloon-down requests), `squeezed_mem` drops below `0` and line 205-206 returns `donors_rq` alone with **zero acceptors**. Because `acceptors_rq` is empty, `do_balance()` (`systemstate.py:512-548`) never enters the acceptor wait loop and therefore **never** calls `debug_stuck_balance()` (`systemstate.py:534`). As a result, a non-complying malicious guest is never flagged `dom.no_progress = True`; on every subsequent balance cycle it remains a donor whose `avail` drives `squeezed_mem < 0`, permanently preventing `qmemmand` from giving existing free Xen memory (or memory reclaimed from benign donors) to starving peer qubes or dom0 until memory pressure ends or a VM start triggers `do_balloon()`.
  2. **Severe under-allocation even when `squeezed_mem >= 0`:** Even without an attacker, if `xen_free_mem > sum(avail)` (e.g., `xen_free_mem = 500 MiB`, benign donor `avail = 400 MiB`), `squeezed_mem` becomes `500 - 400 = 100 MiB` instead of `900 MiB`, starving acceptors of both the reclaimed 400 MiB and an equal 400 MiB of already-free Xen memory.
  Note that the unit test `test_250_balance_when_low_on_mem` (`qubes/tests/qmemman.py:298-318`) actually pinned this buggy output (`[('1', 1395864371), ('5', 697932185)]` — donors only, zero acceptors, even though dom0 was at 768 MiB with 1024 MiB used and 50 MiB Xen free + ~205 MiB + ~102 MiB donated!).

- **Preconditions under Qubes OS defaults & unverified assumptions:**
  - Default Qubes OS installation with `qmemmand` running and system under memory pressure (`total_available_mem <= 0`, i.e., sum of all running qubes' `pref_mem` exceeds total Xen physical RAM minus 50 MiB).
  - Compromised qube with `maxmem > 0` holding more RAM than `MIN_PREFMEM + xen_free_mem` (for example, having previously inflated to its `maxmem` during idle time or normal workload) that disables/ignores its Xen balloon driver while writing a low `meminfo` value (`0` or `100000`).
  - Note: Under Qubes' threat model, cross-qube / dom0 availability degradation (DoS / OOM starvation) without confidentiality or integrity breach is typically classified as a reliability/DoS bug rather than a QSB; however, starving dom0 or critical service qubes (`sys-firewall`, `sys-net`) when free RAM is available has direct practical impact.

- **Decisive verification observation:**
  Under `total_available_mem <= 0` with `xen_free_mem > 0` (e.g., 200 MiB free above `XEN_FREE_MEM_LEFT`), have a starving acceptor (dom0 or benign AppVM with `mem_actual < pref_mem`) and a compromised guest holding 600 MiB that ignores balloon-down and writes `0` to `memory/meminfo`. Observe that `algo.balance()` returns only donor shrink requests with zero acceptor grow requests, `do_balance()` never calls `debug_stuck_balance()`, `dom.no_progress` stays `False`, and the starving acceptor never receives the free Xen memory (or memory donated by other benign qubes).

- **Duplicate check:**
  - **New:** Searched `/srv/lanes/qubeswave/history.tsv` and `/srv/lanes/qubeswave/ref/tracker/` for `squeezed_mem`, `balance_when_low_on_mem`, and `algo.py`. Zero prior advisories, issues, or PRs mention this inverted sign bug.

- **Other tree (`r44`) check:**
  - **Vulnerable in `r44` too:** `trees/r44/qubes-core-admin/qubes/qmemman/algo.py:204` has the exact same `squeezed_mem -= avail` line (only log formatting changed between `r43` and `r44`).

- **Cross-repo variant check:**
  - `qubesidx.py similar r43:qubes-core-admin/qubes/qmemman/algo.py:balance_when_low_on_mem` returned `balance_when_enough_mem`, `balance`, `balloon`, `mem_info`, `needed_mem`, `SystemState.do_balance`, `debug_stuck_balance`, `is_balance_req_significant`, `do_balloon`. Checked `balloon()` (`algo.py:89`: `available -= need` where `need < 0`, which correctly *adds* `-need`), `mem_info()` (`algo.py:255`: `total_available_mem = xen_free_mem - total_needed_mem`, correct), and `balance_when_enough_mem()` (no sign inversion).
  - `qubesidx.py query "inverted sign subtract instead of add available memory balance"` returned `SystemState.is_balance_req_significant`, `algo.balance`, `SystemState.do_balance`, `algo.needed_mem`, `algo.balance_when_low_on_mem`, `SystemState.debug_stuck_balance`, `algo.balloon`, `double_buffer_substract`, `buffer_substract`; no other sign-inversion variant found in `qmemman`.

- **Confidence:** `high` — mathematically proven directly from lines 197-206 of `algo.py`, confirmed by executing `algo.balance()` on `r43` and by inspecting `qubes/tests/qmemman.py:229-318` where the test itself inadvertently captured the empty-acceptors output.

---

## LEAD Q43-D-0062-03 | qubes-core-admin/qubes/qmemman/algo.py:99 | `balloon()` lacks lower-bound clamp after `REQ_SAFETY_NET_FACTOR`, allowing targets below `MIN_PREFMEM` or negative XenStore `memory/target`

- **Trust boundary & call chain:** `guest -> dom0` (`qmemmand`, affecting peer donor qubes or dom0 during VM startup ballooning).
  1. Starting a VM calls `QubesVM.request_mem()` (`qubesvm.py:2084-2126`) -> `QMemmanClient.request_mem()` (`client.py:38-39`) -> `QMemmanReqHandler.handle()` (`qmemmand.py:214-218`) -> `SystemState.do_balloon()` (`systemstate.py:224-275`).
  2. In each iteration of `do_balloon()`, `SystemState.do_balloon()` calls `algo.balloon(mem_size + XEN_FREE_MEM_LEFT - xenfree, self.dom_dict)` (`systemstate.py:263-265`, `algo.py:73-104`).
  3. Each returned `(domid, mem_target)` pair is passed directly to `SystemState.mem_set(domid, memset)` (`systemstate.py:270`, `systemstate.py:178-205`), which calls `xc.domain_setmaxmem(int(domid), int(val / 1024) + 1024)`, `xc.domain_set_target_mem(int(domid), int(val / 1024))`, and writes `str(int(val / 1024 - 16 * 1024))` to XenStore `/local/domain/<domid>/memory/target` (and `str(int(val / 1024))` to `memory/static-max` if `use_hotplug`).

- **Attacker control, vulnerable code, and defect:**
  An untrusted guest can influence `available` and `scale` in `balloon()` by reporting high `memory/meminfo` (inflating its own `pref_mem` to `mem_max` so it contributes `0` to `available`) or refusing to balloon (causing `do_balloon` to set `dom.no_progress = True` at `systemstate.py:258` and drop it from `donors` on the next iteration), pushing `scale = mem_size / available` close to `1.0` for the remaining benign donors (including dom0 or large-`maxmem` AppVMs).
  ```python
  # qubes-core-admin/qubes/qmemman/algo.py:93-104
      if available < mem_size:
          return []
      scale = 1.0 * mem_size / available
      for donors_iter in donors:
          domid, mem = donors_iter
          mem_borrowed = mem * scale * REQ_SAFETY_NET_FACTOR
          log.info("borrow {} from {}".format(mem_borrowed, domid))
          mem_target = int(dom_dict[domid].mem_actual - mem_borrowed)
          request.append((domid, mem_target))
      return request
  ```
  Because `mem_borrowed` multiplies `mem` (`= mem_actual - pref_mem`) by `scale * 1.05` (`REQ_SAFETY_NET_FACTOR`) without clamping `mem_target >= pref_mem(dom)` or `mem_target >= MIN_PREFMEM` (or even `>= 0`):
  - Whenever `scale > 1 / 1.05` (`~0.9524`), every donor is asked to shrink **below** its `pref_mem` by up to `5%` of `(mem_actual - pref_mem)`.
  - For a benign donor at `mem_actual = 4000 MiB` (the default `maxmem` of Qubes AppVMs) and `pref_mem = 200 MiB` (`mem = 3800 MiB`) when `scale = 1.0`: `mem_borrowed = 3990 MiB`, so `mem_target = 10 MiB` (20x below `MIN_PREFMEM`), and `SystemState.mem_set` writes **`-6144`** KiB (`10 MiB - 16 MiB`) to XenStore `/local/domain/<domid>/memory/target`!
  - For any donor with `mem_actual >= 4200 MiB` and `pref_mem = 200 MiB` (or generally `mem_actual >= 21 * pref_mem`, e.g., a donor with `maxmem >= 4200 MiB`, such as a 8 GiB or 16 GiB AppVM or dom0 with large `mem_actual`), `mem_target` becomes **`<= 0`** (e.g., `-15 MiB` at 4500 MiB, `-190 MiB` at 8000 MiB). `mem_set()` then passes a negative target to `xc.domain_setmaxmem()` / `xc.domain_set_target_mem()` (which silently swallows exceptions at `systemstate.py:190-191`) while unconditionally writing a negative number to XenStore `memory/target` (and `memory/static-max` if `use_hotplug`), and persisting negative `dom.last_target = val` (`systemstate.py:182`).
  - Even at `mem_actual = 3000 MiB` and `pref_mem = 200 MiB`, `mem_target = 60 MiB` (50 MiB in XenStore `memory/target`), which can OOM-kill processes or crash the peer donor qube when its Linux Xen balloon driver attempts to balloon down to 50 MiB (or reacts to `memory/target` near/below 0, clamped only by guest kernel `balloon_minimum_target()`).

- **Preconditions under Qubes OS defaults & unverified assumptions:**
  - A new VM starts (or `do_balloon` runs) requiring nearly all `available` surplus memory (`scale > 0.9524`, e.g., tight host RAM or an attacker qube withholding its surplus via high `meminfo` or refusing ballooning so `scale` on remaining donors approaches `1.0`).
  - A benign donor qube has `mem_actual` much larger than its current `pref_mem` (e.g., default `maxmem = 4000 MiB` idle AppVM at `pref_mem = 200 MiB` -> `mem_target = 10 MiB`, XenStore `memory/target = -6144`; or a qube with `maxmem > 4200 MiB` -> `mem_target < 0`).
  - Unverified in this source-only lane: exact behavior of the Qubes guest Linux `xen-balloon` driver when `memory/target` is negative (`strtoull` parse failure -> ignored vs. minimum-target clamp) and how `pyxc_domain_set_target_mem` converts negative Python `int` to unsigned `uint64_t`/`unsigned long` (if cast via `unsigned long`, a negative value could wrap to a huge positive value or raise `OverflowError` caught by `except Exception: pass` at `systemstate.py:190`).

- **Decisive verification observation:**
  Configure a benign donor qube with `mem_actual = 4000 MiB` (or `4500 MiB`) and `pref_mem = 200 MiB`, and trigger `do_balloon()` for `mem_size` near `available` (e.g., by having a hostile qube inflate its `meminfo` to `maxmem` so it donates `0` and `scale ~= 1.0`). Observe `qmemmand` logging `mem-set domain <donor> to 10485760` (or negative bytes for `4500 MiB`), writing a negative integer (`-6144` or `-31744`) to `/local/domain/<donor>/memory/target`, and driving the benign donor far below `MIN_PREFMEM` (triggering guest OOM killer when target is positive-but-tiny, e.g. 60 MiB).

- **Duplicate check:**
  - **New:** Searched `/srv/lanes/qubeswave/history.tsv` and `/srv/lanes/qubeswave/ref/tracker/` for `REQ_SAFETY_NET_FACTOR`, `balloon`, and `algo.py`. Not previously reported or patched.

- **Other tree (`r44`) check:**
  - **Vulnerable in `r44` too:** `trees/r44/qubes-core-admin/qubes/qmemman/algo.py:98-105` has the exact same unclamped `mem_target = int(dom_dict[domid].mem_actual - mem_borrowed)` computation.

- **Cross-repo variant check:**
  - `qubesidx.py similar r43:qubes-core-admin/qubes/qmemman/algo.py:balloon` and `qubesidx.py query "balloon memory target below minimum or negative mem_set"` checked `SystemState.do_balloon`, `SystemState.do_balloon_dom`, `SystemState.mem_set`, `SystemState.do_balance`, `algo.balance_when_enough_mem`, and `algo.balance_when_low_on_mem`. Note a related unclamped write in `SystemState.do_balance` (`systemstate.py:541-546`, outside this chunk): `self.mem_set(domid, self.get_free_xen_mem() + dom.mem_actual - XEN_FREE_MEM_LEFT)` also lacks a lower-bound check when `get_free_xen_mem()` is negative (`assigned_but_unused > xen_free`), which could likewise pass a tiny or negative target to `mem_set()`.

- **Confidence:** `medium` — the missing lower-bound clamp and resulting sub-`MIN_PREFMEM` / negative `memory/target` arithmetic are mathematically certain (`high` as a code defect), while cross-boundary exploitability is `medium` because triggering it requires tight system memory during a VM start alongside an idle donor holding ~3.5-4+ GiB, and guest `xen-balloon` response to negative vs. small-positive targets needs live confirmation.
