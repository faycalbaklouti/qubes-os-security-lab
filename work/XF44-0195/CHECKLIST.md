# Bug-Class Checklist - X44-0195 (`xen/common/sched/credit2.c:1496-2909`, tree `r44`)

Scope: 23 functions covering preemption scoring and tickling (`is_preemptable`, `tickle_score`, `runq_tickle`), credit accounting and reset (`reset_credit`, `burn_credits`), utilization-cap budget management (`park_unit`, `unit_grab_budget`, `unit_return_budget`, `unpark_parked_units`, `do_replenish`, `replenish_domain_budget`), debug checks and unit lifecycle hooks (`csched2_unit_check`, `csched2_alloc_udata`, `csched2_unit_sleep`, `csched2_unit_wake`, `csched2_unit_yield`, `csched2_context_saved`), and CPU picking and cross-runqueue load balancing (`csched2_res_pick`, `consider`, `migrate`, `unit_is_migrateable`, `balance_load`, `csched2_unit_migrate`).

## a. Sizes, counts and indices from a guest: overflow, truncation, signedness, off-by-one, missing upper bound
- Checked every arithmetic operation, shift, subtraction, and loop bound across lines 1496-2909:
  - `is_preemptable()` (1503-1512): `now - svc->unit->state_entry_time > ratelimit - CSCHED2_RATELIMIT_TICKLE_TOLERANCE`. `ratelimit` comes from dom0-bounded `prv->ratelimit_us` (`[100, 500000]` us via `XEN_SYSCTL_SCHED_RATELIMIT_MIN/MAX`, or 0); guarded by `if ( ratelimit <= CSCHED2_RATELIMIT_TICKLE_TOLERANCE ) return true;`.
  - `tickle_score()` (1528-1582): `score = new->credit - cur->credit` where both `int` credits are bounded in `[CSCHED2_CREDIT_MIN, CSCHED2_CREDIT_INIT + CSCHED2_CARRYOVER_MAX + CSCHED2_MIGRATE_COMPENSATION]` (`[-10ms, +10.55ms]`); promoted to `s_time_t` (`int64_t`) after subtraction (exact 32-bit difference is at most ~20.55e6 < 2^31), plus up to `2 * CSCHED2_CREDIT_INIT` (20e6). No overflow.
  - `runq_tickle()` (1601-1778): `ipid` initialized to `-1`; every `goto tickle` sets `ipid` to `cpu` or `i < nr_cpu_ids` (from `cpumask_test_or_cycle()` or `for_each_cpu()`), and line 1751 returns early if `ipid == -1`.
  - `reset_credit()` (1783-1863): `reset` is `10ms` or `20ms` (`CSCHED2_CREDIT_INIT` or `2 * CSCHED2_CREDIT_INIT`). `svc->credit` is bounded in `[-10ms, +10.55ms]`, so `svc->credit += reset` cannot overflow `int` and is clamped to `CSCHED2_CREDIT_INIT + CSCHED2_CARRYOVER_MAX` (10.5ms).
  - `burn_credits()` (1865-1913): `delta = now - svc->start_time`; non-positive deltas exit at lines 1880-1887. `t2c_update()` clamps `svc->credit >= CSCHED2_CREDIT_MIN`; `svc->budget` is 64-bit `s_time_t`.
  - `unit_grab_budget()` (1948-1992), `unit_return_budget()` (1995-2033), `do_replenish()` (2083-2087), `replenish_domain_budget()` (2089-2154): 64-bit `s_time_t` budget arithmetic; `opt_cap_period` is validated in `csched2_global_init()` (`CSCHED2_BDGT_REPL_PERIOD >= CSCHED2_MIN_TIMER`, line 4165), so `do_replenish()` strictly advances `sdom->next_repl`.
  - `consider()` (2582-2613) and `balance_load()` (2701-2883): `s_time_t` load calculations stay well within signed 64-bit bounds for realistic vCPU counts (see comment at lines 359-385). `1ULL << (prv->load_precision_shift + opt_underload/overload_balance_tolerance)` uses boot-only parameters (`18 + 0 = 18`, `18 - 3 = 15` by default).
