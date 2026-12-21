# Bug-Class Checklist: X44-0196 (`xen/common/sched/credit2.c:2910-4272`)

Tree: `r44` (Xen 4.22.0 + Qubes `main` patch queue). Scope: 23 functions across lines 2910-4272, plus `sched_credit2_def` (4233-4272).

## a. Sizes, counts, and indices from a guest
- Checked `csched2_dom_cntl` (`credit2.c:2912-3115`): `op->u.credit2.weight` (`uint16_t`, nonzero check at 2945) and `op->u.credit2.cap` (`uint16_t`, upper bound `op->u.credit2.cap > 100 * sdom->nr_units` at 2974). `sdom->nr_units` is `uint16_t` bounded by domain vCPU count (`MAX_VIRT_CPUS`), so `100 * sdom->nr_units` fits in signed `int`. When `cap != 0`, `cap <= 100 * sdom->nr_units` implies `sdom->nr_units >= 1`, guarding the division `sdom->tot_budget / sdom->nr_units` at 3001. `CSCHED2_BDGT_REPL_PERIOD * op->u.credit2.cap` (2982) uses 64-bit `s_time_t` (`MILLISECS(1)`). Path is dom0-only (`XSM_PRIV`).
- Checked `csched2_sys_cntl` (`credit2.c:3134-3164`): `params->ratelimit_us` checked against `[XEN_SYSCTL_SCHED_RATELIMIT_MIN, XEN_SYSCTL_SCHED_RATELIMIT_MAX]` or `0` at 3144-3146. Path is dom0-only (`XSM_PRIV`).
- Checked `csched2_unit_insert` (3243) and `csched2_unit_remove` (3276): `sdom->nr_units++` / `nr_units--` on `uint16_t`, paired per unit creation/removal (bounded by `d->max_vcpus`).
- Checked `csched2_runtime` (`credit2.c:3281-3378`): `rt_credit` (`int`) is the difference of bounded credits in `[CSCHED2_CREDIT_MIN (-10ms), CSCHED2_CREDIT_INIT + CSCHED2_CARRYOVER_MAX (+10.5ms)]`; `c2t()` (`credit2.c:830-834`) multiplies `s_time_t credit * svc->weight` (bounded <= `~6.9e11` ns in `int64_t`) and divides by `rqd->max_weight >= svc->weight >= 1`; output is clamped to `[min_time, CSCHED2_MAX_TIMER]` at 3366-3375.
- Checked `runq_candidate` (`credit2.c:3384-3576`): `svc->tickled_cpu` checked `!= -1` before `cpumask_test_cpu` at 3508-3509 (only assigned `-1` or valid host pCPU `< nr_cpu_ids`); `snext->credit + CSCHED2_MIGRATE_RESIST` at 3520 promotes to 64-bit `s_time_t`. Observed edge case: when `snext` is idle (`CSCHED2_IDLE_CREDIT = -10ms - 1`) and a runnable unit from another CPU has `credit` in `[-10ms, -9.5ms)`, `snext->credit + CSCHED2_MIGRATE_RESIST > svc->credit` can skip picking it on the idle CPU until its home CPU schedules or credits reset (bounded scheduling delay, no memory or crash issue).
- Checked `csched2_schedule` (`credit2.c:3582-3779`): `snext->credit += CSCHED2_MIGRATE_COMPENSATION` (+50 us at 3739) cannot overflow `int`.
- Checked `csched2_global_init` (`credit2.c:4149-4173`): lower-bound checks on trusted Xen command-line options (`opt_load_precision_shift`, `opt_load_window_shift`, `CSCHED2_BDGT_REPL_PERIOD`).
- Leads: none.

## b. Guest-controlled array indices without `array_index_nospec()` / `evaluate_nospec()`
- Checked every array and cpumask index in `credit2.c:2910-4272`: `opt_runqueue_str[opt_runqueue]` (4192, boot parameter enum only), `cpumask_test_cpu` / `get_sched_res` / `per_cpu` indexed by `cpu`, `sched_cpu`, `rcpu`, `j`, or `svc->tickled_cpu` (all hypervisor physical CPU IDs). No guest-supplied array indices exist in this chunk.
- Leads: none.

## c. Guest memory double-fetch, `copy_from_guest` / `copy_to_guest` / `__copy_*` / `guest_handle_okay`
- Checked all 23 functions for guest handle accesses. None perform guest memory copies directly. `do_domctl` (`xen/common/domctl.c:322`) and `do_sysctl` (`xen/common/sysctl.c:38`) perform a single `copy_from_guest` into a stack copy before XSM enforcement and pass kernel pointers to `csched2_dom_cntl` and `csched2_sys_cntl`.
- Leads: none.

