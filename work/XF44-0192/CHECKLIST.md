# Bug-Class Checklist for Chunk X44-0192 (`xen/common/sched/credit.c:1-1376`, tree `r44`)

Scope note checked: `scope.tsv` lists `xen/common/sched/credit.c` as class `G` with the generic core-services reachability note. In `r44/xen/.config` (`CONFIG_SCHED_CREDIT=y`, `CONFIG_SCHED_CREDIT2_DEFAULT=y`, `CONFIG_SCHED_DEFAULT="credit2"`) and Qubes OS configuration (`qubes-vmm-xen/config:98`, `qubes-anaconda/qubesos.conf:56`, `qubes-core-admin`), `credit2` is the default scheduler, no `sched=credit` boot option is passed, and all domains run in `cpupool0`. Creating a `credit` cpupool requires `XEN_SYSCTL_cpupool_op` (`xsm_sysctl` `XSM_PRIV`, dom0-only). All 39 functions in lines 1-1376 were nonetheless audited line by line as if `sched=credit` were active.

- **a. Sizes, counts, and indices from a guest (overflow, truncation, signedness, off-by-one, missing upper bound):**
  - Checked `burn_credits` (`credit.c:334-352`): `delta = now - svc->start_time` checked `<= 0`; `val = delta * CSCHED_CREDITS_PER_MSEC + svc->residual` uses 64-bit `s_time_t`/`uint64_t`; `MILLISECS(1)` (`xen/include/xen/time.h:59`) is 64-bit `1000000ULL`, so `(credits * MILLISECS(1)) / CSCHED_CREDITS_PER_MSEC` does not overflow 32-bit arithmetic.
  - Checked `inc_nr_runnable` (`credit.c:266-271`) and `dec_nr_runnable` (`credit.c:274-279`): `unsigned int nr_runnable` bounded by runnable units; paired across `runq_insert`/`runq_remove`/`csched_runq_steal`/`csched_schedule`.
  - Checked `csched_dom_cntl` (`credit.c:1186-1228`, dom0-only `XEN_DOMCTL_scheduler_op`): `sdom->weight * sdom->active_unit_count` multiplies two `uint16_t` values promoted to signed `int`; bounded by `65535 * MAX_VIRT_CPUS` (`<= 65535 * 4096 = 268,431,360 < INT_MAX`). `prv->weight` is `uint32_t`.
  - Checked `__csched_set_tslice` (`credit.c:1247-1256`) and `csched_sys_cntl` (`credit.c:1260-1300`, dom0-only `XEN_SYSCTL_scheduler_op`): `tslice_ms` validated in `[1, 1000]`, `ratelimit_us` in `{0} U [100, 500000]` and `<= tslice_ms`, `vcpu_migr_delay_us <= 100000`; `ticks_per_tslice` clamped to `1` if `timeslice_ms < 3` (no divide-by-zero in `timeslice_ms * 1000 / prv->ticks_per_tslice`).
  - Checked `csched_deinit_pdata` (`credit.c:562`) and `init_pdata` (`credit.c:608`): `prv->balance_bias` allocated with `MAX_NUMNODES` entries (`csched_init:2228`), indexed by `cpu_to_node(cpu)`.
  - Checked `csched_runq_sort` (`credit.c:1342-1348`): `int sort_epoch` vs `uint32_t runq_sort`/`runq_sort_last` used only for equality comparison.
  - Checked `__runq_insert` (`credit.c:282-306`): after `list_for_each(iter, runq)`, line 301 evaluates `__runq_elem(iter)->pri > CSCHED_PRI_IDLE` without checking `iter != runq`, treating the list head `&spc->runq` (offset 0 of `struct csched_pcpu`) as a `struct csched_unit` and reading offset 60 (`spc->ticker`).
  - Leads produced: `X44-0192-01`.

- **b. Guest-controlled array indices without `array_index_nospec()` or `evaluate_nospec()`:**
  - Checked all array indexing in `credit.c:1-1376`: `prv->balance_bias[node]` (`credit.c:562,566,608`, indexed by `cpu_to_node(cpu)` on dom0/hotplug paths) and per-CPU cpumask operations (`per_cpu(cpu_core_mask, ...)`, `per_cpu(cpu_sibling_mask, ...)`, `cpumask_scratch_cpu(cpu)`, indexed by scheduler-assigned pCPU numbers). No guest-controlled array indices appear in this chunk.
  - Leads produced: none.