- Leads produced: none.

## b. Guest-controlled array indices without `array_index_nospec()` or `evaluate_nospec()`
- Checked all array/per-CPU indexing in lines 1496-2909: `c2rqd(cpu)`, `curr_on_cpu(cpu)`, `cpumask_scratch_cpu(cpu)`, `get_sched_res(cpu)`. Every CPU index is derived from hypervisor-owned `unit->res->master_cpu` (`sched_unit_master()`), `rqd->active`/`rqd->idle`/`rqd->smt_idle`, or `cpupool_domain_master_cpumask()`. No guest-supplied index reaches any function in this chunk.
- Leads produced: none.

## c. Guest memory read twice (double fetch), or unchecked `copy_from_guest` / `copy_to_guest` / `guest_handle_okay`
- Grepped lines 1496-2909 for `copy_from_guest`, `copy_to_guest`, `__copy_*`, and `guest_handle`. None exist in this chunk; credit2 operates solely on Xen heap and per-CPU structures.
- Leads produced: none.

## d. Locking: missing lock, wrong order, lock dropped while state reused, RCU, races with vCPU/domain teardown, use after free
- Checked lock hierarchy (`prv->lock` -> `rqd->lock` -> `sdom->budget_lock`; trylock between distinct `rqd->lock`s or `prv->lock` when an `rqd->lock` is held) and object lifetimes across all 23 functions:
  - `is_preemptable()`, `tickle_score()`, `runq_tickle()`, `reset_credit()`, `burn_credits()`, `csched2_unit_sleep()`, `csched2_unit_wake()`, `csched2_unit_yield()`: all execute with the unit's `rqd->lock` held; `cpumask_scratch_cpu(cpu)` is protected by `rqd->lock` (with `cpu` in `rqd->active`).
  - `park_unit()`, `unit_grab_budget()`, `unit_return_budget()`: acquire `sdom->budget_lock` inside `rqd->lock`, respecting lock order.
  - `unpark_parked_units()` (2036-2081) and `csched2_context_saved()` (2311-2349): splice `sdom->parked_units` onto a private stack `LIST_HEAD` under `budget_lock`, release locks, and acquire per-unit `unit_schedule_lock_irqsave` in `unpark_parked_units()`. Checked teardown interaction: `csched2_unit_remove()` (3259-3277) does not unlink `svc->parked_elem` or clear `_VPF_parked`, and `csched2_dom_cntl(cap=0)` calls `stop_timer()` (3079) without preventing an already-running `replenish_domain_budget()` from re-arming `sdom->repl_timer` at line 2153. Both are dom0-only (CPU caps are dom0 `XEN_DOMCTL_scheduler_op` and unused by Qubes defaults) and noted as non-security dom0-only issues in `FINDINGS.md`.
  - `csched2_res_pick()` (2353-2570), `migrate()` (2616-2681), and `balance_load()` (2701-2883):
    1. **`balance_load()` lines 2755-2810** drops `read_unlock(&prv->lock)` at line 2755, then dereferences `st.orqd` (which is still the **last-iterated** `rqd` from the `rql` loop, not `max_delta_rqd`!) without holding either `prv->lock` or `st.orqd->lock` (lines 2765-2777), and then assigns `st.orqd = max_delta_rqd` and executes `spin_trylock(&st.orqd->lock)` (lines 2804-2805) and `if ( unlikely(st.orqd->id < 0) )` (line 2809). Meanwhile `csched2_free_pdata()` (4136-4144) frees `rqd` immediately with `xfree(rqd)` (no RCU grace period, and never sets `rqd->id = -1`) once `prv->lock` write lock is released.
    2. **`migrate()` line 2642 / `csched2_res_pick()` line 2403**: `migrate()` stores a raw `struct csched2_runqueue_data *trqd` in `svc->migrate_rqd`, and `csched2_res_pick()` later dereferences `svc->migrate_rqd->id < 0` and `&svc->migrate_rqd->active` (lines 2403-2422) without checking whether `svc->migrate_rqd` is still in `prv->rql` or freed by `csched2_free_pdata()`.
    - Both UAF races require concurrent dom0 CPU offlining or cpupool CPU unassignment that empties a runqueue (`rqd->refcnt == 0`).
