# Findings — Chunk Q44-G-0114

## LEAD Q44-G-0114-01 | qubes-core-admin/qubes/qmemman/algo.py:37 | Unbounded guest XenStore meminfo triggers persistent OverflowError DoS in qmemmand

- **Trust boundary:** `guest -> dom0` (any compromised AppVM, DispVM, TemplateVM, NetVM, or USBVM with `maxmem > 0` attacking dom0 `qmemmand` and disrupting memory balancing and VM startup for dom0 and all peer qubes).
- **Exact call chain:**
  1. Permission grant at VM creation: `qubes-core-admin/qubes/vm/qubesvm.py:3264-3270` (`QubesVM.create_xs_entries`) writes `/local/domain/{xid}/memory/meminfo` and sets XenStore ownership `[{"dom": xid}]`, allowing the guest to write arbitrary bytes up to XenStore's `quota-maxsize` (default 2048 bytes).
  2. Ingestion: `qubes-core-admin/qubes/tools/qmemmand.py:146-169` (`XSWatcher.meminfo_changed`) reads `/local/domain/{domid}/memory/meminfo` as `bytes` -> `qubes-core-admin/qubes/qmemman/systemstate.py:452-462` (`SystemState.refresh_meminfo`) -> `qubes-core-admin/qubes/qmemman/algo.py:47-51` (`refresh_meminfo_for_domain`) -> `qubes-core-admin/qubes/qmemman/algo.py:37-44` (`sanitize_and_parse_meminfo`).
  3. Persistent failure paths after `dom.mem_used` is poisoned:
     - `SystemState.refresh_meminfo` (`systemstate.py:462`) -> `SystemState.do_balance` (`systemstate.py:563-573`) -> `SystemState.clear_outdated_error_markers` (`systemstate.py:219-232`) -> `algo.pref_mem` (`algo.py:54-60`).
     - On every subsequent VM start / memory claim: `QubesVM.request_mem` (`qubesvm.py:2537-2558`) -> `QMemmanClient.request_mem` / `claim_mem` (`client.py:38-51`) -> `QMemmanReqHandler.handle` (`qmemmand.py:216-241`) -> `SystemState.do_balloon` (`systemstate.py:285-326`, which resets `dom.no_progress = False` at line 292) -> `algo.balloon` (`algo.py:73-83`) -> `algo.needed_mem` (`algo.py:63-67`) -> `algo.pref_mem` (`algo.py:54-60`).
     - Also `SystemState.do_balloon_dom` (`systemstate.py:373,406`), `SystemState.is_balance_req_significant` (`systemstate.py:484`), `SystemState.print_stats` (`systemstate.py:511`), and `algo.mem_info` (`algo.py:253,255`).
- **Attacker-controlled input and vulnerable code:** The guest controls the entire contents of `/local/domain/{xid}/memory/meminfo` (up to 2048 bytes under XenStore defaults).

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