- **c. Guest memory read twice (double fetch) or unchecked guest handles (`copy_from_guest`, `copy_to_guest`, `__copy_*`, `guest_handle_okay`):**
  - Checked entire range `credit.c:1-1376`: zero calls to `copy_from_guest`, `copy_to_guest`, `__copy_*`, or `guest_handle_okay`. `csched_dom_cntl` and `csched_sys_cntl` operate on hypervisor-local copies already copied in `do_domctl`/`do_sysctl`.
  - Leads produced: none.

- **d. Locking (missing lock, lock order, lock dropped before state reuse, RCU, teardown races, UAF):**
  - Checked documented lock hierarchy (`credit.c:29-44`: `prv->lock` first, then runqueue/schedule lock) across all lock acquisitions (`credit.c:551,656,892,980,1037,1043,1080,1198,1280,1350`).
  - Checked `csched_deinit_pdata` (`credit.c:551-572`, dom0-only `schedule_cpu_rm` / CPU hotplug): acquires `prv->lock` at line 551, then calls `kill_timer(&spc->ticker)` (line 568) and `if ( prv->ncpus == 0 ) kill_timer(&prv->master_ticker)` (line 570) while holding `prv->lock`; `kill_timer` (`xen/common/timer.c:439-441`) spins until `csched_acct` finishes, while `csched_acct` (`credit.c:1398`) unconditionally acquires `prv->lock`, creating an AB-BA deadlock when dom0 removes the last pCPU of a `credit` cpupool from another CPU. Also at line 564, writes `cpumask_scratch` (`this_cpu(cpumask_scratch)`) without holding `this_cpu`'s schedule lock, violating `xen/common/sched/private.h:201-209`.
  - Checked `init_pdata` (`credit.c:589-623`, dom0-only `schedule_cpu_add`): line 606 writes `cpumask_scratch` (`this_cpu(cpumask_scratch)`) while holding `cpu`'s schedule lock and `prv->lock`, not `this_cpu`'s schedule lock, violating `xen/common/sched/private.h:201-209`.
  - Checked `csched_unit_remove` (`credit.c:1064-1088`, dom0-only `sched_destroy_vcpu`/`sched_move_domain`): lines 1074-1078 call `test_and_clear_bit(CSCHED_FLAG_UNIT_PARKED, &svc->flags)` and `sched_unit_unpause(svc->unit)` before taking `prv->lock` (line 1080) and removing `svc` from `sdom->active_unit`, racing with `csched_acct` (`credit.c:1523-1554`) holding `prv->lock` (can double-unpause `v->pause_count` to `-1` or re-park and leak `v->pause_count` during `sched_move_domain` of a capped domain).
  - Checked `_csched_cpu_pick` (`credit.c:788-863`): reads `CSCHED_PCPU(nxt)` under `rcu_read_lock` while dom0 `schedule_cpu_rm` (`core.c:3381`) clears `sr->sched_priv = NULL` before `csched_deinit_pdata` (`credit.c:555`) clears `prv->idlers` and frees `ppriv_old` without RCU delay (`core.c:3395`).
  - Checked `csched_unit_insert` (`credit.c:1029-1051`): two-phase lock handover (`lock = unit_schedule_lock_irq(unit)`, `sched_set_res`, `spin_unlock_irq(lock)`, re-lock new resource) is consistent.
  - Checked `csched_unit_acct` (`credit.c:940-1005`): runs in `TIMER_SOFTIRQ` on `cpu`, acquires `unit_schedule_lock_irqsave` around `_csched_cpu_pick` (`credit.c:980-989`), and delegates active-list insertion to `__csched_unit_acct_start` which re-checks under `prv->lock` (`credit.c:892-894`).
  - Checked `csched_runq_sort` (`credit.c:1335-1376`): acquires `pcpu_schedule_lock_irqsave(cpu, &flags)` around list manipulation; `spc` lifetime protected by `kill_timer(&spc->ticker)` barrier.
  - Checked `__runq_insert` / `csched_unit_sleep` / `csched_unit_yield` (`credit.c:282-306,1091-1113,1177-1183`): `CSCHED_FLAG_UNIT_YIELD` is set in `csched_unit_yield` and only cleared in `__runq_remove` (`credit.c:324`), so a race between `SCHEDOP_yield` and `VCPUOP_down` leaves `CSCHED_FLAG_UNIT_YIELD` set when the unit sleeps while running and later wakes into `__runq_insert`.
  - Leads produced: `X44-0192-01` (guest-triggerable under `sched=credit`; the `csched_deinit_pdata`, `init_pdata`, `csched_unit_remove`, and `_csched_cpu_pick` cpupool-removal races are dom0-only).