- Leads produced: `X44-0195-02`.

## e. Reference counts: `get_page`/`put_page`, `get_domain`/`put_domain`, `rcu_lock_domain_by_id`, grant map counts
- Checked all 23 functions: none acquire or release page, domain, or grant references (`sched_res_rculock` is held by callers in `sched/core.c`). `rqd->refcnt` is managed only outside this chunk (`cpu_add_to_runqueue` and `csched2_free_pdata`), though `balance_load()` and `migrate()`/`csched2_res_pick()` retain raw `rqd` pointers without holding a reference or `prv->lock` (covered in item d and `X44-0195-02`).
- Leads produced: `X44-0195-02` (raw `rqd` pointer without reference/RCU lifetime).

## f. Error paths that leave state half-updated
- Checked every error/fallback path in lines 1496-2909:
  - `csched2_alloc_udata()` (2189-2190): returns `NULL` immediately on `xzalloc` failure; no leaked state.
  - `csched2_res_pick()` (2382-2392): on `read_trylock(&prv->lock)` failure, clears `__CSFLAG_runq_migrate_request` and falls back to `get_fallback_cpu(svc)`.
  - `csched2_res_pick()` (2497-2547): **defect** — when `has_soft && min_s_rqd` is true (2497-2518), `cpumask_scratch_cpu(cpu)` is narrowed to `min_s_rqd->active & unit->cpu_soft_affinity & hard_affinity & online`, **without** updating `min_rqd = min_s_rqd` (or `min_avgload = min_s_avgload`). Lines 2545-2546 then read `min_rqd->pick_bias` from the wrong runqueue (`min_rqd`) and overwrite `min_rqd->pick_bias = new_cpu` with a CPU belonging to `min_s_rqd` (not `min_rqd`), corrupting `min_rqd->pick_bias` (which `cpu_runqueue_match()` at line 869 uses as the topology representative of `min_rqd`, and which `csched2_deinit_pdata()` at line 4107 only resets if `rqd->pick_bias == cpu`).
  - `migrate()` (2648-2680) and `csched2_unit_migrate()` (2885-2909): **defect** — `migrate()` calls `sched_set_res()` directly to a CPU chosen by `cpumask_cycle(trqd->pick_bias, ...)` (lines 2664-2667) without updating `per_cpu(sched_urgent_count)` when called from `balance_load()` on a `SCHEDOP_poll`-blocked unit, and when called from `sched_unit_move_locked()` -> `csched2_unit_migrate()`, `migrate()` ignores `new_cpu` (which `csched2_res_pick()` already wrote into `trqd->pick_bias`), placing `unit` on the next CPU instead of the one where `sched_unit_move_locked()` incremented `sched_urgent_count`. (Already tracked as `X44-0021-02` and `V-003-01` in `XV-003`.)
  - `balance_load()` (2759-2798): **defect** — computes `load_max`, `cpus_max`, and trace `orq_id` using stale `st.orqd` (last list entry) rather than `max_delta_rqd` (which is only assigned to `st.orqd` at line 2804).
- Leads produced: `X44-0195-01`, `X44-0195-02`, `X44-0195-03`.

