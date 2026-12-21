# Findings for chunk X44-0295 (`xen/common/sched/null.c`)

All 28 functions in `xen/common/sched/null.c` remain in class **D0** under Qubes OS defaults (`CONFIG_SCHED_DEFAULT="credit2"`, `CONFIG_XSM` unset): no untrusted qube, stub domain, or driver domain can instantiate the `null` scheduler or reach any function in this file without dom0 explicitly booting with `sched=null` or creating a `null` cpupool via `XEN_SYSCTL_CPUPOOL_OP_CREATE`.

Therefore, none of the leads below is a security issue under Qubes OS defaults. All five are reported as **`code-note`** leads because each is a clear memory-safety defect (use-after-free, linked-list corruption, or NULL-pointer dereference) reachable when dom0 enables the `null` scheduler.

---

## LEAD X44-0295-01 | xen/common/sched/null.c:421 | code-note: unit_deassign() steals a unit from prv->waitq and calls unit_assign() without acquiring the unit's schedule lock, causing use-after-free with null_unit_remove()

- **Kind:** `code-note` (memory-safety defect, not security under Qubes OS defaults).
- **Path:**
  - Activation (dom0 only): boot parameter `sched=null` (`xen/common/sched/core.c:3047-3062`) OR `do_sysctl()` (`xen/common/sysctl.c:45`, `xsm_sysctl(XSM_PRIV)`) -> `cpupool_do_sysctl()` (`xen/common/sched/cpupool.c:836`, `XEN_SYSCTL_CPUPOOL_OP_CREATE` with `XEN_SCHEDULER_NULL`) -> `cpupool_create()` (`cpupool.c:327`) -> `scheduler_alloc()` (`core.c:3405`).
  - Thread 1 (deassigning `unit_A` on `P0`): `null_unit_sleep()` (`null.c:668` <- `vcpu_sleep_nosync()` `core.c:955`), `null_unit_migrate()` (`null.c:719` <- `sched_unit_move_locked()` `core.c:1067`), or `null_unit_remove()` (`null.c:559` <- `sched_destroy_vcpu()` `core.c:867`) -> `unit_deassign(prv, unit_A)` (`null.c:373-432`, holding only `lock(P0)` and `prv->waitq_lock`).
  - Thread 2 (removing `unit_W` parked on `prv->waitq` with `unit_W->res == P1`, `P1 != P0`): `complete_domain_destroy()` (`xen/common/domain.c:1504`, RCU callback) -> `sched_destroy_vcpu()` (`core.c:867`) -> `null_unit_remove(ops, unit_W)` (`null.c:524-565`, holding `lock(P1)`), OR `cpupool_move_domain_locked()` -> `sched_move_domain()` (`core.c:780`) -> `null_unit_remove(ops, unit_W)`.
