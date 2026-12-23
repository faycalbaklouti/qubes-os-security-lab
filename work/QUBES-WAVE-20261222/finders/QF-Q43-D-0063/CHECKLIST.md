# Bug-Class Sweep Checklist: Q43-D-0063

Chunk: `qubes-core-admin/qubes/qmemman/systemstate.py:1-559` (tree `r43`, class `R43D`, 17 functions).

## a. C memory & integer safety

- Checked: `systemstate.py` is pure Python 3 with no C buffers, `ctypes`, or manual allocations, but calls Xen C extension bindings `xen.lowlevel.xc` (`physinfo`, `domain_getinfo`, `domain_setmaxmem`, `domain_set_target_mem` at lines `68`, `90`, `121`, `188`, `190`) and `xen.lowlevel.xs` (`read`, `write` at lines `80`, `139`, `142`, `195`, `201`).
- Found (integer/float overflow): Guest-controlled `dom.mem_used` (parsed in `algo.py:39-44` via unbounded `.isdigit()`) reaches `algo.pref_mem(dom)` (`dom.mem_used * CACHE_FACTOR`) from `clear_outdated_error_markers:171`, `do_balloon:264`, `do_balloon_dom:310,341`, `is_balance_req_significant:418`, `print_stats:443`, and `do_balance:497,499,505,551`, raising `OverflowError: int too large to convert to float` on >=306-digit values (Lead `Q43-D-0063-03`).
- Found (signedness / negative integer target): `mem_set:188-204` does not clamp `val` to a safe `[MIN, dom.mem_max]` range. When `algo.balloon` (`algo.py:93-95`) overshoots via `REQ_SAFETY_NET_FACTOR = 1.05` or `do_balance:538-543` falls back with `get_free_xen_mem() < XEN_FREE_MEM_LEFT`, `int(val / 1024 - 16 * 1024)` becomes negative (written to XenStore `memory/target`), and negative `val` passes negative values to `xc.domain_setmaxmem`/`xc.domain_set_target_mem` (exceptions swallowed at `:191-192`) while leaving `dom.last_target < 0` (Leads `Q43-D-0063-01`, `Q43-D-0063-05`).
- Found (floating-point scaling asymmetry): `get_free_xen_mem:89-100` multiplies `physinfo()["free_memory"] * 1024` by `MEM_OVERHEAD_FACTOR = 1.0 / 1.00781` while subtracting unscaled `assigned_but_unused = sum(max(0, dom.last_target - dom.mem_current))`, allowing a guest to create a ~0.775% (~29.5 MiB for 3800 MiB released) phantom deficit via voluntary `XENMEM_decrease_reservation` (Lead `Q43-D-0063-01`).
- Found (minor off-by-one window, non-security): `do_balloon_dom:367` computes `ring[-LAST_SECOND] - ring[-1]` (`LAST_SECOND = 10`), spanning 9 intervals (`0.9s`) rather than `1.0s`.

## b. Shared memory & double-fetch

- Checked: No vchan/grant rings or X11 SHM buffers in `systemstate.py`. Checked TOCTOU races across XenStore and hypervisor state queries.
- Found (TOCTOU `maxmem` cap bypass): In `do_balance:517-544`, the `while` condition checks `self.get_free_xen_mem() - (mem - dom.mem_actual) < 0.9 * XEN_FREE_MEM_LEFT`, sleeps `BALLOON_DELAY` (`0.1s`), calls `self.refresh_mem_actual()`, decrements `ntries`, and when `ntries <= 0` calls `self.mem_set(domid, self.get_free_xen_mem() + dom.mem_actual - XEN_FREE_MEM_LEFT)` without re-checking the `while` condition or clamping to `min(mem, dom.mem_max)`. Free memory rising during the 5th sleep causes `xc.domain_setmaxmem` to raise `d->max_pages` above `dom.mem_max` (Lead `Q43-D-0063-01`).
- Checked (`refresh_mem_actual:138-146`): `hotplug-max` and `static-max` are read without a XenStore transaction, but both keys reside under dom0-owned `roperm` `/local/domain/<domid>/memory` (not guest-writable).
- Checked (`dom.mem_actual` initialization race): A short-lived domain added via `domain_list_changed(refresh_only=True)` that disappears from `xc.domain_getinfo()` before `refresh_mem_actual()` leaves `dom.mem_actual = None`, raising `AssertionError` at `clear_outdated_error_markers:168` (transient until `@releaseDomain`) or `TypeError` at `do_balloon_dom:312,324` (Lead `Q43-D-0063-06`).