## g. Hypercall continuations and preemption: guest-controlled counters, progress, unbounded work without preemption
- No hypercall continuations live in this chunk (`credit2` functions run in scheduler/softirq/spinlock context with IRQs disabled).
- Checked loop bounds:
  - `runq_tickle()` (1649, 1735): loops over 2 affinity balance steps and `<= nr_cpu_ids` CPUs in `rqd->active` (at most `opt_max_cpus_runqueue = 16` CPUs by default).
  - `reset_credit()` (1807): iterates `rqd->svc` (bounded by total dom0-created vCPUs in the runqueue).
  - `unpark_parked_units()` (2041): iterates parked units of one domain (bounded by `sdom->nr_units`).
  - `replenish_domain_budget()` (2123-2125): `do { do_replenish(sdom); } while ( sdom->next_repl <= now );` — advances by `CSCHED2_BDGT_REPL_PERIOD` (10ms default); only runs on capped domains and loops once per missed 10ms period.
  - `csched2_res_pick()` (2440): iterates `prv->rql` (bounded by number of active runqueues `<= nr_cpu_ids`).
  - `balance_load()` (2834-2871): `O(n^2)` nested loop (`FIXME: O(n^2)!`) over `st.lrqd->svc` x `st.orqd->svc` under both runqueue spinlocks with IRQs disabled. The number of units `n` is controlled by dom0 (qube and vCPU creation), not untrusted guests, so a guest cannot grow `n`, though guests can trigger credit resets (`reset_credit` -> `balance_load`) at ~10ms epochs on multi-runqueue hosts.
- Leads produced: none.

## h. Checks that exist only as `ASSERT()`, and `BUG()`, `BUG_ON()`, `domain_crash()`, or `panic()` paths a guest can reach
- Audited every `ASSERT()` and `BUG_ON()` in lines 1496-2909 (all 28 occurrences):
  - `BUG_ON(ipid == -1)` in `runq_tickle()` (1760): unreachable because every `goto tickle` assigns `ipid` to a valid CPU (`cpu` or `i < nr_cpu_ids`), and the fallthrough returns early at line 1751 when `ipid == -1`.
  - `BUG_ON(...)` in `csched2_unit_check()` (2163-2172): compiled out in release builds (`#ifndef NDEBUG`, `CONFIG_DEBUG` is not set).
  - `BUG_ON(new_cpu >= nr_cpu_ids)` in `csched2_res_pick()` (2547): evaluated after `cpumask_scratch_cpu(cpu)` is intersected with `&min_s_rqd->active` (line 2517) or `&min_rqd->active` (line 2531). Both branches are only entered if the loop proved the corresponding intersection is non-empty while holding `prv->lock` read lock (preventing `rqd->active` modifications) and the unit's schedule lock (preventing `unit->cpu_hard_affinity`/`cpu_soft_affinity` modifications). Therefore `cpumask_scratch_cpu(cpu)` is non-empty, and `cpumask_cycle()` wraps via `cpumask_first()` even when `min_rqd->pick_bias` is from another runqueue — **however**, because `min_rqd->pick_bias` is corrupted to a CPU in `min_s_rqd` (`X44-0195-01`), if that CPU is later offlined by dom0 without `min_rqd` knowing (because `csched2_deinit_pdata()` checks `rqd->pick_bias == cpu` on `min_s_rqd`, not `min_rqd`), a subsequent `cpu_add_to_runqueue()` -> `cpu_runqueue_match()` hits `BUG_ON(cpu_to_socket(peer_cpu) == XEN_INVALID_SOCKET_ID)` (line 871) when adding a CPU.
  - All `ASSERT(...)` lines (1509, 1611, 1643, 1740, 1757, 1803, 1816, 1817, 1859, 1870, 1874, 1923, 1953, 2000, 2001, 2060, 2061, 2201, 2210, 2230, 2239, 2254, 2256, 2288, 2318, 2338, 2362, 2380, 2668, 2717, 2892, 2893): compiled out in release builds; checked each invariant against callers and noted the `svc->migrate_rqd` and `st.orqd` lifetime gaps in `X44-0195-02`.