- **Defect and quoted code:**
  In `unit_deassign()` (`xen/common/sched/null.c:404-429`), when a pCPU `cpu` (`P0`) becomes free, `unit_deassign()` locks `prv->waitq_lock`, scans `prv->waitq` for a matching waiting unit `wvc`, and immediately unlinks and assigns `wvc->unit` to `P0` **without acquiring `wvc->unit`'s current schedule lock (`lock(P1)`)**:
  ```c
  404:     spin_lock(&prv->waitq_lock);
  ...
  419:             if ( unit_check_affinity(wvc->unit, cpu, bs) )
  420:             {
  421:                 list_del_init(&wvc->waitq_elem);
  422:                 unit_assign(prv, wvc->unit, cpu);
  423:                 cpu_raise_softirq(cpu, SCHEDULE_SOFTIRQ);
  424:                 spin_unlock(&prv->waitq_lock);
  425:                 return true;
  426:             }
  ```
  `unit_assign()` (`null.c:351-352`) sets `npc(P0)->unit = wvc->unit` and overwrites `wvc->unit->res = get_sched_res(P0)` and `v->processor = P0` without holding `lock(P1)`.

  Concurrently, `null_unit_remove()` (`null.c:535-562`) acquires `lock(P1)` and tests `!list_empty(&nvc->waitq_elem)` **outside `prv->waitq_lock`** at line 547:
  ```c
  535:     lock = unit_schedule_lock_irq(unit);
  ...
  547:     if ( unlikely(!list_empty(&nvc->waitq_elem)) )
  548:     {
  549:         spin_lock(&prv->waitq_lock);
  550:         list_del_init(&nvc->waitq_elem);
  551:         spin_unlock(&prv->waitq_lock);
  552:
  553:         goto out;
  554:     }
  ```
  If Thread 2 evaluates line 547 as `true` and spins at line 549 while Thread 1 executes lines 421-424:
  1. Thread 1 assigns `unit_W` to `P0` (`npc(P0)->unit = unit_W`, `unit_W->res = P0`) and raises `SCHEDULE_SOFTIRQ` on `P0`.
  2. Thread 2 acquires `prv->waitq_lock`, performs a no-op `list_del_init()`, unlocks `prv->waitq_lock`, and executes `goto out;`, completely skipping `unit_deassign()`.
  3. At line 562, `unit_schedule_unlock_irq(lock, unit_W)` hits `ASSERT(lock == get_sched_res(cpu)->schedule_lock)` in debug builds; in release builds (`NDEBUG`), it unlocks `lock(P1)` and returns.
  4. `sched_destroy_vcpu()` (`core.c:868-869`) immediately frees `unit_W->priv` (`xfree(nvc)`) and `unit_W` (`xfree(unit_W)`), and `complete_domain_destroy()` frees `struct vcpu` and `struct domain` (or `sched_move_domain_cleanup()` at `core.c:843` frees `old_units` and `old_domdata`).
  5. `P0` handles the pending `SCHEDULE_SOFTIRQ` in `null_schedule()` (`null.c:857,939`), loading the freed `npc->unit` pointer and dereferencing freed `struct sched_unit` / `struct vcpu` / `struct domain` memory (**use-after-free**).

  The reverse interleaving (Thread 1 finishes line 421 before Thread 2 checks line 547, after Thread 2 already locked `P1`) causes Thread 2 to read `cpu = sched_unit_master(unit_W)` (`P0`) and call `unit_deassign(prv, unit_W)` on `P0` without holding `lock(P0)`. The same missing lock in `unit_deassign()` also races `null_unit_sleep()` (`null.c:661-668`, leaving an offline unit assigned to `P0`, which `null_unit_remove()` at line 538 later skips deassigning on destroy -> UAF), `null_unit_wake()` (`null.c:583-640`, dual assignment or `unit->res` mutation under `vcpu_wake()`'s lock), and `null_unit_migrate()` (`null.c:751-785`, dual pCPU assignment or simultaneous assignment and waitqueue membership).
- **Preconditions under Qubes defaults:**
  - `CONFIG_SCHED_NULL=y` (default in Qubes `xen/.config`), but `CONFIG_SCHED_DEFAULT="credit2"` (default: `null` is inactive).
  - Requires dom0 to boot with `sched=null` or create a `null` cpupool via `XEN_SYSCTL_CPUPOOL_OP_CREATE` with at least 2 pCPUs and oversubscribed online units (so a unit is parked on `prv->waitq`), and concurrently destroy/move that unit while another unit on a different pCPU deassigns.
  - Note: in commit `d13dfb02aa`, `null_schedule()` added `pcpu_schedule_trylock(sched_unit_master(wvc->unit))` to avoid racing `vcpu_wake()`, but `unit_deassign()` was never updated with any unit lock synchronization.
- **Decisive observation for a lab test:** On a Xen host with a 2+ pCPU `null` cpupool and an oversubscribed unit `unit_W` on `prv->waitq` (`unit_W->res == P1`), concurrently destroying or moving `unit_W`'s domain while offlining/migrating/destroying `unit_A` on `P0` triggers either `ASSERT(lock == get_sched_res(cpu)->schedule_lock)` in `null_unit_remove()` (debug build) or a lingering `npc(P0)->unit == unit_W` after `sched_destroy_vcpu()` frees `unit_W`, faulting in `null_schedule()` on `P0` (release build).
- **Duplicate search:**
  - Newest upstream (`dev-qubes` / `/srv/qubes-lab/repos/xen`): `git log -L 405,432:xen/common/sched/null.c` shows lines 404-432 unchanged since `eda016b817` (`xen/sched: make null scheduler vcpu agnostic`). Not fixed upstream.
  - `xsa-history.tsv`: no XSAs recorded for `xen/common/sched/null.c`.
  - Tracker (`/srv/qubes-lab/tracker/`): no prior finding or lead on `unit_deassign()`.
- **Other tree (`r43`):** Identical code (`r43` `xen/common/sched/null.c` differs from `r44` only by a 2-line header comment; lines are shifted +2 in `r43`, i.e., `423-425`).
- **Variants (`xenidx.py`):**
  - `xenidx.py similar r44:xen/common/sched/null.c:unit_deassign` returned `null_unit_remove` (0.9127), `unit_assign` (0.8628), `null_unit_wake` (0.8309), `null_unit_sleep` (0.8280), `sched_free_unit_mem` (0.8157), `sched_free_unit` (0.8131), `null_unit_insert` (0.8037).
  - `xenidx.py query --tree r44 "waitqueue element removed and reassigned to another pcpu without taking unit schedule lock"` returned `null_unit_wake` (0.7575), `check_wakeup_from_wait` (0.7494), `unit_deassign` (0.7385), `csched2_unit_wake` (0.7344).
  - Checked: `null_schedule()` (`null.c:902`) is the other waitqueue consumer in `null.c` and has its own stale-CPU trylock race (reported separately as `X44-0295-02`); `credit`, `credit2`, and `rt` do not share `null`'s `prv->waitq` assignment design.
- **Ratings:**
  - `defect: high` — missing schedule lock on a waitqueue-promoted unit causes a hypervisor use-after-free on `struct sched_unit` / `struct null_unit` / `struct vcpu` / `struct domain` in release builds.
  - `trigger under Qubes defaults: low` — unreachable under Qubes OS defaults (`CONFIG_SCHED_DEFAULT="credit2"`); requires dom0 to opt into `sched=null` or create a `null` cpupool and oversubscribe pCPUs.

---

## LEAD X44-0295-02 | xen/common/sched/null.c:902 | code-note: null_schedule() calls pcpu_schedule_trylock(sched_unit_master(wvc->unit)) without rechecking unit->res, racing null_unit_migrate() and causing use-after-free with null_unit_remove()

- **Kind:** `code-note` (memory-safety defect, not security under Qubes OS defaults).
- **Path:**
  - Activation (dom0 only): boot parameter `sched=null` (`core.c:3047-3062`) or `XEN_SYSCTL_CPUPOOL_OP_CREATE` with `XEN_SCHEDULER_NULL` (`sysctl.c:45` -> `cpupool.c:836`).
  - Thread 1 (free pCPU `P0`): `SCHEDULE_SOFTIRQ` -> `schedule()` -> `do_schedule()` (`core.c:2302`) -> `null_schedule()` (`null.c:814-946`, holding `lock(P0)` and `prv->waitq_lock`).
  - Thread 2 (migrating `wvc->unit` from `P1` to busy `P2`): `vcpu_set_hard_affinity()` / `cpu_disable_scheduler()` -> `sched_unit_migrate_finish()` (`core.c:1195`) -> `sched_unit_move_locked()` (`core.c:1067`) -> `null_unit_migrate()` (`null.c:685-786`, holding `lock(P1)` and `lock(P2)`).
  - Thread 3 (removing `wvc->unit` after it moved to `P2`): `complete_domain_destroy()` (`domain.c:1504`) -> `sched_destroy_vcpu()` (`core.c:867`) -> `null_unit_remove()` (`null.c:524-565`, holding `lock(P2)`), or `sched_move_domain()` (`core.c:780`).
- **Defect and quoted code:**
  In `null_schedule()` (`xen/common/sched/null.c:902-917`), while holding `lock(P0)` and `prv->waitq_lock`, the scheduler tries to lock `wvc->unit`'s current schedule lock before reassigning it to `P0`:
  ```c
  902:                     lock = pcpu_schedule_trylock(sched_unit_master(wvc->unit));
  ...
  909:                     ASSERT(lock != get_sched_res(sched_cpu)->schedule_lock);
  910:
  911:                     if ( lock ) {
  912:                         unit_assign(prv, wvc->unit, sched_cpu);
  913:                         list_del_init(&wvc->waitq_elem);
  914:                         prev->next_task = wvc->unit;
  915:                         spin_unlock(lock);
  916:                         goto unlock;
  917:                     }
  ```
  `pcpu_schedule_trylock(unsigned int cpu)` (`xen/common/sched/private.h:285-295`) takes `cpu` by value and only rechecks `lock == get_sched_res(cpu)->schedule_lock`; it does **not** recheck `sched_unit_master(wvc->unit) == cpu` after locking (there is no `unit_schedule_trylock()`).

  Meanwhile, `null_unit_migrate()` (`null.c:765-785`) releases `prv->waitq_lock` at line 773 and then updates `unit->res` at line 785 **outside `prv->waitq_lock`**:
  ```c
  765:         spin_lock(&prv->waitq_lock);
  766:         if ( list_empty(&nvc->waitq_elem) )
  767:         {
  768:             list_add_tail(&nvc->waitq_elem, &prv->waitq);
  ...
  772:         }
  773:         spin_unlock(&prv->waitq_lock);
  774:     }
  ...
  784:  out:
  785:     sched_set_res(unit, get_sched_res(new_cpu));
  ```
  Interleaving:
  1. `wvc->unit` is on `prv->waitq` with `unit->res == P1`. Thread 2 runs `null_unit_migrate(ops, wvc->unit, P2)` (where `P2` is busy), finishes lines 765-773, and releases `prv->waitq_lock` while still before line 785.
  2. Thread 1 (`null_schedule()` on `P0`) acquires `prv->waitq_lock` and evaluates the argument `sched_unit_master(wvc->unit)`, reading `P1`.
  3. Thread 2 executes `sched_set_res(wvc->unit, get_sched_res(P2))` at line 785, and `sched_unit_migrate_finish()` unlocks `lock(P1)` and `lock(P2)`.
  4. Thread 1 enters `pcpu_schedule_trylock(P1)`, which succeeds and locks `lock(P1)`, even though `wvc->unit->res` is now `P2` (unlocked).
  5. Thread 3 (`null_unit_remove()` for `wvc->unit`) acquires `unit_schedule_lock_irq(wvc->unit)` (`lock(P2)`), checks `!list_empty(&nvc->waitq_elem)` at line 547 (`true`), and blocks on `prv->waitq_lock`.
  6. Thread 1 calls `unit_assign(prv, wvc->unit, P0)`, `list_del_init(&wvc->waitq_elem)`, sets `prev->next_task = wvc->unit`, unlocks `lock(P1)` and `prv->waitq_lock`, and context-switches `P0` onto `wvc->unit` (`core.c:2309`).
  7. Thread 3 acquires `prv->waitq_lock`, performs a no-op `list_del_init()`, skips `unit_deassign()`, returns to `sched_destroy_vcpu()` (`core.c:868-869`), and frees `wvc` and `wvc->unit` while `P0` is actively running `wvc->unit` (**use-after-free**).
- **Preconditions under Qubes defaults:**
  - `CONFIG_SCHED_NULL=y`, `CONFIG_SCHED_DEFAULT="credit2"` (default: `null` is inactive).
  - Requires dom0 to enable `sched=null` or create a 3+ pCPU `null` cpupool, have an oversubscribed unit on `prv->waitq`, and race migration (`vcpu_set_hard_affinity` or CPU removal) with `null_schedule()` on a free pCPU and `null_unit_remove()`.
- **Decisive observation for a lab test:** Instrumenting or stressing concurrent `vcpu_set_hard_affinity()` (moving a queued unit between busy pCPUs) and domain destroy/cpupool move while another pCPU is free in a `null` cpupool allows `pcpu_schedule_trylock()` at `null.c:902` to return a lock whose CPU no longer matches `sched_unit_master(wvc->unit)` at line 911, leading to `ASSERT(lock == get_sched_res(cpu)->schedule_lock)` in `null_unit_remove()` (debug) or use-after-free of `wvc->unit` on `P0` (release).
- **Duplicate search:**
  - Newest upstream (`dev-qubes` / `/srv/qubes-lab/repos/xen`): `git log -L 890,925:xen/common/sched/null.c` shows line 902 unchanged since `d13dfb02aa` (`sched: fix dom0less boot with the null scheduler`). Not fixed upstream.
  - `xsa-history.tsv`: no XSAs recorded for `xen/common/sched/null.c`.
  - Tracker (`/srv/qubes-lab/tracker/`): no prior finding or lead on `null_schedule()` trylock TOCTOU.
- **Other tree (`r43`):** Identical code (`r43` lines shifted +2, i.e., `904`).
- **Variants (`xenidx.py`):**
  - `xenidx.py similar r44:xen/common/sched/null.c:null_schedule` returned `null_unit_wake` (0.8655), `null_unit_insert` (0.8351), `null_unit_sleep` (0.8139), `sched_idle_schedule` (0.7959), `unit_deassign` (0.7868), `null_unit_migrate` (0.7765).
  - `xenidx.py query --tree r44 "pcpu_schedule_trylock sched_unit_master stale cpu after migrate"` returned `sched_unit_master` (0.7787), `sched_unit_move_locked` (0.7749), `sched_lock` (0.7550), `sched_unit_migrate_finish` (0.7527).
  - Checked: no other scheduler in `xen/common/sched/` calls `pcpu_schedule_trylock(sched_unit_master(...))`; `pcpu_schedule_trylock` is only used on fixed CPU indices in `credit2.c` / `credit.c` (`runq` stealing).
- **Ratings:**
  - `defect: high` — stale-CPU trylock race lets `null_schedule()` assign and context-switch into a `sched_unit` concurrently freed by `sched_destroy_vcpu()` (use-after-free).
  - `trigger under Qubes defaults: low` — unreachable under Qubes OS defaults (`CONFIG_SCHED_DEFAULT="credit2"`); requires dom0 to opt into `null` scheduler and hit a multi-CPU race during migration + teardown.

---

## LEAD X44-0295-03 | xen/common/sched/null.c:480 | code-note: null_unit_insert() uses stale cached cpu and npc across spin_unlock/unit_schedule_lock, allowing unlocked npc/scratch writes, dual-pCPU assignment UAF, and prv->waitq list corruption

- **Kind:** `code-note` (memory-safety defect, not security under Qubes OS defaults).
- **Path:**
  - Activation (dom0 only): `do_sysctl()` (`sysctl.c:45`, `XSM_PRIV`) -> `cpupool_do_sysctl()` (`cpupool.c:961`, `XEN_SYSCTL_CPUPOOL_OP_MOVEDOMAIN`) -> `cpupool_move_domain_locked()` (`cpupool.c:389`) -> `sched_move_domain()` (`core.c:836`) -> `sched_insert_unit()` -> `null_unit_insert()` (`null.c:458-522`, holding `cpupool_lock` and `domain_pause(d)`).
  - Concurrent thread (dom0): `do_domctl()` (`XEN_DOMCTL_setvcpuaffinity`, holds `domctl_lock`, NOT `cpupool_lock` or `sysctl_lock`) -> `vcpu_affinity_domctl()` (`core.c:1718`) -> `vcpu_set_hard_affinity()` / `vcpu_set_affinity()` (`core.c:1370-1418`, does not check `pause_count`) -> `sched_unit_migrate_finish()` (`core.c:1195`, runs immediately because `unit->is_running == false` on a paused domain) -> `null_unit_migrate()` (`null.c:685-786`).
- **Defect and quoted code:**
  In `null_unit_insert()` (`xen/common/sched/null.c:477-519`), `cpu` and `npc` are loaded **before** releasing `lock` and calling `unit_schedule_lock(unit)`, and are **never reloaded** after reacquiring the lock:
  ```c
  477:  retry:
  478:     sched_set_res(unit, pick_res(prv, unit));
  479:     cpu = sched_unit_master(unit);
  480:     npc = get_sched_res(cpu)->sched_priv;
  481:
  482:     spin_unlock(lock);
  483:
  484:     lock = unit_schedule_lock(unit);
  485:
  486:     cpumask_and(cpumask_scratch_cpu(cpu), unit->cpu_hard_affinity,
  487:                 cpupool_domain_master_cpumask(unit->domain));
  488:
  489:     /* If the pCPU is free, we assign unit to it */
  490:     if ( likely(npc->unit == NULL) )
  491:     {
  ...
  496:         unit_assign(prv, unit, cpu);
  497:     }
  ...
  513:         spin_lock(&prv->waitq_lock);
  514:         list_add_tail(&nvc->waitq_elem, &prv->waitq);
  ```
  In `sched_move_domain()` (`core.c:787-836`), `d->cpupool = c`, `d->sched_priv = domdata`, `v->sched_unit = unit`, and `d->sched_unit_list = new_units` are already published before `sched_insert_unit(c->sched, unit)` runs on online units. If `vcpu_set_affinity()` runs in the unlocked window between line 482 (`spin_unlock(lock)`) and line 484 (`lock = unit_schedule_lock(unit)`):
  1. `vcpu_set_affinity()` -> `null_unit_migrate()` migrates `unit` from `P1` (`cpu`) to another pCPU `P2`, setting `unit->res = get_sched_res(P2)` and either assigning `npc(P2)->unit = unit` or inserting `nvc->waitq_elem` onto `prv->waitq`.
  2. Line 484 (`lock = unit_schedule_lock(unit)`) then acquires `lock(P2)`, while `cpu` remains `P1` and `npc` remains `get_sched_res(P1)->sched_priv` (**`lock(P1)` is not held**).
  3. Line 486 writes `cpumask_scratch_cpu(P1)` without holding `lock(P1)` (data race on `P1`'s scratch cpumask).
  4. If `npc(P1)->unit == NULL`, line 496 calls `unit_assign(prv, unit, P1)` without holding `lock(P1)`, leaving `unit` **simultaneously assigned to both `P1` and `P2`** (or assigned to `P1` while already linked on `prv->waitq`). Later, `null_unit_remove()` only deassigns `unit` from one pCPU, leaving a dangling `npc->unit` pointer on the other pCPU after `sched_destroy_vcpu()` frees `unit` (**use-after-free**).
  5. If `npc(P1)->unit != NULL` and no free pCPU exists, line 514 calls `list_add_tail(&nvc->waitq_elem, &prv->waitq)` without checking `list_empty(&nvc->waitq_elem)`: if `null_unit_migrate()` already added `nvc->waitq_elem` to `prv->waitq`, this **corrupts `prv->waitq`'s doubly-linked list** (creating a cycle that causes an infinite loop under `prv->waitq_lock` in `unit_deassign()` / `null_schedule()` / `null_dump()`).
- **Preconditions under Qubes defaults:**
  - `CONFIG_SCHED_NULL=y`, `CONFIG_SCHED_DEFAULT="credit2"` (default: `null` is inactive).
  - Requires dom0 to move a domain with online vCPUs into a `null` cpupool (`XEN_SYSCTL_CPUPOOL_OP_MOVEDOMAIN`) concurrently with `XEN_DOMCTL_setvcpuaffinity` on the same domain.
- **Decisive observation for a lab test:** Running concurrent `xl cpupool-migrate` into a `null` cpupool and `xl vcpu-pin` on the same domain produces either dual assignment (`npc(P1)->unit == unit` and `npc(P2)->unit == unit`, leading to UAF on destroy) or a corrupted `prv->waitq` list loop when `nvc->waitq_elem` is inserted twice at `null.c:514`.
- **Duplicate search:**
  - Newest upstream (`dev-qubes` / `/srv/qubes-lab/repos/xen`): `git log -L 470,520:xen/common/sched/null.c` shows `npc` was added before `spin_unlock(lock)` in `458d323090` (`xen/sched: replace null scheduler percpu-variable with pdata hook`) and `cpu` has been cached across the unlock since `d671da3be3`. Not fixed upstream.
  - `xsa-history.tsv`: no XSAs recorded for `xen/common/sched/null.c`.
  - Tracker (`/srv/qubes-lab/tracker/`): no prior finding or lead on `null_unit_insert()`.
- **Other tree (`r43`):** Identical code (`r43` lines shifted +2, i.e., `481-516`).
- **Variants (`xenidx.py`):**
  - `xenidx.py similar r44:xen/common/sched/null.c:null_unit_insert` returned `null_unit_wake` (0.8648), `csched_unit_insert` (0.8550), `csched2_unit_insert` (0.8483), `sched_insert_unit` (0.8444), `null_unit_sleep` (0.8412), `unit_assign` (0.8393), `rt_unit_insert` (0.8384).
  - `xenidx.py query --tree r44 "sched_set_res unlock and reacquire unit_schedule_lock with cached pcpu pointer"` returned `sched_lock` (0.8043), `sched_set_res` (0.7988), `csched_switch_sched` (0.7982), `set_sched_res` (0.7975).
  - Checked: `csched_unit_insert` (`credit.c:1037-1048`), `csched2_unit_insert` (`credit2.c:3230-3241`), and `rt_unit_insert` (`rt.c:914-930`) all re-derive the CPU/runqueue **after** reacquiring `unit_schedule_lock_irq(unit)` and check runqueue membership before inserting. Only `null_unit_insert()` caches `cpu`/`npc` across the unlock/relock and omits the membership check.
- **Ratings:**
  - `defect: medium` — clear memory-safety bug (unlocked `npc`/`cpumask_scratch` access, dual-pCPU assignment UAF, and `prv->waitq` list corruption), but requires a narrow race between two dom0 toolstack operations (`MOVEDOMAIN` and `setvcpuaffinity`).
  - `trigger under Qubes defaults: low` — unreachable under Qubes OS defaults (`CONFIG_SCHED_DEFAULT="credit2"`); requires dom0 to create a `null` cpupool and race cpupool migration against vCPU pinning.

---

## LEAD X44-0295-04 | xen/common/sched/null.c:1006 | code-note: null_dump() walks for_each_sched_unit(ndom->dom, unit) without synchronization against sched_init_vcpu() and sched_destroy_vcpu(), causing NULL-pointer dereference and use-after-free

- **Kind:** `code-note` (memory-safety defect, not security under Qubes OS defaults).
- **Path:**
  - Activation (dom0 only): boot with `sched=null` or create a `null` cpupool (`XEN_SYSCTL_CPUPOOL_OP_CREATE`).
  - Thread 1 (dom0 debug key `'r'`): serial console `'r'` or `do_sysctl()` (`XEN_SYSCTL_debug_keys`, `xsm_sysctl(XSM_PRIV)`) -> `dump_runq()` (`cpupool.c:1019`, holds `cpupool_lock`) -> `schedule_dump(c)` (`core.c:3451`, holds `rcu_read_lock(&sched_res_rculock)`) -> `null_dump()` (`null.c:985-1038`, holds `prv->lock`).
  - Thread 2a (vCPU creation): `XEN_DOMCTL_max_vcpus` (`domctl_lock`, does NOT hold `cpupool_lock` or `prv->lock`) -> `vcpu_create()` (`domain.c:503`) -> `sched_init_vcpu()` (`core.c:559-584`).
  - Thread 2b (vCPU teardown): `complete_domain_destroy()` (`domain.c:1504`, RCU callback; holds neither `cpupool_lock` nor `prv->lock`) -> `sched_destroy_vcpu()` (`core.c:867-869`), or `vcpu_create()` error path (`domain.c:529`).
- **Defect and quoted code:**
  In `null_dump()` (`xen/common/sched/null.c:998-1019`), `prv->ndom` holds every domain in the `null` cpupool from `sched_init_domain()` (`domain_create`) until `sched_destroy_domain()` (`complete_domain_destroy`, `domain.c:1514`, after all vCPUs have been destroyed). `null_dump()` walks `d->sched_unit_list` directly:
  ```c
  1006:         for_each_sched_unit( ndom->dom, unit )
  1007:         {
  1008:             struct null_unit * const nvc = null_unit(unit);
  1009:             spinlock_t *lock;
  1010:
  1011:             lock = unit_schedule_lock(unit);
  1012:
  1013:             printk("\t%3d: ", ++loop);
  1014:             dump_unit(prv, nvc);
  1015:             printk("\n");
  1016:
  1017:             unit_schedule_unlock(lock, unit);
  1018:         }
  ```
  Two unsynchronized windows cause memory-safety failures:
  1. **NULL-pointer dereference during `sched_init_vcpu()` (`core.c:559-584`):** `sched_alloc_unit(v)` allocates a zeroed `struct sched_unit` (`unit->res == NULL`, `unit->priv == NULL`) and immediately inserts it into `d->sched_unit_list` (`core.c:506`) before `sched_set_res()` (`core.c:582`) and `unit->priv = sched_alloc_udata()` (`core.c:584`). If `null_dump()` walks `d->sched_unit_list` in that window, `unit_schedule_lock(unit)` at line 1011 dereferences `unit->res->master_cpu` (`NULL`), or `dump_unit(prv, nvc)` at line 1014 (`null.c:951`) dereferences `nvc->unit` (`NULL`).
  2. **Use-after-free during `sched_destroy_vcpu()` (`core.c:867-869`):** Before `sched_destroy_domain()` removes `ndom` from `prv->ndom`, `sched_destroy_vcpu()` calls `sched_free_udata(..., unit->priv)` (`xfree(nvc)`, leaving `unit->priv` dangling) and `sched_free_unit(unit, v)` (`core.c:400-440`, unlinking `unit` from `d->sched_unit_list` and immediately calling `xfree(unit)` without RCU, `cpupool_lock`, or `prv->lock`). If `null_dump()` concurrently traverses `d->sched_unit_list`, it dereferences freed `unit`, `unit->next_in_list`, and freed `nvc` in `unit_schedule_lock()` and `dump_unit()`.
- **Preconditions under Qubes defaults:**
  - `CONFIG_SCHED_NULL=y`, `CONFIG_SCHED_DEFAULT="credit2"` (default: `null` is inactive).
  - Requires dom0 to trigger debug key `'r'` (`xl debug-keys r` or serial console) concurrently with domain vCPU creation (`XEN_DOMCTL_max_vcpus`) or destruction (`complete_domain_destroy()`) in a `null` cpupool.
- **Decisive observation for a lab test:** Repeatedly triggering `xl debug-keys r` while creating and destroying domains in a `null` cpupool faults on a NULL dereference (`unit->res` or `nvc`) or reads freed/poisoned `unit`/`nvc` memory in `null_dump()` / `dump_unit()`.
- **Duplicate search:**
  - Newest upstream (`dev-qubes` / `/srv/qubes-lab/repos/xen`): `git log -L 995,1020:xen/common/sched/null.c` shows lines 1006-1018 unchanged since `eda016b817`. Not fixed upstream.
  - `xsa-history.tsv`: no XSAs recorded for `xen/common/sched/null.c`.
  - Tracker (`/srv/qubes-lab/tracker/`): no prior finding for `null_dump()`; sibling finding in `rt_dump()` (`xen/common/sched/rt.c:421`) was reported in lane `XF44-0296` (`LEAD X44-0296-03`).
- **Other tree (`r43`):** Identical code (`r43` lines shifted +2, i.e., `1008-1019`).
- **Variants (`xenidx.py`):**
  - `xenidx.py similar r44:xen/common/sched/null.c:null_dump` returned `null_dump_pcpu` (0.8972), `dump_unit` (0.8546), `csched_dump` (0.8156), `csched2_dump` (0.7925), `schedule_dump` (0.7776), `dump_runq` (0.7765).
  - `xenidx.py query --tree r44 "for_each_sched_unit in dump settings without locking against vcpu destroy"` returned `sched_free_unit` (0.7596), `dump_unit` (0.7469), `sched_destroy_vcpu` (0.7304).
  - Checked: `csched2_dump()` (`credit2.c:3887`) and `rt_dump()` (`rt.c:421`, `X44-0296-03`) share the exact same unsynchronized `for_each_sched_unit()` traversal (affecting the default `credit2` scheduler as well, though still triggered only by dom0 debug key `'r'`). `csched_dump()` (`credit.c:2161`) instead walks `sdom->active_unit` protected by `prv->lock` and is not affected.
- **Ratings:**
  - `defect: medium` — real NULL-pointer dereference and use-after-free in `null_dump()`, triggered only by racing a dom0 diagnostic debug key (`'r'`) against vCPU creation/teardown.
  - `trigger under Qubes defaults: low` — unreachable under Qubes OS defaults (`CONFIG_SCHED_DEFAULT="credit2"`); requires dom0 `null` cpupool plus concurrent `debug-keys r`.

---

## LEAD X44-0295-05 | xen/common/sched/null.c:969 | code-note: null_dump_pcpu() unconditionally dereferences NULL sched_priv on cpupool_free_cpus via schedule_dump(NULL) when booted with sched=null (duplicate of XV-020 V-020-04 / fixed upstream in f38e8cb85a)

- **Kind:** `code-note` (memory-safety defect, not security under Qubes OS defaults; **duplicate of `XV-020` `V-020-04`**, fixed upstream in `xen/common/sched/core.c` commit `f38e8cb85a`).
- **Path:**
  - Activation (dom0 only): boot with `sched=null` (`core.c:3047-3054`, setting global `operations = sched_null_def`), leave at least one pCPU in `cpupool_free_cpus` (e.g., via `xl cpupool-cpu-remove Pool-0 <cpu>`, where `schedule_cpu_rm()` at `core.c:3380-3381` sets `sr->scheduler = &sched_idle_ops` and `sr->sched_priv = NULL`), then trigger debug key `'r'` (serial console or `XEN_SYSCTL_debug_keys`, `xsm_sysctl(XSM_PRIV)`): `dump_runq()` (`cpupool.c:1011`) -> `schedule_dump(NULL)` (`core.c:3455-3456, 3477`, sets `sched = &operations; cpus = &cpupool_free_cpus;`) -> `sched_dump_cpu_state(&operations, i)` -> `null_dump_pcpu(&operations, i)` (`null.c:956-983`).
- **Defect and quoted code:**
  In `null_dump_pcpu()` (`xen/common/sched/null.c:959-970`), `npc` is read from `get_sched_res(cpu)->sched_priv` (which is `NULL` for every free CPU in `cpupool_free_cpus`) and dereferenced unconditionally at line 969:
  ```c
  959:     const struct null_pcpu *npc = get_sched_res(cpu)->sched_priv;
  ...
  969:     if ( npc->unit != NULL )
  970:         printk(", unit=%pdv%d", npc->unit->domain, npc->unit->unit_id);
  ```
  In both `r44` (Xen 4.22.0) and `r43` (Xen 4.19.6-9), `schedule_dump(NULL)` invokes `&operations`'s `.dump_cpu_state` callback (`null_dump_pcpu`) on free CPUs, causing a 100% deterministic NULL-pointer dereference and hypervisor crash.
- **Preconditions under Qubes defaults:**
  - `CONFIG_SCHED_NULL=y`, `CONFIG_SCHED_DEFAULT="credit2"` (default: `operations` is `sched_credit2_def`, which sets `.dump_cpu_state = NULL`).
  - Requires dom0 to boot with `sched=null`, have at least one free CPU in `cpupool_free_cpus`, and invoke debug key `'r'`.
- **Decisive observation for a lab test:** Booting `r44` (4.22.0) or `r43` (4.19.6-9) with `sched=null`, running `xl cpupool-cpu-remove Pool-0 <cpu>`, and triggering `xl debug-keys r` immediately crashes Xen with a page fault at `0x0` in `null_dump_pcpu()`.
- **Duplicate search:**
  - Newest upstream (`dev-qubes` / `/srv/qubes-lab/repos/xen`): **fixed upstream** by commit `f38e8cb85a` (`xen/sched: fix schedule_dump() handling of free cpus`, 29 Jul 2026; backported to `stable-4.22` as `fe13e27783` in 4.22.1), which changes `schedule_dump(NULL)` in `xen/common/sched/core.c:3455` from `sched = &operations` to `sched = &sched_idle_ops` (explicitly naming `credit` and `null` in the commit message). Note `null_dump_pcpu()` itself is unchanged in `dev-qubes`, but its caller no longer passes free CPUs to it.
  - `xsa-history.tsv`: no XSAs recorded for `xen/common/sched/null.c`.
  - Tracker (`/srv/qubes-lab/tracker/`): **already recorded** as `XV-020` `LEAD V-020-04` (`work/XV-020/VARIANTS.md:34`, variant of `XF44-0193` `LEAD X44-0193-07` in `csched_dump_pcpu`).
- **Other tree (`r43`):** Same vulnerable code in both `null.c` (`r43` line 971) and `core.c:schedule_dump()` (`r43` Xen 4.19.6-9 does not have `f38e8cb85a`).
- **Variants (`xenidx.py`):**
  - `xenidx.py similar r44:xen/common/sched/null.c:null_dump_pcpu` returned `null_dump` (0.8972), `dump_pcpu` (credit2, 0.8968), `rt_dump_pcpu` (0.8651), `csched_dump_pcpu` (0.8650), `schedule_dump` (0.8157).
  - Checked: `csched_dump_pcpu()` (`credit.c:2086`, `X44-0193-07`) has the identical crash; `credit2` does not register `.dump_cpu_state`; `rt_dump_pcpu()` (`rt.c:357-372`) only inspects `curr_on_cpu(cpu)` and guards `if ( svc && ... )`, so it does not dereference `sched_priv`.
- **Ratings:**
  - `defect: high` — 100% deterministic hypervisor NULL-pointer crash in `r44` (4.22.0) and `r43` (4.19.6-9) when `sched=null` is used with free CPUs and debug key `'r'` (already fixed upstream in `f38e8cb85a`).
  - `trigger under Qubes defaults: low` — unreachable under Qubes OS defaults (`CONFIG_SCHED_DEFAULT="credit2"`); requires dom0 `sched=null` boot option, a free CPU, and debug key `'r'`.
