# Findings for X44-0296 (`xen/common/sched/rt.c:1-1395`)

All 44 functions in chunk X44-0296 remain class `D0` under Qubes OS defaults (see `CLASS.md`). No attacker-reachable security leads were found. Three `code-note` leads are reported below for clear memory-safety defects reachable by dom0 when RTDS is configured.

## LEAD X44-0296-01 | xen/common/sched/rt.c:768 | code-note: NULL cpupool dereference in move_repl_timer() on pCPU removal and wrong or NULL cpupool on S3 resume

- Kind: `code-note` (not security; D0-only).
- Function: `move_repl_timer()` (`xen/common/sched/rt.c:766-785`), called from `rt_deinit_pdata()` (`rt.c:796`) and `rt_move_timers()` (`rt.c:814`).
- Call paths:
  1. pCPU removal from an RTDS cpupool: `do_sysctl()` (`xen/common/sysctl.c:44`, gated by `xsm_sysctl(XSM_PRIV, op)`) -> `cpupool_do_sysctl()` (`xen/common/sched/cpupool.c:892`, `XEN_SYSCTL_CPUPOOL_OP_RMCPU`) -> `cpupool_unassign_cpu()` -> `cpupool_unassign_cpu_helper()` -> `cpupool_unassign_cpu_finish()` -> `schedule_cpu_rm()` (`xen/common/sched/core.c:3316-3398`) -> sets `sr->cpupool = NULL` (`core.c:3383`), unlocks `old_lock` (`core.c:3389`), calls `sched_deinit_pdata(data->old_ops, data->ppriv_old, cpu)` (`core.c:3391`) -> `rt_deinit_pdata()` (`rt.c:788-799`) -> `move_repl_timer(prv, cpu)` (`rt.c:796`).
  2. Host S3 resume: `cpu_callback()` (`xen/common/sched/cpupool.c:1050`) -> `sched_migrate_timers()` (`xen/common/sched/core.c:1336`) -> `sched_move_timers()` -> `rt_move_timers()` (`rt.c:802-817`) -> `move_repl_timer(prv, old_cpu)` (`rt.c:814`).
- Defect in plain code terms:
  ```c
  static void move_repl_timer(struct rt_private *prv, unsigned int old_cpu)
  {
      cpumask_t *online = get_sched_res(old_cpu)->cpupool->res_valid;
      unsigned int new_cpu = cpumask_cycle(old_cpu, online);
  ```
  In path 1, `schedule_cpu_rm()` clears `sr->cpupool = NULL` at `core.c:3383` before calling `sched_deinit_pdata()` at `core.c:3391`. When the pCPU being removed owns `prv->repl_timer` (`prv->repl_timer.cpu == cpu`), `rt_deinit_pdata()` calls `move_repl_timer(prv, cpu)`, which unconditionally dereferences `get_sched_res(old_cpu)->cpupool->res_valid` through a NULL `cpupool` pointer and crashes the hypervisor.
  In path 2, `rt_move_timers()` calls `move_repl_timer(prv, old_cpu)` specifically when `!cpumask_test_cpu(old_cpu, sr->cpupool->res_valid)` (for example, after CPU offlining during S3 suspend migrated the timer to CPU 0 in `cpupool0` or to a free CPU). Dereferencing `get_sched_res(old_cpu)->cpupool->res_valid` either dereferences NULL (if `old_cpu` has no cpupool) or reads the `res_valid` mask of a different cpupool (migrating the RTDS timer onto a non-RTDS pCPU).
- Preconditions and Qubes defaults:
  - `CONFIG_SCHED_RTDS=y` (enabled in Qubes `xen/.config:91`), `CONFIG_SCHED_DEFAULT="credit2"` (`xen/.config:98`; `CONFIG_SCHED_RTDS_DEFAULT` is not set).
  - XSM is off (dummy policy in `xen/include/xsm/dummy.h:177-182`; `XSM_PRIV` requires `is_control_domain(current->domain)`).
  - Qubes OS does not boot with `sched=rtds` and does not create RTDS cpupools. Reaching this code requires dom0 to create an RTDS cpupool via `XEN_SYSCTL_cpupool_op`, assign a pCPU, and remove the pCPU owning `repl_timer` (or suspend/resume the host).