- Leads produced: `X44-0195-01`.

## i. Data copied to a guest that wasn't fully initialised (padding, partial structures)
- Checked all stack structures in lines 1496-2909: the only structs copied out are trace records (`trace_time()` at lines 1568, 1626, 1770, 1855, 1911, 2566, 2636, 2781, 2825). `CONFIG_TRACEBUFFER` is disabled in Qubes (`# CONFIG_TRACEBUFFER is not set`), trace buffers are dom0-only (`XSM_PRIV`), and all structs use designated initializers (`= { ... }`) which zero padding fields (and commit `2992f4dcd5` removed tail padding). No data is copied to guests.
- Leads produced: none.

## j. 32-bit compat translation; differences between PV, HVM and PVH paths; state of other vCPUs
- No compat translation exists in this chunk (`credit2` is domain-type-agnostic, operating on `struct sched_unit`).
- PV stub domains, HVM qubes, and PVH qubes all execute the same `credit2` paths; PV/HVM/PVH guests can all call `SCHEDOP_yield` (`csched2_unit_yield`) and `SCHEDOP_poll` (relevant to `X44-0195-03`).
- Checked multi-vCPU state interactions: `csched2_unit_sleep()`, `csched2_unit_wake()`, `csched2_context_saved()`, and `migrate()` synchronize on the unit's `rqd->lock` (`unit_schedule_lock*`).
- Leads produced: `X44-0195-03` (cross-runqueue migration of `SCHEDOP_poll`-blocked vCPUs).

## k. XSM: privileged operation reachable by a stub domain or driver domain without the right `xsm_*` check
- No hypercall handlers or `xsm_*` checks exist in lines 1496-2909. Entry points into this chunk are scheduler ops (`sched_credit2_def`), reached either from normal guest scheduling/hypercalls (`SCHEDOP_yield`, `SCHEDOP_block`, `SCHEDOP_poll`, event channels, timers) or from dom0-only `XEN_DOMCTL_scheduler_op` / `XEN_DOMCTL_vcpuaffinity` / `XEN_SYSCTL_cpupool_op` (all gated by `XSM_PRIV` in `xen/include/xsm/dummy.h`). Verified that neither stub domains nor driver domains can invoke `csched2_dom_cntl`, set soft/hard affinities, create cpupools, or offline CPUs.
- Leads produced: none.

## l. Chunk's own XSA history: check for recurrence of the same bug class
- `xsa-history.tsv` records **no XSAs** touching `xen/common/sched/credit2.c`.
- Checked XSAs touching sibling `xen/common/sched/core.c` and `xen/common/sched/private.h` (`XSA-9`, `XSA-221`, `XSA-342`, `XSA-343`, `XSA-453`, `XSA-492`, `XSA-499`):
  - `XSA-342`/`XSA-343`/`XSA-453`: scheduler locking / resource switching races (`sched_res_rculock`, lock retry on resource change). Checked `csched2_res_pick()`, `balance_load()`, `migrate()`, and `unpark_parked_units()`: lock acquisition uses `unit_schedule_lock*` / `spin_trylock` correctly, **except** `balance_load()` and `migrate()`/`csched2_res_pick()` drop `prv->lock` while holding raw `csched2_runqueue_data *` pointers that `csched2_free_pdata()` frees synchronously (`X44-0195-02`).
  - `XSA-492`/`XSA-499`: scheduler/vCPU state consistency and core-scheduling issues. Checked `CSFLAG_scheduled`, `CSFLAG_delayed_runq_add`, `CSFLAG_runq_migrate_request`, and `_VPF_parked` transitions across `csched2_unit_sleep`, `csched2_unit_wake`, `csched2_context_saved`, `park_unit`, and `unpark_parked_units`.
- Leads produced: `X44-0195-02`.