- **What goes wrong:** `sanitize_and_parse_meminfo()` checks only truthiness and `.isdigit()`, with no digit-length or value upper bound. `refresh_meminfo_for_domain()` stores the unbounded Python `int` into `dom.mem_used` in `system_state.dom_dict`. When `pref_mem(dom)` multiplies `dom.mem_used * CACHE_FACTOR` (`CACHE_FACTOR = 1.3`, IEEE-754 `float`) *before* clamping with `min(mem_used, dom.mem_max)`, any value with `>= 306` ASCII `'9'` digits (where `dom.mem_used > sys.float_info.max` ~ `1.7976931348623157e+308`) raises `OverflowError: int too large to convert to float`. Both `XSWatcher.meminfo_changed` (`qmemmand.py:167`) and `QMemmanReqHandler.handle` (`qmemmand.py:246`) catch the exception without clearing `dom.mem_used`, so `dom_dict[domid].mem_used` stays poisoned persistently. Every subsequent `do_balance()` aborts (freezing `/var/run/qubes/qmemman-avail-mem` and stopping all rebalancing across dom0 and peer qubes), and every `do_balloon()` when Xen free memory is below `mem_size + XEN_FREE_MEM_MIN` aborts and closes the client socket without `OK`/`FAIL` (causing `QubesVM.request_mem` to raise `QubesMemoryError` and blocking new VM launches until the offending guest is destroyed or overwrites `meminfo`). Note also as defense in depth that if a `str` were ever passed instead of `bytes`, `str.isdigit()` accepts non-ASCII Unicode superscripts (such as `"\u00b2"`) that fail `int()` with `ValueError` (under Xen's `xen.lowlevel.xs`, `xs.read()` returns `bytes`, where `b"\xc2\xb2".isdigit()` is `False`).
- **Preconditions and unverified assumptions:** Holds under Qubes OS defaults: every dynamically memory-managed VM (`maxmem > 0`, default `4000 MiB`) has guest ownership of `memory/meminfo`, and 306 bytes is well below XenStore's 2048-byte entry quota. Live end-to-end XenStore write from a running guest to `qmemmand` was not executed in this source-only audit; the 306-digit `OverflowError` threshold was verified directly against the `r44` module. Under Qubes OS's threat model, availability-only DoS is classified outside QSB scope, though it impacts dom0 and all peer qubes.
- **Decisive observation for verification:** On a running Qubes OS system with `qmemmand` active, after a guest writes a 306-byte (or 310-byte) ASCII digit string to its own `/local/domain/<domid>/memory/meminfo`, check dom0 `qmemmand` logs for `OverflowError: int too large to convert to float` at `algo.py:56`, confirm that subsequent `meminfo` updates from other domains also fail with the same `OverflowError`, and confirm that starting a new qube when Xen free memory requires ballooning fails with `QubesMemoryError` while the offending qube remains running. After clamping `mem_used` or capping digit length in `sanitize_and_parse_meminfo()` / `pref_mem()`, the same write must be rejected (`None`) or clamped to `dom.mem_max` with zero exceptions and normal balancing/startup.
- **Duplicate check:** **Already reported in tracker, not yet fixed upstream.** Recorded in `/srv/lanes/qubeswave/history.tsv` and `/srv/lanes/qubeswave/ref/tracker/advisories/02-outside-threat-model-worth-fixing/06-LOW-DOS-qmemman-freeze-and-qubesdb-dom0-memory-exhaustion.md` (Part 1, `ADV:06`), with a local tracker patch (`patches/qubes-core-admin.patch` commit `1dd5be1`) that has not been merged upstream.
- **`r43` parity:** Yes — identical vulnerable code is present in `r43` at `qubes-core-admin/qubes/qmemman/algo.py:37-60`.
- **Cross-repo variant check:**
  - `qubesidx.py similar r44:qubes-core-admin/qubes/qmemman/algo.py:sanitize_and_parse_meminfo`
  - `qubesidx.py similar r44:qubes-core-admin/qubes/qmemman/algo.py:pref_mem`
  - `qubesidx.py query "xenstore read isdigit int untrusted memory float overflow"`
  - Checked hits:
    - `qubes-core-admin/qubes/app.py:564-583` (`QubesHost.get_vm_stats.query_xs_memory`): sibling unbounded parse of guest-owned `/local/domain/{domid}/memory/meminfo` and `swapinfo` (`untrusted_value.isascii()` and `untrusted_value.isdigit()` -> `int(untrusted_value)` with no digit-length or value upper bound). Values flow into `current[domid]["memory_with_swap_used"]` / `["swap_used"]` (`app.py:658-663`) and `admin.vm.Stats` (`qubes/api/admin.py:2635,2642`) as integers (no float multiplication inside `qubes-core-admin`, so `qubesd` does not throw `OverflowError`, though downstream stats clients receive up to ~2048-digit integers).
    - `qubes-core-admin/qubes/api/__init__.py:357-379` (`AbstractQubesAPI.validate_number`): safe — checks `isinstance(..., bytes)`, `isdigit()`, `len < 20`, and rejects spurious leading zeros.
    - `qubes-app-linux-split-gpg2/splitgpg2/__init__.py:184-199` (`sanitize_int`): safe — enforces `1 <= len <= len(str(max_value))`, ASCII decimal regex, and `min_value <= res <= max_value`.
- **Confidence:** `high` — exact trust boundary (`qubesvm.py:3264-3270`), full call paths into `do_balance` and `do_balloon`, and exact `OverflowError` boundary (`>= 306` ASCII digits) are directly verified in the `r44` source.

---

## LEAD Q44-G-0114-02 | qubes-core-admin/qubes/qmemman/algo.py:204 | Inverted sign in balance_when_low_on_mem lets a non-cooperating guest evade no_progress and starve dom0 and peer qubes

- **Trust boundary:** `guest -> dom0` and `guest -> peer qubes` (compromised guest with `maxmem > 0` attacking dom0 `qmemmand` balancing under memory pressure to prevent dom0 and starving peer qubes from receiving free Xen memory or honest donations).
- **Exact call chain:**
  1. Guest writes crafted `memory/meminfo` (`qubesvm.py:3264-3270`) and ignores cooperative XenStore `memory/target` balloon-down requests (a compromised guest controls its own balloon driver).
  2. `qubes-core-admin/qubes/tools/qmemmand.py:146-169` (`XSWatcher.meminfo_changed`) -> `qubes-core-admin/qubes/qmemman/systemstate.py:452-462` (`SystemState.refresh_meminfo`) -> `systemstate.py:563-623` (`SystemState.do_balance`) -> `qubes-core-admin/qubes/qmemman/algo.py:274-295` (`balance`) -> `algo.py:222-267` (`mem_info`) -> `algo.py:181-216` (`balance_when_low_on_mem`).
  3. Return value `memset_reqs` is applied in `SystemState.do_balance` (`systemstate.py:581-619`), which only calls `SystemState.debug_stuck_balance` (`systemstate.py:529-561`, the only place `dom.no_progress = True` is set during balancing) when waiting for free memory before an acceptor entry (`mem > dom.mem_actual`).
- **Attacker-controlled input and vulnerable code:** The guest controls its own `/local/domain/{xid}/memory/meminfo` (and therefore its `pref_mem` within `[MIN_PREFMEM, dom.mem_max]`) and controls whether its guest balloon driver releases pages when dom0 lowers `/local/domain/{xid}/memory/target`.

```python
# qubes-core-admin/qubes/qmemman/algo.py:194-216
    donors_rq = []
    acceptors_rq = []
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

- **What goes wrong:** For every donor, `needed_mem(dom) = pref_mem(dom) - dom.mem_actual < 0`, so `avail = -needed_mem(dom)` at line 199 is strictly positive (`>= 10 MiB` via line 200). Line 204 executes `squeezed_mem -= avail` instead of `squeezed_mem += avail`. Every donor therefore *subtracts* its donation from `squeezed_mem` (initialized to `xen_free_mem = xenfree - 50 MiB`), contradicting the function docstring (lines 179-180) and the comment at line 206 (`# The below condition can happen if initially xen free memory is below 50M.`). Whenever total donor surplus exceeds `xen_free_mem`, `squeezed_mem` goes negative and line 207 returns `donors_rq` alone, completely omitting all `acceptors_rq` (even `qubes/tests/qmemman.py:312-318` accidentally pinned this buggy donor-only return value).
  Because `memset_reqs` then contains only donor requests (`mem < dom.mem_actual`), in `SystemState.do_balance` (`systemstate.py:581-619`) the wait condition `self.get_free_xen_mem() - (mem - dom.mem_actual) < 0.9 * XEN_FREE_MEM_LEFT` is never entered for a donor, so `debug_stuck_balance()` is **never called** and `attacker.no_progress` is **never set to `True`**. Under memory pressure where starving acceptors' total need `A_need > 2 * xen_free_mem`, a non-cooperating guest holding memory can report `meminfo` so its `avail` lies in `(xen_free_mem - D_honest, A_need - D_honest - xen_free_mem]` (keeping `total_available_mem <= 0` so `balance_when_low_on_mem` runs, while driving `squeezed_mem < 0`). `do_balance()` then loops indefinitely without ever marking the attacker `no_progress` and without ever allocating the available `xen_free_mem` (or memory donated by honest peer donors) to starving dom0 or peer qubes. (By contrast, with `squeezed_mem += avail`, acceptors stay in `memset_reqs`, `do_balance()` times out waiting on the first acceptor, `debug_stuck_balance()` marks `attacker.no_progress = True`, and `systemstate.py:609-614` immediately grants the available free Xen memory to the starving acceptor.)
- **Preconditions and unverified assumptions:** Requires memory pressure (`total_available_mem <= 0` with `A_need > 2 * xen_free_mem`) and a compromised guest that has been allocated memory above `MIN_PREFMEM + xen_free_mem` and ignores balloon-down requests while writing crafted `memory/meminfo`. Note also that even without a malicious guest, this sign bug impairs low-memory balancing whenever any honest donor has `avail > xen_free_mem` (delaying acceptor allocation until a second balance cycle after the donor finishes shrinking, and under-allocating when `0 < avail < xen_free_mem`). Under Qubes OS's threat model, this is a cross-boundary availability/starvation defect (can push dom0 or peer qubes toward OOM under memory pressure, no confidentiality or code-execution break). Live end-to-end reproduction on a Xen host was not run in this source-only audit; the sign error and donor-only return were verified directly against `r44` `algo.py`.
- **Decisive observation for verification:** Set up `dom0` (or a peer acceptor) below `pref_mem` (e.g., `mem_actual = 768 MiB`, `pref_mem = 1681 MiB`), `xen_free_mem = 150 MiB` (`xenfree = 200 MiB`), and a non-cooperating guest with `mem_actual = 1000 MiB` reporting `mem_used = 600 MiB` (`pref_mem = 780 MiB`, `avail = 220 MiB`). Observe that `algo.balance()` returns only `[("<guest>", 817889280)]` with dom0 omitted, and across repeated `SystemState.do_balance()` invocations while the guest ignores `memory/target`, `guest.no_progress` stays `False` and dom0 receives `0` bytes of the `150 MiB` free Xen memory. With `squeezed_mem += avail`, `algo.balance()` includes dom0 in `acceptors_rq`, `debug_stuck_balance()` marks `guest.no_progress = True` on the first round, and dom0 receives the available `150 MiB`.
- **Duplicate check:** **New.** Not present in `/srv/lanes/qubeswave/history.tsv` or anywhere in `/srv/lanes/qubeswave/ref/tracker/`.
- **`r43` parity:** Yes — identical vulnerable code is present in `r43` at `qubes-core-admin/qubes/qmemman/algo.py:179-214` (bug at line 202: `squeezed_mem -= avail`).
- **Cross-repo variant check:**
  - `qubesidx.py similar r44:qubes-core-admin/qubes/qmemman/algo.py:balance_when_low_on_mem`
  - `qubesidx.py query "memory balance donor acceptor squeezed_mem needed_mem"`
  - Checked hits:
    - `qubes-core-admin/qubes/qmemman/algo.py:111-176` (`balance_when_enough_mem`): accumulates `mem_left += target - dom.mem_max` (sign correct).
    - `qubes-core-admin/qubes/qmemman/algo.py:73-106` (`balloon`): accumulates `available -= need` where `need < 0` (sign correct).
    - `qubes-core-admin/qubes/qmemman/algo.py:222-267` (`mem_info`): computes `total_available_mem = xen_free_mem - total_needed_mem` where donor `need < 0` increases `total_available_mem` (sign correct).
    - `qubes-core-admin/qubes/qmemman/systemstate.py:529-561` (`debug_stuck_balance`): assumes `memset_reqs` lists donors followed by acceptors; no sign error, but its eviction logic is defeated when `balance_when_low_on_mem` drops all acceptors.
- **Confidence:** `high` — unambiguous sign error contradicting the function's own comments, directly verified on `r44` `algo.py`, with the exact `debug_stuck_balance` / `no_progress` bypass traced end-to-end in `systemstate.py:581-619`.

---

## LEAD Q44-G-0114-03 | qubes-core-admin/qubes/qmemman/algo.py:104 | Unfloored REQ_SAFETY_NET_FACTOR in balloon() computes sub-MIN_PREFMEM or negative targets for large idle donor VMs

- **Trust boundary:** `guest -> dom0` and `guest -> peer qubes` (compromised guest reporting `mem_used >= mem_max` to withdraw its own surplus from `available` during another VM's large memory allocation, pushing `scale` toward `1.0` and driving an idle peer donor VM's `mem_target` far below `MIN_PREFMEM` or negative).
- **Exact call chain:**
  1. Compromised guest writes `memory/meminfo` `>= mem_max` (`qubesvm.py:3264-3270`) -> `XSWatcher.meminfo_changed` (`qmemmand.py:146-169`) -> `algo.refresh_meminfo_for_domain` (`algo.py:47-51`), making `needed_mem(attacker) >= 0` so the attacker is excluded from `donors` in `algo.balloon`.
  2. Dom0 requests memory for a new VM via `QubesVM.request_mem` (`qubesvm.py:2537-2558`) -> `QMemmanClient.request_mem` / `claim_mem` (`client.py:38-51`) -> `QMemmanReqHandler.handle` (`qmemmand.py:216-241`) -> `SystemState.do_balloon` (`systemstate.py:285-336`) -> `algo.balloon` (`algo.py:73-106`) -> `SystemState.mem_set` (`systemstate.py:239-266`).
- **Attacker-controlled input and vulnerable code:** A compromised guest controls its own `memory/meminfo` (and thus whether it participates in `available`), while dom0 computes donor `mem_target` in `algo.balloon`:

```python
# qubes-core-admin/qubes/qmemman/algo.py:95-106
    if available < mem_size:
        return []
    scale = 1.0 * mem_size / available
    for donors_iter in donors:
        domid, mem = donors_iter
        mem_borrowed = mem * scale * REQ_SAFETY_NET_FACTOR
        log.info("borrow {:,.0f} from {}".format(mem_borrowed, domid))
        mem_target = int(dom_dict[domid].mem_actual - mem_borrowed)
        request.append((domid, mem_target))
    return request
```

- **What goes wrong:** `REQ_SAFETY_NET_FACTOR = 1.05` (`algo.py:32`) scales every donor's borrowed memory by 105% with no lower bound on `mem_target` (neither `pref_mem(dom)`, `MIN_PREFMEM`, nor `0`). When `scale` approaches `1.0` (`mem_size` close to `available`), `mem_target` becomes `1.05 * pref_mem - 0.05 * mem_actual`.
  - For a default Qubes AppVM donor (`maxmem = 4000 MiB`, `mem_actual = 4000 MiB`, idle `mem_used = 150 MiB` -> `pref_mem = 200 MiB`), at `scale = 0.99`, `algo.balloon()` requests `mem_target = 49.9 MiB` (`SystemState.mem_set` at `systemstate.py:248-259` sets `domain_setmaxmem` to `51 MiB` and writes `+34 MiB` to XenStore `target` — far below the VM's `150 MiB` used memory and `MIN_PREFMEM = 200 MiB`); at `scale = 1.0`, `algo.balloon()` requests `mem_target = 10 MiB` and `SystemState.mem_set` subtracts `16 MiB` (`int(val / 1024 - 16 * 1024)`), writing negative `"-6144"` to `/local/domain/<victim>/memory/target`.
  - For a donor with `mem_actual > 21 * pref_mem` (e.g., an idle `maxmem = 8000 MiB` VM holding `5000 MiB` with `pref_mem = 200 MiB`), at `scale = 1.0`, `algo.balloon()` itself returns negative `mem_target = -40 MiB`. `SystemState.mem_set` then stores negative `dom.last_target = -40 MiB`, passes a negative KiB count to `xc.domain_setmaxmem` (exception silently swallowed by `except Exception: pass` at `systemstate.py:251`), and writes a negative integer string to XenStore `target`.
- **Preconditions and unverified assumptions:** Reaching `scale > 1 / 1.05` (`~0.9524`) with a large overshoot requires a single `do_balloon(mem_size)` call requesting nearly as much memory as the total donor surplus (`available >= victim_surplus`), so `mem_size` itself must be large (e.g., `~3620+ MiB` for a `4000 MiB` idle donor — such as starting a 4 GiB fixed-memory HVM/VM rather than a default `400 MiB` AppVM). While a compromised guest can push `scale` toward `1.0` by inflating its own `meminfo` to `mem_max` (removing itself from `available`), the bug can also occur non-maliciously whenever a large VM starts on a tight host. Guest-kernel `xen-balloon` reaction to a positive low target (`~34 MiB`) vs a negative XenStore target string (`"-6144"`) was not live-tested in this source-only audit.
- **Decisive observation for verification:** Call `algo.balloon(3800 * MB, {"2": victim})` with an idle default-`maxmem` victim (`mem_used = 150 MiB`, `mem_max = 4000 MiB`, `mem_actual = 4000 MiB`) and observe `mem_target == 10485760` (`10 MiB`, far below `MIN_PREFMEM = 200 MiB`, causing `mem_set` to write `"-6144"` to XenStore `target`); call `algo.balloon(4800 * MB, {"2": victim_5g})` with `mem_actual = 5000 MiB` and observe negative `mem_target == -41943040` (`-40 MiB`). After clamping `mem_target` (e.g., to at least `MIN_PREFMEM` / `pref_mem(dom)` or capping `mem_borrowed <= mem`), `mem_target` must never drop below `MIN_PREFMEM` or go negative.
- **Duplicate check:** **New.** Not present in `/srv/lanes/qubeswave/history.tsv` or `/srv/lanes/qubeswave/ref/tracker/`.
- **`r43` parity:** Yes — identical vulnerable code is present in `r43` at `qubes-core-admin/qubes/qmemman/algo.py:73-104` (lines 100-102).
- **Cross-repo variant check:**
  - `qubesidx.py similar r44:qubes-core-admin/qubes/qmemman/algo.py:balloon`
  - `qubesidx.py query "balloon mem_target REQ_SAFETY_NET_FACTOR mem_set negative target"`
  - Checked hits:
    - `qubes-core-admin/qubes/qmemman/systemstate.py:239-266` (`SystemState.mem_set`): subtracts `16 * 1024` KiB (`val / 1024 - 16 * 1024`) with no floor, amplifying any `mem_target < 16 MiB` into a negative XenStore `target` string.
    - `qubes-core-admin/qubes/qmemman/systemstate.py:609-614` (`SystemState.do_balance`): on stuck-balance abort, calls `self.mem_set(domid, self.get_free_xen_mem() + dom.mem_actual - XEN_FREE_MEM_LEFT)` without a `MIN_PREFMEM`/non-negative floor (outside this chunk, in `systemstate.py`).
    - `qubes-core-admin/qubes/qmemman/algo.py:111-176` (`balance_when_enough_mem`): safe (`target >= int(0.999 * pref_mem(dom))`).
    - `qubes-core-admin/qubes/qmemman/algo.py:181-216` (`balance_when_low_on_mem`): donors are set directly to `pref_mem(dom)` (no negative overshoot).
- **Confidence:** `medium` — the arithmetic overshoot below `MIN_PREFMEM` and below zero in `algo.py:101-104` (and negative XenStore write via `systemstate.py:259`) is directly verified, but cross-boundary exploitation requires a concurrent large-memory VM launch (`>= ~3.6 GiB`) on a tight host and live guest OOM behavior under low `target` was not tested here.