- Duplicate search:
  - Newest upstream tree (`/srv/qubes-lab/repos/xen`, HEAD `04584da792`): **already fixed post-4.22.0** by commit `f294e3abe4` ("xen/sched: rt: fix NULL cpupool dereference in move_repl_timer()", 2026-07-21), which passes `const struct scheduler *ops` and reads `ops->cpupool->res_valid`. Also backported to `stable-4.22` as `75c4992c38` (2026-08-24), recorded in tracker `proofs/QubesOS__qubes-vmm-xen__rdevel-4.22.0-xsa-gap/stable-4.22-comparison-2026-12-15/stable-4.22-detail.txt`.
  - Still unfixed in `r44` (`RELEASE-4.22.0`, 4.22.0-1) and `r43` (`RELEASE-4.19.6`, 4.19.6-9, `rt.c:763`).
  - `xsa-history.tsv`: no XSA entries for `xen/common/sched/rt.c`.
- Variants checked (`xenidx.py similar r44:xen/common/sched/rt.c:move_repl_timer`):
  - `csched_move_timers()` (`xen/common/sched/credit.c:626`): uses `sr->cpupool` / `prv->cpus`, not `get_sched_res(old_cpu)->cpupool`.
  - `rt_deinit_pdata()` (`rt.c:788`) and `rt_move_timers()` (`rt.c:802`): both call sites are fixed by `f294e3abe4`.
- Ratings:
  - `defect: high` - deterministic NULL pointer dereference crashing Xen whenever dom0 removes the timer-owning pCPU from an RTDS cpupool.
  - `trigger under Qubes defaults: low` - unreachable under Qubes defaults (`CONFIG_SCHED_DEFAULT="credit2"`, XSM `XSM_PRIV` restricts cpupool creation to dom0).

## LEAD X44-0296-02 | xen/common/sched/rt.c:1217 | code-note: unlocked cross-cpupool data race on cpumask_scratch_cpu(smp_processor_id()) in runq_tickle()

- Kind: `code-note` (not security under Qubes defaults; D0-only because RTDS is non-default and requires dom0 cpupool setup).
- Function: `runq_tickle()` (`xen/common/sched/rt.c:1210-1278`), called from `rt_unit_wake()` (`rt.c:1349`), `rt_context_saved()` (`rt.c:1371`), and `repl_timer_handler()` (`rt.c:1595,1599`).
- Call path:
  - Any domain or dom0 running on pCPU `C` in another cpupool (for example `cpupool0` running `credit2`) triggers a wake on a vCPU `v` belonging to a domain in an RTDS cpupool (for example via event channel delivery or `domain_unpause()`): `vcpu_wake(v)` (`xen/common/sched/core.c:977-998`) acquires `unit_schedule_lock_irqsave(unit, &flags)` (which locks RTDS `prv->lock`, the schedule lock of `unit->res->master_cpu`, NOT the schedule lock of pCPU `C`) -> `sched_wake()` (`core.c:998`) -> `rt_unit_wake()` (`rt.c:1287-1350`) -> `runq_tickle(ops, svc)` (`rt.c:1349`).
