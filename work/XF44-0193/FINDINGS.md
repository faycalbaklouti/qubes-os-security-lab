# Findings: X44-0193 (`xen/common/sched/credit.c:1377-2318`, tree `r44`)

## Scope and Reachability Note (`scope.tsv` check)

`scope.tsv` marks `xen/common/sched/credit.c` as class `G` with the generic G10 note ("core services every hypercall and exit path uses..."). Checking the Qubes OS configuration and code shows that classification is too broad under Qubes defaults:

- Both `trees/r44/xen/.config` and `trees/r43/xen/.config` set `CONFIG_SCHED_CREDIT=y`, `CONFIG_SCHED_CREDIT2_DEFAULT=y`, and `CONFIG_SCHED_DEFAULT="credit2"`.
- None of the Qubes repositories (`qubes-vmm-xen`, `qubes-anaconda`, `qubes-grub2`, `qubes-core-admin`, `qubes-core-admin-linux`, `qubes-core-libvirt`, `qubes-lorax*`, `qubes-release-configs`) pass `sched=credit` on the Xen command line or create a credit cpupool.
- Untrusted domains (HVM/PVH qubes, PV64 stub domains, driver domains) cannot change the boot scheduler or call `XEN_SYSCTL_cpupool_op` (gated by `xsm_sysctl(XSM_PRIV)` in `do_sysctl`, dom0-only under Qubes' `# CONFIG_XSM is not set` dummy policy).
- Consequently, under Qubes OS defaults, `csched_global_init` is `BOOT`-only (runs once in `scheduler_init()` at `xen/common/sched/core.c:3039` before any domain exists), `csched_init`/`csched_deinit`/`csched_dump*` are `D0`-only, and the runtime credit scheduler functions are inactive unless dom0 explicitly overrides `sched=credit` or creates a credit cpupool.

All 7 leads below are clear code defects in `xen/common/sched/credit.c:1377-2318` (6 of which are still unfixed or only partially fixed in upstream Xen `dev-qubes` 4.23-unstable). Because `credit` is inactive under Qubes defaults (and 6 of the 7 also require dom0 actions such as cpupool CPU removal, domain cap + cpupool move, or debug key `'r'`), all 7 carry `trigger under Qubes defaults: low`.

---

## LEAD X44-0193-01 | xen/common/sched/credit.c:1544 | Race on CSCHED_FLAG_UNIT_PARKED between csched_acct and csched_unit_remove corrupts v->pause_count

- **Path to the line:**
  - Thread A (periodic accounting timer on `prv->master`): `TIMER_SOFTIRQ` -> `execute_timer()` (`xen/common/timer.c:455`) -> `csched_acct()` (`xen/common/sched/credit.c:1378`) -> `spin_lock_irqsave(&prv->lock, flags)` (`credit.c:1397`) -> lines `1523-1529` (park via `sched_unit_pause_nosync`) or lines `1544-1554` (unpark via `sched_unit_unpause` then `clear_bit`).
  - Thread B (cpupool move by dom0): `do_sysctl(XEN_SYSCTL_cpupool_op, XEN_SYSCTL_CPUPOOL_OP_MOVEDOMAIN)` -> `cpupool_do_sysctl()` -> `cpupool_move_domain()` -> `sched_move_domain()` (`xen/common/sched/core.c:765, 780`) -> `sched_remove_unit()` (`xen/common/sched/private.h:454`) -> `csched_unit_remove()` (`xen/common/sched/credit.c:1064, 1074-1085`).
- **What goes wrong and quoted code:**
  `csched_acct` protects `CSCHED_FLAG_UNIT_PARKED` transitions with `prv->lock`, and deliberately checks `CSCHED_FLAG_UNIT_PARKED` non-atomically and clears it *after* calling `sched_unit_unpause()` (`credit.c:1523-1554`):
  ```c
  1523: if ( sdom->cap != 0U &&
  1524:      credit < -credit_cap &&
  1525:      !test_and_set_bit(CSCHED_FLAG_UNIT_PARKED, &svc->flags) )
  1526: {
  1527:     SCHED_STAT_CRANK(unit_park);
  1528:     sched_unit_pause_nosync(svc->unit);
  1529: }
  ...
  1544: if ( test_bit(CSCHED_FLAG_UNIT_PARKED, &svc->flags) )
  1545: {
  1546:     SCHED_STAT_CRANK(unit_unpark);
  1547:     sched_unit_unpause(svc->unit);
  1548:     clear_bit(CSCHED_FLAG_UNIT_PARKED, &svc->flags);
  1549: }
  ```
  (Lines 1546-1554 with comment in r44: `SCHED_STAT_CRANK` at 1551, `sched_unit_unpause` at 1552, `clear_bit` at 1553.)
  Meanwhile, `csched_unit_remove()` tests and clears `CSCHED_FLAG_UNIT_PARKED` and calls `sched_unit_unpause()` *before* acquiring `prv->lock` (`credit.c:1074-1085`):
  ```c
  1074: if ( test_and_clear_bit(CSCHED_FLAG_UNIT_PARKED, &svc->flags) )
  1075: {
  1076:     SCHED_STAT_CRANK(unit_unpark);
  1077:     sched_unit_unpause(svc->unit);
  1078: }
  1079:
  1080: spin_lock_irq(&prv->lock);
  1081:
  1082: if ( !list_empty(&svc->active_unit_elem) )
  1083:     __csched_unit_acct_stop_locked(prv, svc);
  1084:
  1085: spin_unlock_irq(&prv->lock);
  ```
  Consequences:
  - **shown:** Double unpark (`v->pause_count` underflow to `-1`): if `CSCHED_FLAG_UNIT_PARKED` is set (`v->pause_count == 1`), `csched_acct` enters line `1544` and calls `sched_unit_unpause()` (`1552`), decrementing `v->pause_count` to `0` (`xen/common/domain.c:1579`). Before `csched_acct` runs `clear_bit` (`1553`), `csched_unit_remove` runs `test_and_clear_bit` (`1074`) -> true -> calls `sched_unit_unpause()` (`1077`) a second time, decrementing `v->pause_count` to `-1`. After `sched_move_domain()` finishes and unpauses `d`, `vcpu_runnable(v)` (`xen/include/xen/sched.h:1033-1038`: `!(v->pause_flags | atomic_read(&v->pause_count) | atomic_read(&v->domain->pause_count))`) is permanently `false` while `pause_count == -1`, and a subsequent `vcpu_pause(v)` increments `pause_count` from `-1` to `0`, making `vcpu_runnable(v)` `true` while the caller expects `v` to be paused.
  - **shown:** Leaked pause (`v->pause_count == +1`): if `CSCHED_FLAG_UNIT_PARKED` is clear, `csched_unit_remove` executes line `1074` (returns `false`) before acquiring `prv->lock`; `csched_acct` then sets `CSCHED_FLAG_UNIT_PARKED` and calls `sched_unit_pause_nosync()` (`1525-1528`, incrementing `v->pause_count` to `1`) and unlocks `prv->lock`; `csched_unit_remove` then acquires `prv->lock` and removes `svc` from `active_unit` (`1080-1085`). `svc` is never unparked, leaving the moved domain's vCPU permanently stuck paused.
- **Preconditions under Qubes defaults:** Requires `credit` scheduler active (`sched=credit` or a credit cpupool), dom0 setting a CPU cap (`sdom->cap != 0` via `XEN_DOMCTL_scheduler_op`), and dom0 moving the domain to another cpupool (`XEN_SYSCTL_cpupool_op`). Not triggerable by untrusted domains.
- **Decisive observation for a lab test:** On a credit cpupool with a capped active domain moved between cpupools repeatedly (`xl cpupool-migrate`), observe the domain's vCPU remaining permanently unrunnable after migration (with `v->pause_count` stuck at `-1` or `+1` in hypervisor debug state / `xl debug-keys q`).
- **Duplicate search:** `git log -L 1522,1555:xen/common/sched/credit.c` in upstream `dev-qubes` (4.23-unstable) shows last touch `b218ad9f97` (`xen: add sched_unit_pause_nosync() and sched_unit_unpause()`) — still unfixed. Not in `xsa-history.tsv`; no hit in `/srv/qubes-lab/tracker`.
- **Other tree (`r43`):** Identical vulnerable code at `r43` `xen/common/sched/credit.c:1074-1085` and `1523-1551`.
- **Variants:**
  - `xenidx.py similar r44:xen/common/sched/credit.c:csched_acct`: top hits checked: `credit2.c:csched2_dom_cntl`, `credit2.c:reset_credit`, `credit.c:csched_unit_acct`, `__csched_unit_acct_start/stop_locked` — none use `vcpu_pause_nosync`/`vcpu_unpause`.
  - `xenidx.py query --tree r44 "sched_unit_unpause test_and_clear_bit parked flag race without lock"`: checked `credit2.c:unpark_parked_units` (`2036-2081`) and `park_unit` (`1919-1946`) — `credit2` uses `_VPF_parked` bit via `sched_set_pause_flags`/`sched_clear_pause_flags` under `unit_schedule_lock_irqsave`, avoiding `v->pause_count` imbalance.
- **Optional features / parameters:**
  - `sched=credit` or credit cpupool: Qubes default is `credit2` (`trees/r44/xen/.config`: `CONFIG_SCHED_DEFAULT="credit2"`; no `sched=` override in `qubes-vmm-xen`/`qubes-anaconda`/`qubes-grub2`). Guests cannot change it.
  - Credit cap (`sdom->cap != 0`): default `0` (`csched_alloc_domdata`); set only by dom0 `XEN_DOMCTL_scheduler_op`. Guests cannot change it.
- **Ratings:**
  - `defect: high` — Clear synchronization bug allowing `v->pause_count` underflow to `-1` (breaking `vcpu_pause` invariants) or permanent pause leak.
  - `trigger under Qubes defaults: low` — Credit scheduler is inactive under Qubes defaults (`credit2`), and both cap assignment and cpupool migration are dom0-only.

---

## LEAD X44-0193-02 | xen/common/sched/credit.c:1397 | AB-BA deadlock between csched_acct and csched_deinit_pdata calling kill_timer under prv->lock

- **Path to the line:**
  - CPU A (dom0 removing last pCPU `cpu` of a credit cpupool): `do_sysctl(XEN_SYSCTL_cpupool_op, XEN_SYSCTL_CPUPOOL_OP_RMCPU)` -> `cpupool_unassign_cpu()` -> `continue_hypercall_on_cpu()` (explicitly scheduled on a pCPU != `cpu`, `xen/common/sched/cpupool.c:594-596`) -> `cpupool_unassign_cpu_helper()` (`cpupool.c:575, 584`) -> `cpupool_unassign_cpu_finish()` (`cpupool.c:479, 507`) -> `schedule_cpu_rm(cpu, mem)` (`xen/common/sched/core.c:3315, 3391`) -> `csched_deinit_pdata()` (`xen/common/sched/credit.c:534, 551, 570`) -> `kill_timer(&prv->master_ticker)` (`xen/common/timer.c:419, 439-441`).
  - CPU B (`cpu`, still online and idle, handling `TIMER_SOFTIRQ`): `timer_softirq_action()` -> `execute_timer()` (`xen/common/timer.c:445, 453-455`, setting `per_cpu(timers, cpu).running = &prv->master_ticker`) -> `csched_acct()` (`xen/common/sched/credit.c:1378, 1397`).
- **What goes wrong and quoted code:**
  In `csched_deinit_pdata` (`credit.c:551-572`), `kill_timer(&prv->master_ticker)` is called while holding `prv->lock` with IRQs disabled:
  ```c
   551: spin_lock_irqsave(&prv->lock, flags);
   552:
   553: prv->credit -= prv->credits_per_tslice;
   554: prv->ncpus--;
   ...
   568: kill_timer(&spc->ticker);
   569: if ( prv->ncpus == 0 )
   570:     kill_timer(&prv->master_ticker);
   571:
   572: spin_unlock_irqrestore(&prv->lock, flags);
  ```
  `kill_timer()` (`xen/common/timer.c:439-441`) busy-waits until any running callback finishes:
  ```c
   439: for_each_online_cpu ( cpu )
   440:     while ( per_cpu(timers, cpu).running == timer )
   441:         cpu_relax();
  ```
  Concurrently, `csched_acct()` (`credit.c:1397`) immediately tries to acquire `prv->lock`:
  ```c
  1378: static void cf_check csched_acct(void* dummy)
  1379: {
  1380:     struct csched_private *prv = dummy;
  ...
  1397:     spin_lock_irqsave(&prv->lock, flags);
  ```
  Consequence:
  - **shown:** Classic AB-BA deadlock with IRQs disabled on both CPUs: CPU A holds `prv->lock` (and `cpupool_lock`) and spins in `kill_timer()` waiting for `csched_acct()` on CPU B to return; CPU B has `timers.running == &prv->master_ticker` and spins at `credit.c:1397` waiting for `prv->lock`. Neither CPU can make progress, hanging the host (or tripping NMI watchdog).
- **Preconditions under Qubes defaults:** Requires dom0 to create a `credit` cpupool (non-default; Qubes uses `credit2`) and remove its last assigned pCPU (`xl cpupool-cpu-remove`) while `master_ticker` fires on that pCPU. Untrusted guests cannot trigger it.
- **Decisive observation for a lab test:** Repeatedly add and remove a single pCPU in an empty `credit` cpupool (`xl cpupool-cpu-add` / `xl cpupool-cpu-remove`); observe permanent host hang / watchdog trace showing one CPU stuck in `kill_timer` from `csched_deinit_pdata` and the target CPU stuck in `_spin_lock_irqsave` from `csched_acct`.
- **Duplicate search:** `git log -L 1396,1405:xen/common/sched/credit.c` in upstream `dev-qubes` (4.23-unstable) shows last touch `5061a49c4e` — unfixed. Not in `xsa-history.tsv`; no hit in `/srv/qubes-lab/tracker`.
- **Other tree (`r43`):** Identical code at `r43` `xen/common/sched/credit.c:551, 570, 1395`.
- **Variants:**
  - `xenidx.py similar r44:xen/common/sched/credit.c:csched_acct` and `xenidx.py query --tree r44 "kill_timer called while holding scheduler spinlock deadlock"`: checked `rt.c:rt_deinit_pdata` (`788-800`) -> `move_repl_timer` (`766-785`) and `repl_timer_handler` (`1551`): **same AB-BA deadlock variant exists in `rt.c`** (`rt_deinit_pdata` holds `prv->lock` while `move_repl_timer` calls `kill_timer(&prv->repl_timer)`, and `repl_timer_handler` acquires `prv->lock`; additionally `move_repl_timer:768` dereferences `get_sched_res(old_cpu)->cpupool->res_valid` after `schedule_cpu_rm` cleared `sr->cpupool = NULL`). Checked `credit2.c:csched2_deinit_pdata` (`4060-4118`) and `null.c:null_deinit_pdata`: neither kills a timer under `prv->lock`.
- **Optional features / parameters:**
  - Credit cpupool (`sched=credit`): Qubes default is `credit2` (`trees/r44/xen/.config`: `CONFIG_SCHED_DEFAULT="credit2"`). Guests cannot create cpupools or change schedulers.
- **Ratings:**
  - `defect: high` — Unconditional AB-BA hard deadlock with IRQs disabled on `cpupool-cpu-remove` of a credit pool's last CPU.
  - `trigger under Qubes defaults: low` — Non-default scheduler under Qubes and dom0-only `XEN_SYSCTL_cpupool_op`.

---

## LEAD X44-0193-03 | xen/common/sched/credit.c:1588 | Incomplete schedule_cpu_rm race fix in csched_tick allows NULL dereference of prv and spc

- **Path to the line:**
  - CPU B (`cpu`, running `TIMER_SOFTIRQ`): `execute_timer()` -> `csched_tick()` (`xen/common/sched/credit.c:1584, 1587-1593, 1610-1612`) -> `csched_runq_sort()` (`credit.c:1335, 1337, 1344-1345`).
  - CPU A (dom0 removing `cpu` from a credit cpupool via `continue_hypercall_on_cpu` on another pCPU): `cpupool_unassign_cpu_helper()` (`cpupool.c:584`) -> `schedule_cpu_rm(cpu, mem)` (`xen/common/sched/core.c:3315, 3380-3391`) -> `sched_deinit_pdata()` -> `csched_deinit_pdata()` -> `kill_timer(&spc->ticker)` (`credit.c:568`).
- **What goes wrong and quoted code:**
  `schedule_cpu_rm()` clears `sr->scheduler` and `sr->sched_priv` *before* killing `spc->ticker` (`core.c:3380-3391`):
  ```c
  3380: sr->scheduler = &sched_idle_ops;   /* sched_idle_ops.sched_data == NULL */
  3381: sr->sched_priv = NULL;
  ...
  3389: spin_unlock_irqrestore(old_lock, flags);
  3391: sched_deinit_pdata(data->old_ops, data->ppriv_old, cpu);
  ```
  `csched_tick()` runs unlocked (`credit.c:1584-1613`):
  ```c
  1584: static void cf_check csched_tick(void *_cpu)
  1585: {
  1586:     unsigned int cpu = (unsigned long)_cpu;
  1587:     const struct sched_resource *sr = get_sched_res(cpu);
  1588:     struct csched_pcpu *spc = CSCHED_PCPU(cpu);
  1589:     struct csched_private *prv = CSCHED_PRIV(sr->scheduler);
  1590:
  1591:     /* Handle race of timer disabling vs. firing when switching scheduler. */
  1592:     if ( !spc )
  1593:         return;
  1594:
  1595:     spc->tick++;
  ...
  1610:     csched_runq_sort(prv, cpu);
  1611:
  1612:     set_timer(&spc->ticker, NOW() + MICROSECS(prv->tick_period_us) );
  1613: }
  ```
  And `csched_runq_sort()` (`credit.c:1335-1346`) re-reads `CSCHED_PCPU(cpu)` without checking for `NULL`:
  ```c
  1337: struct csched_pcpu * const spc = CSCHED_PCPU(cpu);
  ...
  1344: sort_epoch = prv->runq_sort;
  1345: if ( sort_epoch == spc->runq_sort_last )
  1346:     return;
  ```
  Note: `spc->ticker` is armed in `init_pdata()` (`credit.c:611`) and continues firing every 10 ms on an idle pCPU that has not transitioned from non-idle to idle, or can already be executing in `TIMER_SOFTIRQ` as `schedule_cpu_rm` runs.
  Consequences:
  - **shown:** Window 1 (`prv == NULL`): `schedule_cpu_rm` writes `sr->scheduler = &sched_idle_ops` (`3380`) before `sr->sched_priv = NULL` (`3381`). `csched_tick` reads `spc` (`sr->sched_priv`, non-NULL) at line `1588` and then reads `prv = sr->scheduler->sched_data` (`NULL`, because `sched_idle_ops.sched_data == NULL`, `core.c:133`) at line `1589`. Line `1592` (`if ( !spc )`) does not trigger, so `csched_runq_sort(NULL, cpu)` dereferences `prv->runq_sort` (`1344`, NULL deref hypervisor crash), or `prv->tick_period_us` (`1612`).
  - **shown:** Window 2 (TOCTOU re-fetch of `spc == NULL`): even when both `spc` and `prv` are non-NULL at `1588-1589`, `schedule_cpu_rm` can execute `sr->sched_priv = NULL` (`3381`) after line `1592` and before `csched_runq_sort()` runs line `1337`, causing `csched_runq_sort` to load `spc = NULL` and crash on `spc->runq_sort_last` (`1345`).
- **Preconditions under Qubes defaults:** Requires `credit` scheduler active (`sched=credit` or a credit cpupool) and dom0 removing a pCPU from that cpupool (`XEN_SYSCTL_cpupool_op`). Untrusted guests cannot trigger it.
- **Decisive observation for a lab test:** Repeatedly add/remove a pCPU from a credit cpupool (with `csched_tick` active); observe hypervisor page fault at NULL + `offsetof(struct csched_private, runq_sort)` or NULL + `offsetof(struct csched_pcpu, runq_sort_last)` inside `csched_tick` / `csched_runq_sort`.
- **Duplicate search:** Commit `ea1d785a5f` ("xen/credit: fix race with schedule_cpu_rm() in csched_timer()", Jul 29 2026) added `if ( !spc ) return;` at `1591-1593` in `r44`, leaving both windows above unfixed in both `r44` and upstream `dev-qubes` (4.23-unstable). Not in `xsa-history.tsv` or `/srv/qubes-lab/tracker`.
- **Other tree (`r43`):** Worse in `r43` (`credit.c:1582-1607`), which lacks `ea1d785a5f` altogether, so `spc->tick++` (`r43` line `1589`) also dereferences `NULL` directly.
- **Variants:**
  - `xenidx.py similar r44:xen/common/sched/credit.c:csched_tick` and `xenidx.py query --tree r44 "scheduler timer callback reads per-cpu sched_priv without lock racing with schedule_cpu_rm"`: checked `core.c:s_timer_fn` (only raises `SCHEDULE_SOFTIRQ`), `credit2.c` (no per-pCPU tick timer), `rt.c:repl_timer_handler` (takes `prv->lock` via `ops` argument, does not dereference `sr->sched_priv`). Unique to `csched_tick`.
- **Optional features / parameters:**
  - `sched=credit` / credit cpupool: Qubes default is `credit2` (`trees/r44/xen/.config`: `CONFIG_SCHED_DEFAULT="credit2"`). Guests cannot change it.
- **Ratings:**
  - `defect: high` — Incomplete fix for a known hypervisor NULL-dereference crash during `schedule_cpu_rm`.
  - `trigger under Qubes defaults: low` — Requires non-default credit scheduler and dom0-only `cpupool-cpu-remove`.

---

## LEAD X44-0193-04 | xen/common/sched/credit.c:1788 | Unlocked CSCHED_PCPU(peer_cpu)->nr_runnable dereference in csched_load_balance races with schedule_cpu_rm

- **Path to the line:**
  - CPU A (balancing inside credit cpupool): `SCHEDULE_SOFTIRQ` -> `schedule()` (`xen/common/sched/core.c:2726`) -> `do_schedule()` (`core.c:2302`) -> `csched_schedule()` (`xen/common/sched/credit.c:1990`) -> `csched_load_balance()` (`credit.c:1707, 1750, 1788`).
  - CPU B (dom0 removing `peer_cpu` from that credit cpupool): `cpupool_unassign_cpu_start()` (`cpupool.c:564`: clears `peer_cpu` from `c->res_valid`) -> `cpupool_unassign_cpu_finish()` -> `schedule_cpu_rm(peer_cpu)` (`core.c:3381`: `sr->sched_priv = NULL;`, `core.c:3395` -> `free_cpu_rm_data()` -> `csched_free_pdata()` -> `xfree(pcpu)` at `credit.c:530`).
- **What goes wrong and quoted code:**
  `csched_load_balance()` snapshots `online` (`c->res_valid`) into local `workers` (`1750`), then dereferences `CSCHED_PCPU(peer_cpu)->nr_runnable` (`1788`) *before* taking `pcpu_schedule_trylock(peer_cpu)` (`1801`) and *before* re-checking `cpumask_test_cpu(peer_cpu, online)` (`1813`):
  ```c
  1750: cpumask_andnot(&workers, online, prv->idlers);
  1751: cpumask_and(&workers, &workers, &node_to_cpumask(peer_node));
  1752: __cpumask_clear_cpu(cpu, &workers);
  ...
  1788: if ( CSCHED_PCPU(peer_cpu)->nr_runnable <= 1 )
  1789: {
  1790:     TRACE_TIME(TRC_CSCHED_STEAL_CHECK, peer_cpu, /* skipp'n */ 0);
  1791:     goto next_cpu;
  1792: }
  ...
  1801: lock = pcpu_schedule_trylock(peer_cpu);
  ...
  1813: speer = cpumask_test_cpu(peer_cpu, online) ?
  1814:     csched_runq_steal(peer_cpu, cpu, snext->pri, bstep) : NULL;
  ```
  Although `schedule()` holds `rcu_read_lock(&sched_res_rculock)`, RCU protects `struct sched_resource`, not `sr->sched_priv`: `schedule_cpu_rm` clears `sr->sched_priv = NULL` (`core.c:3381`) and immediately calls `xfree(pcpu)` (`core.c:3303, 3395`, `credit.c:530`) with no RCU grace period.
  Consequences:
  - **shown:** Hypervisor NULL-pointer dereference crash at `credit.c:1788` if `schedule_cpu_rm` sets `sr->sched_priv = NULL` between line `1750` and line `1788`.
  - **shown:** Use-after-free read of freed `struct csched_pcpu` if `sr->sched_priv` is loaded before `core.c:3381` and `xfree(pcpu)` completes before reading `->nr_runnable`.
  - **inferred:** Type-confused read (or NULL deref if reassigned to `null`/`rtds`) if `peer_cpu` is assigned to a cpupool with a different scheduler before line `1788`.
- **Preconditions under Qubes defaults:** Requires a `credit` cpupool with at least 2 pCPUs and dom0 removing a pCPU while another pCPU in the pool enters `csched_load_balance`. Untrusted guests cannot create credit cpupools or remove pCPUs.
- **Decisive observation for a lab test:** While load balancing runs in a credit cpupool (2+ busy pCPUs), repeatedly remove and re-add a pCPU (`xl cpupool-cpu-remove`/`add`); observe hypervisor NULL-pointer page fault at `csched_load_balance` (`credit.c:1788`, offset of `nr_runnable` in `struct csched_pcpu`).
- **Duplicate search:** `git log -L 1785,1815:xen/common/sched/credit.c` in upstream `dev-qubes` (4.23-unstable) shows line `1788` introduced by `341450eaf7` and only trace-macro-edited in `d64693df1a` — still unfixed. Not in `xsa-history.tsv` or `/srv/qubes-lab/tracker`.
- **Other tree (`r43`):** Identical code at `r43` `xen/common/sched/credit.c:1782`.
- **Variants:**
  - `xenidx.py similar r44:xen/common/sched/credit.c:csched_load_balance` and `xenidx.py query --tree r44 "load balance reads peer cpu sched_priv runqueue count before trylock"`: checked `credit2.c:balance_load` (`2701-2883`) — iterates `prv->rql` under `read_trylock(&prv->lock)` and acquires `spin_trylock(&st.orqd->lock)` before reading peer runqueue fields (safe); `credit.c:csched_runq_steal` (`1616-1696`) runs only after `pcpu_schedule_trylock` + `online` re-check (safe).
- **Optional features / parameters:**
  - `sched=credit` / credit cpupool: Qubes default is `credit2` (`trees/r44/xen/.config`: `CONFIG_SCHED_DEFAULT="credit2"`). Guests cannot change it.
- **Ratings:**
  - `defect: high` — Unlocked NULL dereference / UAF read of `sr->sched_priv` during concurrent `schedule_cpu_rm`.
  - `trigger under Qubes defaults: low` — Requires non-default credit scheduler and dom0-only `cpupool-cpu-remove`.

---

## LEAD X44-0193-05 | xen/common/sched/credit.c:1993 | csched_schedule drops non-runnable units without decrementing nr_runnable or resetting migrated

- **Path to the line:**
  - Untrusted multi-vCPU guest (when `sched=credit` is active): vCPU 0 invokes `HYPERVISOR_vcpu_op(VCPUOP_down, vcpuid)` -> `do_vcpu_op()` (`xen/common/domain.c:2191, 2213-2214`: `test_and_set_bit(_VPF_down, &v->pause_flags)` then `vcpu_sleep_nosync(v)`). (Also reachable via `domain_pause()`.)
  - Concurrently on `sched_cpu`: `SCHEDULE_SOFTIRQ` -> `schedule()` -> `do_schedule()` -> `csched_schedule()` (`xen/common/sched/credit.c:1850, 1967-1995, 2021`).
- **What goes wrong and quoted code:**
  `csched_schedule()` selects units from `runq` (or steals from a peer pCPU via `csched_load_balance()` -> `csched_runq_steal()`) in a loop until `unit_runnable_state(snext->unit)` returns `true` (`credit.c:1862, 1967-1995, 2021`):
  ```c
  1862: bool migrated = false;
  ...
  1967: do {
  1968:     snext = __runq_elem(runq->next);
  ...
  1987:     if ( snext->pri <= CSCHED_PRI_TS_OVER
  1988:          && now - spc->last_load_balance > prv->load_balance_ratelimit ) {
  1989:         spc->last_load_balance = now;
  1990:         snext = csched_load_balance(prv, sched_cpu, snext, &migrated);
  1991:     }
  1992:     else
  1993:         __runq_remove(snext);
  1994:
  1995: } while ( !unit_runnable_state(snext->unit) );
  ...
  2021: snext->unit->migrated = migrated;
  ```
  Consequences:
  - **shown:** Permanent `spc->nr_runnable` counter leak (present in `r44` and `r43`, fixed post-4.22 in upstream `314d360390`): `__runq_remove(snext)` (`1993`) does not call `dec_nr_runnable(sched_cpu)`, and `csched_runq_steal()` (`1689`) calls `inc_nr_runnable(cpu)`. When `!unit_runnable_state(snext->unit)` drops `snext` (`1995`), the subsequent `vcpu_sleep_nosync()` -> `csched_unit_sleep()` (`1101-1112`) finds `curr_on_cpu(cpu) != unit` and `!__unit_on_runq(svc)`, so `dec_nr_runnable()` is never called. `spc->nr_runnable` permanently leaks +1 per race hit, defeating the `nr_runnable <= 1` check in `csched_load_balance` (`1788`) and, in debug builds after `2^32` leaks, tripping `ASSERT(CSCHED_PCPU(cpu)->nr_runnable >= 1)` (`credit.c:277`).
  - **shown:** Stale `migrated = true` and skipped `vcpu_move_irqs()` (unfixed in `r44`, `r43`, *and* upstream 4.23-unstable even after `314d360390`): if iteration 1 steals a unit `U` via `csched_load_balance()` (`1990` -> `csched_runq_steal()` sets `sched_set_res(U, cpu)` at `1683` and `*stolen = true` at `1820`), and `unit_runnable_state(U)` returns `false`, the loop continues with `migrated` still `true`. Iteration 2 picks an unmigrated local unit (such as `sched_idle_unit(sched_cpu)`), and line `2021` sets `snext->unit->migrated = true` on that wrong unit (causing `core.c:2430-2431` to run `vcpu_move_irqs()` on it), while `U` has moved to `sched_cpu` without ever having `U->migrated = true` set or `vcpu_move_irqs()` called (leaving any bound PIRQs on `peer_cpu`).
- **Preconditions under Qubes defaults:** Requires `sched=credit` or the guest assigned to a credit cpupool (non-default under Qubes, where `CONFIG_SCHED_DEFAULT="credit2"`). Once on `credit`, an untrusted multi-vCPU PV/PVH/HVM guest can trigger the race directly with `VCPUOP_down` / `VCPUOP_up`.
- **Decisive observation for a lab test:** On a `sched=credit` host with a 2-vCPU guest repeatedly calling `VCPUOP_down` / `VCPUOP_up` on vCPU 1, observe `nr_run` in `xl debug-keys r` growing strictly above the actual number of runnable units and remaining non-zero when the host is completely idle; with tracing enabled, observe `sched_idle_unit->migrated == true` after a stolen unit fails `unit_runnable_state`.
- **Duplicate search:** Part 1 (`dec_nr_runnable`) was fixed after Xen 4.22.0 (`r44`) in upstream `dev-qubes` (4.23-unstable) by commit `314d360390` ("xen/credit: Uncount units dropped by csched_schedule()", Nov 9 2026; referenced in `/srv/qubes-lab/tracker/work/EXP-U67-ver/logs/xen-devel-idx/2026-11.html`). Part 2 (stale `migrated = true` and skipped `vcpu_move_irqs()`) is still unfixed in upstream `dev-qubes` after `314d360390`. Not in `xsa-history.tsv`.
- **Other tree (`r43`):** Identical unfixed code (both parts) at `r43` `xen/common/sched/credit.c:1961-1989, 2015`.
- **Variants:**
  - `xenidx.py similar r44:xen/common/sched/credit.c:csched_schedule` and `xenidx.py query --tree r44 "do_schedule loop drops unit failing unit_runnable_state without updating runnable count or migrated"`: checked `credit2.c:runq_candidate` (`3497`) + `csched2_schedule` (`3741`), `rt.c:rt_schedule` (`1126-1160`), `null.c:null_schedule` (`940`) — none share either bug (`credit2` skips non-runnable entries before removal and sets `migrated` only for the final `snext`; `rt` calls `q_remove`/`replq_remove` on drop and sets `migrated` only for the final `snext`; `null` never sets `migrated = true`).
- **Optional features / parameters:**
  - `sched=credit` / credit cpupool: Qubes default is `credit2` (`trees/r44/xen/.config`: `CONFIG_SCHED_DEFAULT="credit2"`). Guests cannot change it.
  - `VCPUOP_down` / `VCPUOP_up`: enabled by default for multi-vCPU guests (`max_vcpus >= 2`; Qubes default AppVM has 2 vCPUs). Guest-invocable.
- **Ratings:**
  - `defect: medium` — Real guest-triggerable counter leak (fixed upstream post-4.22) and still-unfixed `migrated` misattribution, but causes no crash in release builds (`# CONFIG_DEBUG is not set`) and no memory corruption or isolation break.
  - `trigger under Qubes defaults: low` — Credit scheduler is inactive under Qubes defaults (`CONFIG_SCHED_DEFAULT="credit2"`).

---

## LEAD X44-0193-06 | xen/common/sched/credit.c:1935 | csched_schedule ratelimit clamps against runtime instead of tslice and uses wrong time units for CSCHED_MIN_TIMER

- **Path to the line:**
  - `SCHEDULE_SOFTIRQ` -> `schedule()` -> `do_schedule()` -> `csched_schedule()` (`xen/common/sched/credit.c:1850, 1918-1936`).
- **What goes wrong and quoted code:**
  `CSCHED_MIN_TIMER` is defined in raw microseconds (`100`) without `MICROSECS()` (`credit.c:59`, `xen/include/public/sysctl.h:797`), while `runtime`, `tslice`, and `prv->ratelimit` are `s_time_t` in nanoseconds. In addition, line `1935` compares `runtime` instead of `tslice` against `CSCHED_MIN_TIMER`:
  ```c
    59: #define CSCHED_MIN_TIMER            XEN_SYSCTL_SCHED_RATELIMIT_MIN
  ...
  1934: tslice = prv->ratelimit - runtime;
  1935: if ( unlikely(runtime < CSCHED_MIN_TIMER) )
  1936:     tslice = CSCHED_MIN_TIMER;
  ```
  Consequences:
  - **shown:** Whenever a non-yielding, non-idle unit enters `csched_schedule()` with `0 <= runtime < 100 ns` while `prv->ratelimit > 0` (default 1,000,000 ns), line `1936` overwrites `tslice` from `~1,000,000 ns` down to `100 ns` (arming `sr->s_timer` for 100 ns and causing immediate reschedule churn). Conversely, when `prv->ratelimit - runtime` is `< 100 us` (e.g., `1 ns`), `tslice` is not clamped up to `MICROSECS(100)`.
- **Preconditions under Qubes defaults:** Requires `sched=credit` or a credit cpupool (non-default under Qubes) and default `sched_ratelimit_us > 0` (default 1000 us).
- **Decisive observation for a lab test:** On a `sched=credit` host with xentrace enabled (`TRC_CSCHED_RATELIMIT`), observe `unit->next_time == 100` ns whenever `runtime < 100` ns, and `unit->next_time < 100000` ns whenever `runtime` is within 100 us of `prv->ratelimit`.
- **Duplicate search:** `git log -L 1930,1940:xen/common/sched/credit.c` in upstream `dev-qubes` (4.23-unstable) shows the bug unchanged since introduction. Not in `xsa-history.tsv` or `/srv/qubes-lab/tracker`.
- **Other tree (`r43`):** Identical code at `r43` `xen/common/sched/credit.c:59, 1928-1930`.
- **Variants:**
  - `xenidx.py similar r44:xen/common/sched/credit.c:csched_schedule` and `xenidx.py query --tree r44 "scheduler ratelimit computes remaining timeslice and clamps minimum timer"`: checked `credit2.c:csched2_runtime` (`3307-3372`) — uses `MICROSECS()` consistently and compares `if ( time < min_time ) time = min_time;` (clean).
- **Optional features / parameters:**
  - `sched=credit`: Qubes default is `credit2` (`trees/r44/xen/.config`: `CONFIG_SCHED_DEFAULT="credit2"`). Guests cannot change it.
  - `sched_ratelimit_us`: Xen default `SCHED_DEFAULT_RATELIMIT_US` (1000 us, `xen/common/sched/core.c:66`); dom0-only sysctl/boot param.
- **Ratings:**
  - `defect: low` — Functional/timer-clamping defect (wrong variable tested and wrong unit); no crash, memory corruption, or privilege boundary break.
  - `trigger under Qubes defaults: low` — Credit scheduler is inactive under Qubes defaults (`credit2`).

---

## LEAD X44-0193-07 | xen/common/sched/credit.c:2086 | csched_dump_pcpu unconditionally dereferences NULL spc on cpupool_free_cpus via schedule_dump(NULL)

- **Path to the line:**
  - Serial console `'r'` or dom0 `do_sysctl(XEN_SYSCTL_debug_keys)` with `'r'` -> `dump_runq()` (`xen/common/sched/cpupool.c:996, 1008-1012`) -> `schedule_dump(NULL)` (`xen/common/sched/core.c:3436, 3453-3457, 3477`) -> `sched_dump_cpu_state(&operations, i)` (`xen/common/sched/private.h:395`) -> `csched_dump_pcpu(&operations, i)` (`xen/common/sched/credit.c:2065, 2086-2090`).
- **What goes wrong and quoted code:**
  When any physical CPU is unassigned (`!cpumask_empty(&cpupool_free_cpus)`), `dump_runq()` calls `schedule_dump(NULL)` (`cpupool.c:1011`). `schedule_dump(NULL)` sets `sched = &operations` (the boot default scheduler) and iterates every free CPU `i` (`core.c:3453-3478`):
  ```c
  3453: else
  3454: {
  3455:     sched = &operations;
  3456:     cpus = &cpupool_free_cpus;
  3457: }
  ...
  3460: for_each_cpu (i, cpus)
  3461: {
  ...
  3477:     sched_dump_cpu_state(sched, i);
  3478: }
  ```
  Every free CPU runs `&sched_idle_ops` and has `sr->sched_priv == NULL` (`core.c:2828, 3381`). When Xen is booted with `sched=credit`, `operations.dump_cpu_state` is `csched_dump_pcpu` (`credit.c:2303`), which dereferences `spc = CSCHED_PCPU(cpu)` without checking for `NULL` (`credit.c:2086-2092`):
  ```c
  2086: spc = CSCHED_PCPU(cpu);
  2087: runq = &spc->runq;
  2088:
  2089: printk("CPU[%02d] nr_run=%d, sort=%d, sibling={%*pbl}, core={%*pbl}\n",
  2090:        cpu, spc->nr_runnable, spc->runq_sort_last,
  ```
  Consequence:
  - **shown:** 100% deterministic hypervisor NULL-pointer dereference crash (host panic) at `credit.c:2090` (`spc->nr_runnable`) whenever `'r'` (`xl debug-keys r` or serial console `'r'`) is invoked on a `sched=credit` host with at least one free CPU in `cpupool_free_cpus`.
- **Preconditions under Qubes defaults:** Requires Xen booted with `sched=credit` (non-default; Qubes uses `credit2`), at least one free CPU (`xl cpupool-cpu-remove Pool-0 <cpu>`), and dom0 triggering debug key `'r'` (`XEN_SYSCTL_debug_keys` or physical serial console). Untrusted guests cannot trigger it.
- **Decisive observation for a lab test:** Boot Xen with `sched=credit`, run `xl cpupool-cpu-remove Pool-0 1`, then run `xl debug-keys r`; observe immediate Xen NULL-pointer dereference panic inside `csched_dump_pcpu`.
- **Duplicate search:** `git log -L 2085,2095:xen/common/sched/credit.c` and `git log -L 3436,3481:xen/common/sched/core.c` in upstream `dev-qubes` (4.23-unstable) confirm both `schedule_dump(NULL)` and `csched_dump_pcpu` remain unfixed. Not in `xsa-history.tsv` or `/srv/qubes-lab/tracker`.
- **Other tree (`r43`):** Identical code at `r43` `xen/common/sched/credit.c:2080-2084` and `xen/common/sched/core.c:3416`.
- **Variants:**
  - `xenidx.py similar r44:xen/common/sched/credit.c:csched_dump_pcpu` and `xenidx.py query --tree r44 "dump_pcpu free cpu NULL sched_priv"`:
    - `xen/common/sched/null.c:null_dump_pcpu` (`956-983`): **exact same deterministic NULL-dereference variant** — reads `npc = get_sched_res(cpu)->sched_priv` (`959`) and unconditionally dereferences `npc->unit` (`969`) when booted with `sched=null` and any free CPU exists.
    - `xen/common/sched/credit2.c`: does not populate `.dump_cpu_state` (`NULL`), so unaffected under Qubes default `credit2`.
    - `xen/common/sched/rt.c:rt_dump_pcpu` (`357-372`): does not dereference `sr->sched_priv` (only reads `curr_on_cpu(cpu)`), so unaffected.
- **Optional features / parameters:**
  - `sched=credit`: Qubes default is `credit2` (`trees/r44/xen/.config`: `CONFIG_SCHED_DEFAULT="credit2"`). Guests cannot change it.
  - `XEN_SYSCTL_debug_keys`: dom0-only (`xsm_sysctl(XSM_PRIV)`).
- **Ratings:**
  - `defect: high` — 100% deterministic hypervisor NULL-pointer crash on `xl debug-keys r` (plus identical variant in `null_dump_pcpu`, rooted in `schedule_dump(NULL)` passing `&operations` for `cpupool_free_cpus`).
  - `trigger under Qubes defaults: low` — Requires non-default `sched=credit` boot option, a free CPU, and dom0-only debug key `'r'`.