## c. Path, filename & filesystem safety

- Checked (`get_xs_path:73-74`): Constructs `/local/domain/<domid>/memory/<key>` using dom0-enumerated `domid` strings (`qmemmand.py:104-114`, `xc.domain_getinfo`) and hardcoded key literals (`"target"`, `"hotplug-max"`, `"static-max"`). No path traversal or guest-controlled path component.
- Checked (`do_balance:492`): Checks fixed dom0 path `/var/run/qubes/do-not-membalance`.
- Checked (`do_balance:554-559`): Writes `/var/run/qubes/qmemman-avail-mem.tmp` with `open(..., "w")` (no `O_NOFOLLOW`/`O_EXCL`), `os.chmod(..., 0o644)`, and `os.replace(...)`. Because `/var/run/qubes` is dom0-only (`root:qubes`) and inaccessible to untrusted guests, this is not cross-boundary exploitable (dom0-local hygiene note only).

## d. Protocol framing & escaping

- Checked: Socket framing is handled outside this chunk in `qmemmand.py:193-231` (dom0-only `/var/run/qubes/qmemman.sock`).
- Checked (`refresh_meminfo:386-396`): Passes raw XenStore `bytes` `untrusted_meminfo_key` directly to `algo.refresh_meminfo_for_domain` (`algo.py:39-44`), which uses `bytes.isdigit()` (ASCII digits `0x30-0x39` only, rejecting whitespace/newlines/signs/non-ASCII) but imposes no length or numeric ceiling (Lead `Q43-D-0063-03`).
- Checked (log formatting): `refresh_meminfo:389` logs `untrusted_meminfo_key` using `{!r}` (escaped `repr` at DEBUG level), and no format string is guest-controlled.

## e. Command & option injection (Shell/C/Python)

- Checked (`systemstate.py:1-559`): Zero subprocess invocations, zero shell calls, zero `eval`/`exec`/`compile`, zero deserialization, zero environment-variable reads. Clean for this bug class.

## f. Policy, authorization & state machine

- Checked XenStore permissions (`qubesvm.py:2835-2845`, `libxl_create.c` verified via tracker): `/local/domain/<domid>/memory`, `memory/target`, `memory/static-max`, and `memory/hotplug-max` are dom0-owned `roperm` (guest read-only); only `/local/domain/<domid>/memory/meminfo` is guest-writable.
- Found (`maxmem` policy bypass): `do_balance:538-543` -> `mem_set:187-190` raises Xen `d->max_pages` above `dom.mem_max`, violating the per-qube `maxmem` resource isolation cap (Lead `Q43-D-0063-01`).
- Found (stuck-domain exclusion state machine broken):
  - `dom.slow_memset_react` (`systemstate.py:173,448,488`, `domainstate.py:43`) is NEVER checked anywhere in `algo.py` or `systemstate.py`; releasing 1 page (4 KiB) during the 0.5s wait makes `debug_stuck_balance:469` set `slow_memset_react = True` instead of `no_progress = True`, permanently bypassing donor exclusion (Lead `Q43-D-0063-02`).
  - `clear_outdated_error_markers:170-174` clears `no_progress` and `slow_memset_react` whenever `dom.mem_actual < algo.pref_mem(dom)`, allowing an excluded guest to clear its own `no_progress` flag immediately by inflating `memory/meminfo` (Lead `Q43-D-0063-02`).
  - `do_balloon:256` checks only exact equality `prev_mem == dom.mem_actual`, allowing a 4 KiB/0.1s trickling guest to evade `no_progress` and cause `do_balloon` to fail on `CHECK_DELTA` (Lead `Q43-D-0063-02`).
- Found (dead code, non-security): `inhibit_balloon_up:215` checks `dom.mem_actual + 200 * 1024 < dom.last_target`, which is mathematically always `False` because `refresh_mem_actual:134-137` sets `dom.mem_actual = max(dom.mem_current, dom.last_target)`. No security impact because `get_free_xen_mem` already subtracts `assigned_but_unused`.
- Found (dead code, non-security): `do_balloon_dom:340-345` recomputes `algo.pref_mem(dom)` every 10 iterations, but `QMemmanReqHandler.handle()` holds `GLOBAL_LOCK`, blocking `XSWatcher.meminfo_changed()` from updating `dom.mem_used` during the loop.
- Found (stale state on early exit): `do_balance:503,544` return before updating `/var/run/qubes/qmemman-avail-mem`, leaving `dvmtemplate.py:530` with stale available-memory data during stuck-balance loops (Lead `Q43-D-0063-02`).