- Defect in plain code terms:
  ```c
  static void
  runq_tickle(const struct scheduler *ops, const struct rt_unit *new)
  {
      ...
      cpumask_t *not_tickled = cpumask_scratch_cpu(smp_processor_id());
      const cpumask_t *online;

      if ( new == NULL || is_idle_unit(new->unit) )
          return;

      online = cpupool_domain_master_cpumask(new->unit->domain);
      cpumask_and(not_tickled, online, new->unit->cpu_hard_affinity);
      cpumask_andnot(not_tickled, not_tickled, &prv->tickled);
  ```
  In Xen's scheduler subsystem, `per_cpu(cpumask_scratch, cpu)` is protected by `get_sched_res(cpu)->schedule_lock`. `rt_dump_unit()` in the same file (`rt.c:326-333`) explicitly documents that `cpumask_scratch` for `smp_processor_id()` cannot be used when invoked from a pCPU outside the RTDS cpupool and therefore uses `cpumask_scratch_cpu(sched_unit_master(svc->unit))`, and `credit2`'s `runq_tickle()` (`xen/common/sched/credit2.c:1606,1655`) likewise uses `cpumask_scratch_cpu(sched_unit_master(new->unit))`.
  Commit `0504233bf714` replaced the stack-allocated `cpumask_t not_tickled` in `rt.c:runq_tickle()` with `cpumask_scratch_cpu(smp_processor_id())`. When `vcpu_wake()` runs on pCPU `C` outside the RTDS cpupool (holding RTDS `prv->lock`, not pCPU `C`'s `credit2` `rqd->lock`), `runq_tickle()` reads and modifies `per_cpu(cpumask_scratch, C)` concurrently with any pCPU in `cpupool0` that legitimately holds pCPU `C`'s `credit2` `rqd->lock` and uses `cpumask_scratch_cpu(C)` (`csched2_res_pick` at `credit2.c:2394,2530,2545`, `runq_tickle` at `credit2.c:1655`, `csched2_unit_migrate` at `credit2.c:2660`, `get_fallback_cpu` at `credit2.c:746`, `unit_is_migrateable` at `credit2.c:2694`).
  This unlocked data race causes memory-safety failures in both directions:
  1. If `credit2` writes `cpupool0` CPU bits into `per_cpu(cpumask_scratch, C)` while RTDS `runq_tickle()` iterates `not_tickled` (`rt.c:1230-1246`), `runq_tickle()` selects a `credit2` pCPU, calls `iter_unit = curr_on_cpu(cpu)` and `iter_svc = rt_unit(iter_unit)` (type-confusing `struct csched2_unit *` as `struct rt_unit *`), and at `rt.c:1254` dereferences `latest_deadline_unit->unit` (offset 80 in `struct rt_unit`, which holds `csched2_unit::runq_elem.next` rather than `struct sched_unit *`) in `sched_unit_master(latest_deadline_unit->unit)`, leading to an invalid pointer dereference and hypervisor crash.
  2. If RTDS `runq_tickle()` overwrites `per_cpu(cpumask_scratch, C)` with disjoint RTDS CPU bits or clears bits (`rt.c:1245`), `csched2_res_pick()` (`credit2.c:2530-2547`) intersects it with `&min_rqd->active`, obtains an empty mask (`cpumask_cycle()` returns `nr_cpu_ids`), and panics at `BUG_ON(new_cpu >= nr_cpu_ids)` (`credit2.c:2547`), or `csched2_unit_migrate()` (`credit2.c:2665`) executes `get_sched_res(nr_cpu_ids)` (out-of-bounds per-CPU read in release builds where `ASSERT` is compiled out).
  Using `cpumask_scratch_cpu(sched_unit_master(new->unit))` (whose `schedule_lock` is `prv->lock`, held by every caller of `runq_tickle()`) eliminates the race.
- Preconditions and Qubes defaults:
  - `CONFIG_SCHED_RTDS=y` (`xen/.config:91`), `CONFIG_SCHED_DEFAULT="credit2"` (`xen/.config:98`).
  - Requires dom0 to create an RTDS cpupool (`XEN_SYSCTL_cpupool_op`, `XSM_PRIV`) alongside `cpupool0` and place a domain in it, with cross-cpupool wakeups occurring concurrently with `credit2` scheduling on another CPU of `cpupool0`. Under Qubes defaults, RTDS is never instantiated.
- Duplicate search:
  - Newest upstream tree (`/srv/qubes-lab/repos/xen`, HEAD `04584da792`): **not fixed**; `xen/common/sched/rt.c:1340` still uses `cpumask_scratch_cpu(smp_processor_id())` (last touched by `c081788f80` and introduced by `0504233bf714`).
  - Present in `r43` (`xen/common/sched/rt.c:1204`) with identical code.
  - `xsa-history.tsv` and `/srv/qubes-lab/tracker`: no prior entry found.
- Variants checked (`xenidx.py similar r44:xen/common/sched/rt.c:runq_tickle` and `grep -rn cpumask_scratch xen/common/sched/`):
  - `rt_dump_unit()` (`rt.c:333`): already uses `cpumask_scratch_cpu(sched_unit_master(svc->unit))`.
  - `rt_res_pick_locked()` (`rt.c:647`): receives `locked_cpu` whose schedule lock is held by `rt_res_pick()` (`core.c:1141`) and `rt_unit_insert()` (`rt.c:914`).
  - `runq_pick()` (`rt.c:1036`): receives `cur_cpu` from `rt_schedule()` while holding `prv->lock` (`cur_cpu`'s schedule lock).
  - `credit2.c:1606,1655` (`runq_tickle`) and `credit.c:429` (`__runq_tickle`): both use `sched_unit_master(unit)`, not `smp_processor_id()`.
- Ratings:
  - `defect: high` - unlocked per-CPU scratch cpumask race causing cross-scheduler struct type confusion / invalid pointer dereference and hypervisor `BUG_ON` / OOB per-CPU read.
  - `trigger under Qubes defaults: low` - unreachable under Qubes defaults because Qubes uses `credit2` only and does not create RTDS cpupools (if a non-default multi-pool RTDS deployment allows cross-pool guest event channels, a guest could drive the wakeups).

## LEAD X44-0296-03 | xen/common/sched/rt.c:421 | code-note: NULL pointer dereference and use-after-free in rt_dump() racing sched_init_vcpu() and sched_destroy_vcpu()

- Kind: `code-note` (not security; D0-only).
- Functions: `rt_dump()` (`xen/common/sched/rt.c:375-430`, lines `414-426`) and `rt_dump_unit()` (`rt.c:314-354`, lines `319-335`).
- Call path:
  - Serial console debug key `'r'` or `do_sysctl(XEN_SYSCTL_debug_keys)` (`xen/common/sysctl.c:44`, gated by `xsm_sysctl(XSM_PRIV, op)`) -> `dump_runq()` (`xen/common/sched/cpupool.c:996-1023`, acquires `cpupool_lock`) -> `schedule_dump(c)` (`xen/common/sched/core.c:3436-3481`, acquires `rcu_read_lock(&sched_res_rculock)`) -> `sched_dump_settings(sched)` (`core.c:3451`) -> `rt_dump()` (`rt.c:375-430`, acquires `prv->lock`) -> `rt_dump_unit(ops, svc)` (`rt.c:424`).
- Defect in plain code terms:
  ```c
      printk("Domain info:\n");
      list_for_each ( iter, &prv->sdom )
      {
          const struct sched_unit *unit;

          sdom = list_entry(iter, struct rt_dom, sdom_elem);
          printk("\tdomain: %d\n", sdom->dom->domain_id);

          for_each_sched_unit ( sdom->dom, unit )
          {
              svc = rt_unit(unit);
              rt_dump_unit(ops, svc);
          }
      }
  ```
  `rt_alloc_domdata()` (`rt.c:833-835`) inserts `sdom` into `prv->sdom` during `sched_init_domain()` (`core.c:891`), and `rt_free_domdata()` (`rt.c:851-853`) removes it only in `sched_destroy_domain()` (`core.c:914`, called at `xen/common/domain.c:1514` after all vCPUs are destroyed). While `rt_dump()` holds `cpupool_lock`, `sched_res_rculock`, and `prv->lock`, neither `sched_init_vcpu()` nor `sched_destroy_vcpu()` holds `cpupool_lock` or `prv->lock` across modifications to `d->sched_unit_list` and `unit->priv`:
  1. NULL pointer dereference during `sched_init_vcpu()` (`core.c:552-590`, called from `vcpu_create()` at `domain.c:505` under `domctl_lock`): `sched_alloc_unit()` (`core.c:515`) inserts a zeroed `struct sched_unit` (`unit->priv == NULL`, `unit->res == NULL`) into `d->sched_unit_list` before `sched_select_initial_cpu()` and before `unit->priv = sched_alloc_udata(...)` (`core.c:584`). If `rt_dump()` runs in that window, `svc = rt_unit(unit)` is `NULL`; `rt_dump_unit()` trips `ASSERT(svc != NULL)` (`rt.c:319`) in debug builds or dereferences `svc->sdom` (`rt.c:320`) in release builds, crashing Xen.
  2. Use-after-free during `sched_destroy_vcpu()` (`core.c:850-873`, called from RCU callback `complete_domain_destroy()` at `domain.c:1504` and from `vcpu_create()` error path `domain.c:529`): `core.c:867-869` calls `sched_remove_unit()` (which takes and releases `prv->lock`), then calls `sched_free_udata(vcpu_scheduler(v), unit->priv)` -> `rt_free_udata()` -> `xfree(svc)` while `unit` is still linked in `d->sched_unit_list` with dangling `unit->priv`, and then calls `sched_free_unit()` -> `sched_free_unit_mem()` (`core.c:401-419`), which unlinks `unit` from `d->sched_unit_list` and frees `unit->cpu_hard_affinity` and `unit` without `prv->lock` or `cpupool_lock`. If `rt_dump()` runs concurrently, `rt_dump()` walks `d->sched_unit_list` and passes a freed `svc` (or freed `unit` / `cpu_hard_affinity`) into `rt_dump_unit()`, dereferencing freed memory (`svc->sdom`, `svc->unit->res->master_cpu`, `svc->unit->cpu_hard_affinity`).
- Preconditions and Qubes defaults:
  - `CONFIG_SCHED_RTDS=y` (`xen/.config:91`), `CONFIG_SCHED_DEFAULT="credit2"` (`xen/.config:98`).
  - Requires dom0 to use RTDS (`sched=rtds` or RTDS cpupool) and invoke debug key `'r'` (`XEN_SYSCTL_debug_keys`, `XSM_PRIV`, or serial console) concurrently with domain/vCPU creation or destruction.
- Duplicate search:
  - Newest upstream tree (`/srv/qubes-lab/repos/xen`, HEAD `04584da792`): **not fixed**; `xen/common/sched/rt.c:447-460` still traverses `for_each_sched_unit(sdom->dom, unit)` and calls `rt_dump_unit(ops, svc)` without NULL check or vCPU teardown synchronization.
  - Present in `r43` (`xen/common/sched/rt.c:410-422`) with identical code.
  - `xsa-history.tsv` and `/srv/qubes-lab/tracker`: no prior entry found.
- Variants checked (`xenidx.py similar r44:xen/common/sched/rt.c:rt_dump`):
  - `csched2_dump()` (`xen/common/sched/credit2.c:3887`): uses the same `for_each_sched_unit(sdom->dom, unit)` pattern on `prv->sdom` (out of scope for chunk X44-0296; noted as a related variant).
  - `csched_dump()` (`xen/common/sched/credit.c:2163`): avoids this race by iterating a scheduler-private `sdom->active_unit` list protected by `prv->lock`.
- Ratings:
  - `defect: medium` - NULL pointer dereference and use-after-free in debug-key dump path, requiring concurrent vCPU creation or destruction.
  - `trigger under Qubes defaults: low` - unreachable under Qubes defaults (`CONFIG_SCHED_DEFAULT="credit2"`, and both debug keys and domain lifecycle operations are dom0-only).