- **e. Reference counts (`get_page`/`put_page`, `get_domain`/`put_domain`, `rcu_lock_domain_by_id`/`rcu_unlock_domain`, grant map counts):**
  - Checked entire range `credit.c:1-1376`: no page, domain, RCU domain-lookup, or grant refcount operations exist in this chunk. Checked pause-count pairing in `csched_unit_remove` (`credit.c:1074-1078`) vs `csched_acct` (`credit.c:1523-1554`) under item `d`.
  - Leads produced: none.

- **f. Error paths that leave state half-updated:**
  - Checked `csched_alloc_pdata` (`credit.c:576-586`), `csched_alloc_udata` (`credit.c:1007-1026`), `csched_alloc_domdata` (`credit.c:1304-1319`): single allocation each, cleanly return `ERR_PTR(-ENOMEM)` or `NULL` without mutating global state.
  - Checked `csched_dom_cntl` (`credit.c:1186-1228`) and `csched_sys_cntl` (`credit.c:1260-1300`): all validation occurs before modifying `sdom`/`prv` fields; invalid commands/parameters leave state untouched and unlock `prv->lock`.
  - Leads produced: none.

- **g. Hypercall continuations and preemption (guest-controlled counters, progress, unbounded work):**
  - Checked all loops in `credit.c:1-1376`:
    - `__runq_insert` (`credit.c:290`): bounded by units on one pCPU's runq.
    - `__runq_tickle` (`credit.c:419,495,508`): 2 affinity steps (`for_each_affinity_balance_step`) and `for_each_cpu` over `<= NR_CPUS` (256).
    - `_csched_cpu_pick` (`credit.c:742,809`): 2 affinity steps; inner `while (!cpumask_empty(cpus))` removes at least 1 CPU (`cpu` via `cpu_sibling_mask` at line 849 or `nxt` via `&nxt_idlers` at line 853) per iteration, bounded by `<= NR_CPUS` (256).
    - `csched_runq_sort` (`credit.c:1356`): single-pass O(n) traversal of one pCPU's runq, saving `next = elem->next` before relinking.
  - No hypercall continuations exist in `credit.c:1-1376`.
  - Leads produced: none.

- **h. `ASSERT()`-only checks (gone in release builds) and `BUG()`, `BUG_ON()`, `domain_crash()`, or `panic()` paths:**
  - Checked all 19 `ASSERT()` sites in `credit.c:1-1376` (`259,268,276,277,341,349,369,389,528,549,591,593,646,655,724,770,822,833,947,948,949,1001,1072,1108`): verified `# CONFIG_DEBUG is not set` (`NDEBUG` defined) in `r44/xen/.config` strips them, and checked whether any invariant can be broken by a guest in release builds (checked `dec_nr_runnable:277`, `burn_credits:349`, `__runq_tickle:389`, `_csched_cpu_pick:770`, `csched_unit_acct:1001`, `csched_unit_sleep:1108`).
  - Checked all `BUG_ON()` sites in `credit.c:1-1376` (`288,318,618,670-679 [not built],921,926,1034,1058,1087,1099,1121`):
    - `288` (`__runq_insert` `BUG_ON(__unit_on_runq(svc))`) guarded by callers (`csched_unit_insert:1045`, `csched_unit_wake:1128`, `csched_schedule:1958` on `scurr` which is running and not on runq).
    - `318` (`__runq_remove` `BUG_ON(!__unit_on_runq(svc))`) guarded by callers (`csched_unit_sleep:1111`, `csched_runq_steal:1634`, `csched_schedule:1968` non-empty runq).
    - `618,921,926,1034,1058,1087,1099,1121`: invariants maintained by `core.c` and `prv->lock`.
  - Checked `__csched_unit_check` (`credit.c:665-683`): compiled out (`#ifndef NDEBUG`).
  - Leads produced: none.