## g. Network & firewall

- Checked (`systemstate.py:1-559`): No network interfaces, routing, `nftables`/`iptables`, DNS, or proxy logic in this chunk. Clean / not applicable.

## h. Error paths & resource exhaustion

- Found (`GLOBAL_LOCK` starvation & balancing DoS): `refresh_meminfo:386-396` has no per-domain rate limit or deduplication and runs `do_balance()` synchronously under `GLOBAL_LOCK`. Paired with `debug_stuck_balance` / `clear_outdated_error_markers` bypasses (Lead `Q43-D-0063-02`) and `is_balance_req_significant:410,430-431` returning `True` whenever `xenfree > 200 MiB` or `< 35 MiB` (Lead `Q43-D-0063-04`), a single guest can hold `GLOBAL_LOCK` nearly continuously in 0.5s sleep cycles or flood all domains with `mem_set()` hypercalls/XenStore writes.
- Found (dom0 syslog flooding at default `log-level = 30`): `debug_stuck_balance:470-487` logs `WARNING` on every stalled balance cycle, and `get_free_xen_mem:103-116` logs `ERROR` dumping the entire `self.dom_dict` whenever `xen_free < assigned_but_unused + XEN_FREE_MEM_MIN` (triggerable by a single default 4000 MiB guest via Lead `Q43-D-0063-01`).
- Found (persistent exception wedge): `OverflowError` on >=306-digit `meminfo` is caught by `qmemmand.py:136,166,236` while leaving `dom.mem_used` poisoned (Lead `Q43-D-0063-03`); `print_stats:443` eagerly triggers it before log-level filtering even for paused/`no_progress` domains.
- Found (unhandled `TypeError`/`KeyError` on pre-refresh path): `do_balloon_dom:298,312,324` crashes before `refresh_mem_actual:335` if `dom.mem_actual is None` (e.g., when another guest poisoned `do_balance`) or if `domid` is not yet in `dom_dict` (Lead `Q43-D-0063-06`).
- Checked (`actual_mem_ring` in `do_balloon_dom:364`): Unbounded list append per 0.1s iteration, but bounded in practice by the `CHECK_MB_S = 100 MiB/s` exit check (~40s / ~400 ints for a 4 GiB domain).
- Checked (`mem_set:187-192`): Broad `except Exception: pass` hides failed `xc.domain_setmaxmem`/`domain_set_target_mem` calls while still updating `dom.last_target` and writing XenStore `target`/`static-max` (compounds Lead `Q43-D-0063-05` on negative `val`).

## i. Historical QSB & duplicate check

- Checked `/srv/lanes/qubeswave/history.tsv` and `/srv/lanes/qubeswave/ref/tracker/`:
  - `ADV:06-LOW-DOS-qmemman-freeze-and-qubesdb-dom0-memory-exhaustion`: Previously reported the >=306-digit `meminfo` `OverflowError` DoS (Lead `Q43-D-0063-03`), still unfixed in both `r43` and `r44`.
  - `ref/tracker/proofs/QubesOS__qubes-core-admin__qmemman-balance-guards` (`EXP-U17/finding-06`): Tracker-only `[bug:low]` (not submitted upstream) covering the downward acceptor shrink and donor wait in `do_balance:517-544` and `mem_actual is None` in `clear_outdated_error_markers`/`print_stats`. Did not identify the upward `maxmem` cap bypass / permanent RAM theft via `XENMEM_populate_physmap` (Lead `Q43-D-0063-01`), the `MEM_OVERHEAD_FACTOR` guest-triggerable deficit (Lead `Q43-D-0063-01`), or the `do_balloon_dom:312,324,298` bugs (Lead `Q43-D-0063-06`).
  - `QubesOS/qubes-core-admin#1006` (withdrawn 16 Dec 2026) and `proofs/QubesOS__qubes-core-admin__1006-withdraw`: Addressed benign surplus-rebalance churn in `is_balance_req_significant` (`[perf:mid]`, related to Lead `Q43-D-0063-04`) and noted timeout target overshoot above `maxmem` only as a temporary correctness case for honest VMs, missing the adversarial permanent RAM retention attack (Lead `Q43-D-0063-01`).
  - `AUDIT:upstream-delta-2026-12-14`: Covered `r44`-only `save_mem`/`release_unclaimed_mem` bugs (not in `r43`).
  - Leads `Q43-D-0063-02`, `Q43-D-0063-05`, `Q43-D-0063-06`, and the security/adversarial aspects of `Q43-D-0063-01` and `Q43-D-0063-04` are new.