## d. Locking, RCU, races with vCPU/domain teardown, use-after-free
- Checked lock ordering (`prv->lock` -> `rqd->lock` (`unit_schedule_lock`) -> `sdom->budget_lock`) and object lifetime across all 23 functions:
  - `csched2_unit_remove` (`credit2.c:3259-3277`), `csched2_free_udata` (`3251-3256`), and `csched2_free_domdata` (`3200-3217`): `csched2_unit_remove` calls `runq_deassign(unit)` under `unit_schedule_lock_irq` but never takes `sdom->budget_lock`, never removes `svc->parked_elem` from `sdom->parked_units`, never clears `_VPF_parked` on the unit's vCPUs, and does not synchronize with `sdom->repl_timer` (`replenish_domain_budget` -> `unpark_parked_units`). Meanwhile `csched2_free_domdata` only calls `kill_timer(&sdom->repl_timer)` at line 3209 after `complete_domain_destroy` (`xen/common/domain.c:1504-1514`) or `sched_move_domain_cleanup` (`xen/common/sched/core.c:676-682`) has already freed `svc` and `unit`. Produced **X44-0196-01**.
  - Checked `csched2_dom_cntl` (`credit2.c:3075-3105`, dom0-only): disabling a cap calls `stop_timer(&sdom->repl_timer)` (3079) rather than `kill_timer`, so a concurrently executing `replenish_domain_budget` on another pCPU can re-arm `repl_timer` at line 2153 after `sdom->cap = 0`, breaking the lockless timer-off assumption at lines 3012-3020 if a cap is later re-enabled.
  - Checked `csched2_free_pdata` (`credit2.c:4120-4146`, boot/hotplug/dom0-cpupool-only): frees last-referenced `rqd` with `xfree(rqd)` immediately after `write_unlock_irqrestore(&prv->lock, flags)`, while `balance_load` (outside this chunk, X44-0195, lines 2755-2805) drops `prv->lock` before `spin_trylock(&st.orqd->lock)`.
  - Checked `csched2_schedule` (`3582-3779`), `runq_candidate` (`3384-3576`), and `csched2_runtime` (`3281-3378`): all execute under `rqd->lock` with interrupts disabled; per-CPU `cpumask_scratch` is safe with IRQs disabled; `runq_candidate` uses `list_for_each_safe` around `unit_grab_budget`/`park_unit`; `csched2_schedule` sets `__CSFLAG_scheduled` (3690) before `balance_load` (3723) so `snext` is not migrated out from under it.
  - Checked `csched2_dump` (`3836-3928`), `csched2_switch_sched` (`4040-4054`), `csched2_deinit_pdata` (`4068-4114`), `csched2_alloc_domdata` (`3190-3194`), `csched2_sys_cntl` (`3149-3155`): all follow the credit2 lock hierarchy.
- Leads: `X44-0196-01`.

## e. Reference counts
- Checked all 23 functions for page, domain, RCU domain, and grant reference counts: none are manipulated in this chunk.
- Checked `rqd->refcnt` in `csched2_free_pdata` (`credit2.c:4133-4141`): decremented under `write_lock_irqsave(&prv->lock, flags)`, unlinking `rqd->rql` and freeing `rqd` only when `refcnt` drops to 0 (paired with `cpu_add_to_runqueue` in `csched2_alloc_pdata`).
- Leads: none.

## f. Error paths that leave state half-updated
- Checked allocation and validation error paths in `csched2_alloc_domdata` (3175, returns `ERR_PTR(-ENOMEM)` before adding to `prv->sdom`), `csched2_alloc_pdata` (3944-3948, frees `spc` on `IS_ERR(rqd)`), and `csched2_init` (4205, returns `-ENOMEM` before assigning `ops->sched_data`).
- Checked `csched2_dom_cntl` (`credit2.c:2945-2979`, dom0-only): if `XEN_DOMCTL_SCHEDOP_putinfo` specifies both a nonzero `weight` and an out-of-range `cap > 100 * sdom->nr_units`, weight updates are committed to `sdom->weight`, `svc->weight`, and `rqd->max_weight` before returning `-EINVAL` at line 2976.
- Leads: none.

## g. Hypercall continuations and preemption
- Checked all 23 functions for continuation state and unbounded loops. None implement hypercall continuations.
- `runq_candidate` (3471) scans `rqd->runq` bounded by runnable units assigned to that runqueue; `csched2_dom_cntl` and `csched2_dump` loops are dom0-only (`XSM_PRIV`).
- Leads: none.