- **i. Data copied to a guest not fully initialized (padding, partial structures):**
  - Checked `csched_dom_cntl` (`credit.c:1202-1205`, dom0-only): sets `op->u.credit.weight` and `op->u.credit.cap` (the only two fields of `struct xen_domctl_sched_credit`, `uint16_t` each, no padding; `do_domctl` copies from/to dom0).
  - Checked `csched_sys_cntl` (`credit.c:1291-1296`, dom0-only): sets `tslice_ms`, `ratelimit_us`, `vcpu_migr_delay_us` (all three `uint32_t` fields of `struct xen_sysctl_credit_schedule`, no padding).
  - No other guest-visible output structs in `credit.c:1-1376`.
  - Leads produced: none.

- **j. 32-bit compat translation; PV/HVM/PVH differences; state of other vCPUs:**
  - Checked `CONFIG_PV32` (not set in `r44/xen/.config`) and `CONFIG_COMPAT=y`. `credit.c` operates on scheduler-internal `struct sched_unit` and hypervisor-native `xen_domctl_scheduler_op` / `xen_sysctl_scheduler_op` (dom0 is 64-bit).
  - Checked multi-vCPU interaction across PV, HVM, and PVH guests: `do_vcpu_op(VCPUOP_down)` (`xen/common/domain.c:2191-2216`) and `VCPUOP_up` are available to unprivileged multi-vCPU PV, HVM, and PVH guests, allowing a sibling vCPU to down a running vCPU concurrently with `SCHEDOP_yield`, preserving `CSCHED_FLAG_UNIT_YIELD` across sleep into `__runq_insert` (`credit.c:300-303`).
  - Also checked `__runq_tickle` (`credit.c:457`): checks `cpumask_intersects(unit->cpu_hard_affinity, &idle_mask)` instead of `cur->unit->cpu_hard_affinity`, making the migration-kick branch dead code (logic defect only, no security impact).
  - Leads produced: `X44-0192-01`.

- **k. XSM (privileged operation reachable by stub domain or driver domain without the right `xsm_*` check):**
  - Checked entry points to `csched_dom_cntl` (`xen/common/domctl.c:783` `XEN_DOMCTL_scheduler_op`), `csched_aff_cntl` (`XEN_DOMCTL_setvcpuaffinity`), `csched_sys_cntl` (`xen/common/sysctl.c:244` `XEN_SYSCTL_scheduler_op`), and cpupool ops (`xen/common/sysctl.c:240` `XEN_SYSCTL_cpupool_op`).
  - Checked `xen/include/xsm/dummy.h:151-182` (`# CONFIG_XSM is not set` in `r44/xen/.config`): both `xsm_domctl` (default case) and `xsm_sysctl` enforce `XSM_PRIV` (`is_control_domain(current->domain)`), blocking unprivileged qubes, stub domains, and driver domains.
  - Leads produced: none.

- **l. Chunk's own XSA history (and sibling `sched/` XSAs):**
  - Checked `xsa-history.tsv`: `xen/common/sched/credit.c` has no direct historical XSAs (`-`).
  - Checked sibling `xen/common/sched/core.c` and `private.h` XSAs (`XSA-9` `8e66050e32`, `XSA-221` `e7719a0dfa`, `XSA-342`/`XSA-343` `62bcdc4edb`, `XSA-453` `197ecd838a`, `XSA-492` `3ba374d388`, `XSA-499` `751e371c91`):
    - `XSA-453` (inline lock wrapper discipline): checked all spinlock wrappers in `credit.c:1-1376` (`unit_schedule_lock_irq`, `pcpu_schedule_lock_irqsave`, `spin_lock_irqsave`).
    - `XSA-492`/`XSA-499` (domctl/sysctl XSM scheduler_op hook removal): verified `xsm_domctl`/`xsm_sysctl` enforce `XSM_PRIV` before `sched_adjust`/`sched_adjust_global`.
    - `XSA-9` (domain creation error handling): checked `csched_alloc_domdata`/`csched_alloc_udata`/`csched_alloc_pdata` error returns.
  - Leads produced: none.