## h. `ASSERT()`, `BUG()`, `BUG_ON()`, `domain_crash()`, `panic()`
- `CONFIG_DEBUG` is disabled in Qubes `r44` (`xen/.config`), so all `ASSERT()` statements are compiled out. Checked all `ASSERT()` sites (lines 2959, 3044, 3065, 3226, 3227, 3264, 3265, 3573, 3603, 3686, 3687, 3965, 3996, 4009-4012, 4029, 4039, 4052, 4078, 4079, 4098, 4133, 4134, 4218): none substitute for guest input validation.
- Checked all `BUG_ON()` sites (active in release builds):
  - `csched2_schedule` 3598 (`!cpumask_test_cpu(sched_cpu, &prv->initialized)`), 3601 (`!cpumask_test_cpu(sched_cpu, &rqd->active)`), 3605 (`!is_idle_unit(currunit) && scurr->rqd != rqd`): governed by pCPU setup/teardown and locked runqueue assignment/migration; not reachable via guest actions.
  - `csched2_alloc_pdata` 3937, `init_cpu_runqueue` 3972, `csched2_deinit_pdata` 4104: boot, CPU hotplug, and dom0 cpupool ops only.
- No `domain_crash()` or `panic()` calls exist in this chunk.
- Leads: none.

## i. Uninitialized data copied to a guest
- Checked `csched2_dom_cntl` (`XEN_DOMCTL_SCHEDOP_getinfo`, 2936-2941) and `csched2_sys_cntl` (`XEN_SYSCTL_SCHEDOP_getinfo`, 3158-3160): both modify fields in a caller-copied struct (`copy_from_guest` initialized all bytes including padding in `do_domctl`/`do_sysctl`), and both are dom0-only (`XSM_PRIV`). No other function in the chunk returns data to a guest.
- Leads: none.

## j. 32-bit compat translation, PV/HVM/PVH differences, state of other vCPUs
- No 32-bit compat translation paths exist in this chunk (`CONFIG_PV32` is also off in Qubes).
- PV, HVM, PVH, stubdom, and driver domains are scheduled identically via `struct sched_unit`. `csched2_schedule` uses `sched_cpu = sched_get_resource_cpu(cur_cpu)` for scheduling granularity (`CONFIG_HAS_SCHED_GRANULARITY=y`).
- Checked cross-vCPU and cross-pCPU timer interaction: `sdom->repl_timer` is initialized on `cpumask_any(cpupool_domain_master_cpumask(dom))` (`csched2_alloc_domdata`, 3185-3186) and unparks all domain units on `sdom->parked_units` across pCPUs without synchronizing against `csched2_unit_remove` / `csched2_free_udata`. Produced **X44-0196-01**.
- Leads: `X44-0196-01`.

## k. XSM checks
- `CONFIG_XSM` is disabled in Qubes `r44` (`xen/.config`), so `xen/include/xsm/dummy.h` applies.
- Checked callers of privileged paths reaching this chunk:
  - `do_domctl` (`xen/common/domctl.c:550`): calls `xsm_domctl(XSM_PRIV, d, op)` -> `is_control_domain(current->domain)` (`xen/include/xsm/dummy.h:98`) before `XEN_DOMCTL_scheduler_op`, `XEN_DOMCTL_setvcpuaffinity`, `XEN_DOMCTL_createdomain`, and `XEN_DOMCTL_max_vcpus`. Stub domains (`XSM_DM_PRIV`) and driver domains are denied.
  - `do_sysctl` (`xen/common/sysctl.c:45`): calls `xsm_sysctl(XSM_PRIV, op)` -> `is_control_domain(current->domain)` before `XEN_SYSCTL_scheduler_op`, `XEN_SYSCTL_debug_keys`, and `XEN_SYSCTL_cpupool_op`.
  - `do_sched_op(SCHEDOP_pin_override)` (`xen/common/sched/core.c:2016`): checks `is_hardware_domain(current->domain)`.
  - `do_sched_op(SCHEDOP_yield/block/poll/shutdown)`: self-targeted guest operations, no privilege bypass.
- Leads: none.

## l. XSA history of this chunk and subsystem
- `xsa-history.tsv` lists no XSAs directly touching `xen/common/sched/credit2.c`.
- Reviewed the broader `xen/common/sched/` XSA history from `xsa-history.tsv` (`core.c`: XSA-9, XSA-221, XSA-342, XSA-343, XSA-453, XSA-492, XSA-499; `private.h`: XSA-453; `cpupool.c`: XSA-9), covering cpupool/scheduler teardown races and unit/vCPU lifetime mismatches. Checked `credit2.c:2910-4272` for the same bug class, confirming the unit-removal vs replenishment-timer UAF in `csched2_unit_remove`. Produced **X44-0196-01**.
- Leads: `X44-0196-01`.
