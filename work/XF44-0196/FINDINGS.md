# Findings: X44-0196 (`xen/common/sched/credit2.c:2910-4272`)

## LEAD X44-0196-01 | xen/common/sched/credit2.c:3259 | csched2_unit_remove fails to unlink parked units or clear _VPF_parked while repl_timer stays armed, causing UAF/NULL deref on teardown or cpupool move

### Path from attacker to the line

Path A (guest in a capped domain triggers teardown via shutdown/crash):
1. Guest executes on a domain that has a Credit2 CPU cap configured (`sdom->cap != 0`) and exhausts its budget.
2. `do_schedule()` (`xen/common/sched/core.c`) -> `csched2_schedule()` (`xen/common/sched/credit2.c:3641-3642`) or `runq_candidate()` (`credit2.c:3541`) -> `unit_grab_budget()` (`credit2.c:1948-1988`) -> `park_unit()` (`credit2.c:1919-1946`): sets `_VPF_parked` on the unit's vCPUs (`credit2.c:1939`) and appends `svc->parked_elem` to `sdom->parked_units` (`credit2.c:1945`). Meanwhile `sdom->repl_timer` (`replenish_domain_budget`, initialized at `credit2.c:3185`) remains armed.
3. Guest invokes `HYPERVISOR_sched_op(SCHEDOP_shutdown, SHUTDOWN_poweroff | SHUTDOWN_crash)` (or triggers a guest crash), which under Qubes' default libvirt `<on_poweroff>destroy</on_poweroff>` and `<on_crash>destroy</on_crash>` causes the toolstack to invoke `XEN_DOMCTL_destroydomain` -> `domain_kill()` (`xen/common/domain.c:1307-1350`) -> `put_domain(d)` (`domain.c:1348`) -> RCU callback `complete_domain_destroy()` (`xen/common/domain.c:1498-1514`).
4. `complete_domain_destroy()` destroys each vCPU at `xen/common/domain.c:1504` (`sched_destroy_vcpu(v)`) BEFORE destroying domain scheduler data at `xen/common/domain.c:1514` (`sched_destroy_domain(d)`):
   - `sched_destroy_vcpu()` (`xen/common/sched/core.c:867-869`) calls:
     - `sched_remove_unit()` -> `csched2_unit_remove()` (`xen/common/sched/credit2.c:3259-3277`), which leaves `svc->parked_elem` linked on `sdom->parked_units`;
     - `sched_free_udata()` -> `csched2_free_udata()` (`credit2.c:3251-3256`), which calls `xfree(svc)`;
     - `sched_free_unit()` (`xen/common/sched/core.c:422-440`) -> `sched_free_unit_mem()` (`core.c:396-420`), which calls `xfree(unit)`.
   - `grant_table_destroy(d)`, `arch_domain_destroy(d)`, and `watchdog_domain_destroy(d)` run at `xen/common/domain.c:1508-1512`.
   - Only at `xen/common/domain.c:1514` does `sched_destroy_domain()` -> `csched2_free_domdata()` (`credit2.c:3200-3217`) finally call `kill_timer(&sdom->repl_timer)` (`credit2.c:3209`).
5. Concurrently on any pCPU, `TIMER_SOFTIRQ` runs `replenish_domain_budget()` (`xen/common/sched/credit2.c:2089-2154`), which splices `sdom->parked_units` into local list `parked` (`credit2.c:2146`), releases `sdom->budget_lock` (`credit2.c:2148`), and calls `unpark_parked_units(sdom->dom->cpupool->sched, &parked)` (`credit2.c:2150`).

Path B (dom0 moves a capped domain between cpupools via `XEN_SYSCTL_cpupool_op` -> `cpupool_move_domain` -> `sched_move_domain`, or `domain_kill` moves a domain from a non-default cpupool to `cpupool0` at `xen/common/domain.c:1336`):
1. `sched_move_domain()` (`xen/common/sched/core.c:765-844`) calls `domain_pause(d)` (`core.c:765`), which does not unpark units or stop `old_sdom->repl_timer`.
2. `core.c:780` calls `sched_remove_unit(old_ops, unit)` -> `csched2_unit_remove()` (`credit2.c:3259`), which sets `svc->rqd = NULL` via `runq_deassign()` (`credit2.c:1158`) while leaving `svc->parked_elem` on `old_sdom->parked_units` and `_VPF_parked` set on every vCPU.
3. `core.c:787` switches `d->cpupool = c;` and `core.c:841` calls `domain_unpause(d)`.
4. `core.c:843` calls `sched_move_domain_cleanup(old_ops, old_units, old_domdata)` (`core.c:667-683`), which frees all `svc` (`core.c:676`) and `old_unit` (`core.c:679`) BEFORE calling `sched_free_domdata()` -> `kill_timer(&old_sdom->repl_timer)` (`core.c:682`).

### What the attacker controls and what goes wrong

In a capped domain (`sdom->cap != 0`), the guest controls CPU consumption on its vCPUs (causing `unit_grab_budget()` to park units onto `sdom->parked_units`, and with small caps such as `cap = 1` where `tot_budget = 100 us < CSCHED2_MIN_TIMER = 500 us`, each minimum timeslice overruns `sdom->budget` to `-400 us`, keeping units parked across up to 5 replenishment periods / 50 ms) and controls when it initiates shutdown/crash (`SCHEDOP_shutdown`) to trigger teardown.

Quoted code in `r44`:

`xen/common/sched/credit2.c:3259-3277`:
```c
static void cf_check
csched2_unit_remove(const struct scheduler *ops, struct sched_unit *unit)
{
    struct csched2_unit * const svc = csched2_unit(unit);
    spinlock_t *lock;

    ASSERT(!is_idle_unit(unit));
    ASSERT(list_empty(&svc->runq_elem));

    SCHED_STAT_CRANK(unit_remove);

    /* Remove from runqueue */
    lock = unit_schedule_lock_irq(unit);

    runq_deassign(unit);

    unit_schedule_unlock_irq(lock, unit);

    svc->sdom->nr_units--;
}
```

`xen/common/sched/credit2.c:3200-3217`:
```c
static void cf_check
csched2_free_domdata(const struct scheduler *ops, void *data)
{
    struct csched2_dom *sdom = data;
    struct csched2_private *prv = csched2_priv(ops);

    if ( sdom )
    {
        unsigned long flags;

        kill_timer(&sdom->repl_timer);

        write_lock_irqsave(&prv->lock, flags);
        list_del_init(&sdom->sdom_elem);
        write_unlock_irqrestore(&prv->lock, flags);

        xfree(sdom);
    }
}
```

`xen/common/sched/credit2.c:2036-2081` and `2146-2150`:
```c
    list_splice_init(&sdom->parked_units, &parked);

    spin_unlock_irqrestore(&sdom->budget_lock, flags);

    unpark_parked_units(sdom->dom->cpupool->sched, &parked);
```
```c
static void
unpark_parked_units(const struct scheduler *ops, struct list_head *units)
{
    struct csched2_unit *svc, *tmp;
    spinlock_t *lock;

    list_for_each_entry_safe ( svc, tmp, units, parked_elem )
    {
        unsigned long flags;
        s_time_t now;

        lock = unit_schedule_lock_irqsave(svc->unit, &flags);

        sched_clear_pause_flags(svc->unit, _VPF_parked);
        ...
        else if ( unit_runnable(svc->unit) )
        {
            now = NOW();
            update_load(ops, svc->rqd, svc, 1, now);
            runq_insert(svc);
            runq_tickle(ops, svc, now);
        }
        list_del_init(&svc->parked_elem);

        unit_schedule_unlock_irqrestore(lock, flags, svc->unit);
    }
}
```

Consequences:
1. **Use-after-free of `struct csched2_unit` (`svc`) and `struct sched_unit` (`unit`) during domain destruction (`shown`)**: In `complete_domain_destroy()` (`xen/common/domain.c:1504-1514`), `csched2_unit_remove()` leaves `svc->parked_elem` linked on `sdom->parked_units`, and `csched2_free_udata()` + `sched_free_unit()` free `svc` and `unit` while `sdom->repl_timer` remains armed until `csched2_free_domdata()` (`domain.c:1514`). If `replenish_domain_budget()` fires between line 1504 and line 1514 (or has already spliced `sdom->parked_units` into its stack list and dropped `sdom->budget_lock` right before line 1504), `unpark_parked_units()` traverses freed `svc`, dereferences freed `svc->unit` inside `unit_schedule_lock_irqsave(svc->unit, &flags)` (`unit->res->schedule_lock`), and writes freed `svc->parked_elem` (`list_del_init`), causing hypervisor crash or heap memory corruption (`inferred` for memory corruption/privilege escalation depending on heap reuse).
2. **Use-after-free of `svc` and `old_unit` during cpupool migration (`shown`)**: In `sched_move_domain()` (`xen/common/sched/core.c:780,843`) -> `sched_move_domain_cleanup()` (`core.c:673-682`), `csched2_unit_remove()` leaves `svc` on `old_sdom->parked_units` and `sched_move_domain_cleanup()` frees `svc` and `old_unit` before `sched_free_domdata()` kills `old_sdom->repl_timer` (with no RCU grace period in between). Any concurrent or intervening `replenish_domain_budget()` / `unpark_parked_units()` dereferences freed `svc` and `old_unit`.
3. **NULL pointer dereference on `svc->rqd` and scheduler ops mismatch during cpupool migration (`shown`)**: If `old_sdom->repl_timer` fires between `core.c:780` (`runq_deassign()` sets `svc->rqd = NULL`) and `core.c:676` (`xfree(svc)`), after `d->cpupool = c` (`core.c:787`) and `domain_unpause(d)` (`core.c:841`), `unpark_parked_units()` receives `ops = d->cpupool->sched` (the destination cpupool's scheduler, potentially not Credit2), clears `_VPF_parked` on the live vCPUs so `unit_runnable(old_unit)` evaluates true, and calls `update_load(ops, svc->rqd, ...)` and `runq_insert(svc)` with `svc->rqd == NULL`, crashing Xen immediately.
4. **Permanent vCPU hang (`_VPF_parked` stuck set) after cpupool migration (`shown`)**: If `old_sdom->repl_timer` does not fire before `kill_timer(&old_sdom->repl_timer)` at `core.c:682` (for example when `old_sdom->budget <= 0` or the move completes before the next replenishment tick), `csched2_unit_remove()` never cleared `_VPF_parked` on `v->pause_flags`, while the vCPUs are transferred to `new_units` in the new cpupool whose `parked_units` list is empty and `cap` is 0. Those vCPUs remain permanently unrunnable (`_VPF_parked` set forever).

### Preconditions under Qubes defaults

- Scheduler: Credit2 is the default and built-in scheduler (`CONFIG_SCHED_CREDIT2=y`, `CONFIG_SCHED_CREDIT2_DEFAULT=y`, `CONFIG_SCHED_DEFAULT="credit2"` in `r44/xen/.config`).
- Domain types: applies to any HVM, PVH, PV stubdom, or driver domain that has a Credit2 CPU cap configured (`sdom->cap != 0`).
- XSM: `CONFIG_XSM` is not set (dummy policy); guests cannot call `XEN_DOMCTL_scheduler_op` (`XSM_PRIV`) to set their own cap, so dom0/the administrator must have configured a non-zero cap on the domain (or moved a capped domain between cpupools).
- Teardown trigger: under Qubes defaults (`qubes-core-admin/templates/libvirt/xen.xml`), `<on_poweroff>destroy</on_poweroff>` and `<on_crash>destroy</on_crash>` are set, so a guest in a capped qube can trigger `domain_kill()` -> `complete_domain_destroy()` on demand by halting or crashing.
- What could not be established from source alone: the exact probability of hitting the `complete_domain_destroy` timer window (`domain.c:1504` to `1514`) on specific Qubes hardware without a live timing run (the window scales with domain vCPU count, grant-table size, and arch teardown time; the `sched_move_domain` stuck-`_VPF_parked` hang requires no tight race and hits deterministically whenever a parked domain is moved before replenishment).

### Decisive observation for a lab test

- In a debug Xen build (`CONFIG_DEBUG=y` / heap poison) or with instrumentation in `csched2_unit_remove()` / `unpark_parked_units()`: configure a Credit2 cap (e.g., low cap so units stay parked on `sdom->parked_units` across multiple replenishment periods) on a test domain, let a vCPU run to park itself, then either destroy the domain repeatedly or move it to another cpupool.
- Observable outcomes to verify:
  1. On teardown: `unpark_parked_units()` observes a poisoned/freed `struct csched2_unit` or `struct sched_unit` (page fault / hypervisor panic in `unpark_parked_units` / `unit_schedule_lock_irqsave`, or `ASSERT`/debug check that `list_empty(&sdom->parked_units)` fails when `csched2_free_domdata` runs).
  2. On cpupool move: either immediate Xen crash (`svc->rqd == NULL` dereference / UAF in `unpark_parked_units`) or the moved domain's vCPU remains stuck with `VPF_parked` set in `v->pause_flags` and never executes again after `domain_unpause()`.

### Duplicate search

- Newest upstream tree (`ssh aws`, `/srv/qubes-lab/repos/xen`, `QubesOS/xen` `dev-qubes`, Xen 4.23-unstable): `git log -L 3257,3275:xen/common/sched/credit2.c` shows `csched2_unit_remove()` has not had any functional change since before Credit2 caps were added (last touch `9c84bc0046 sched: rework credit2 run-queue allocation`, removing `ops` argument from `runq_deassign`). Both `csched2_unit_remove()` (lines 3257-3275) and `csched2_free_domdata()` (lines 3198-3215) in upstream `dev-qubes` remain identical to `r44` and unfixed.
- `xsa-history.tsv`: `xen/common/sched/credit2.c` has no historical XSAs (`-`).
- Public tracker (`/srv/qubes-lab/tracker` on `aws`): `grep -rn 'csched2_unit_remove\|parked_units\|unpark_parked_units\|replenish_domain_budget'` returned only `XEN-WAVE-SETUP-20261219` index tables and `EXP-U56/src/diffs/sched-pa.diff`; no prior advisory, issue, or PR exists.

### Comparison with `r43`

`r43` (Xen 4.19.6 + `release4.3` rel 9) has the exact same code:
- `r43/xen/common/sched/credit2.c:3250-3268` (`csched2_unit_remove`): byte-for-byte identical to `r44:3259-3277`.
- `r43/xen/common/sched/credit2.c:3190-3209` (`csched2_free_domdata`): byte-for-byte identical to `r44:3200-3217`.
- `r43/xen/common/sched/credit2.c:2029-2074` (`unpark_parked_units`) and `2082-2147` (`replenish_domain_budget`): same splice-and-unlock pattern.

### Variants checked (`xenidx.py`)

Ran:
- `xenidx.py similar r44:xen/common/sched/credit2.c:csched2_unit_remove -k 20`
- `xenidx.py query --tree r44 "remove scheduling unit without unlinking from domain list while replenishment timer still runs" -k 20`

Hits checked:
1. `xen/common/sched/credit.c:1064` (`csched_unit_remove`, rank 2 similar / rank 2 query): explicitly clears `CSCHED_FLAG_UNIT_PARKED` with `sched_unit_unpause(svc->unit)` (1074-1078) and removes `svc->active_unit_elem` under `prv->lock` (1080-1085). Not vulnerable to this omission.
2. `xen/common/sched/rt.c:939` (`rt_unit_remove`, rank 3 similar / rank 1 query) and `rt.c:538` (`replq_remove`, rank 14 similar / rank 8 query): explicitly calls `replq_remove(ops, svc)` under `unit_schedule_lock_irq` (which is `prv->lock`, the same lock held across `repl_timer_handler` at `rt.c:1550`). Not vulnerable to this omission.
3. `xen/common/sched/null.c:524` (`null_unit_remove`, rank 5 similar / rank 10 query): explicitly unlinks `nvc->waitq_elem` under `prv->waitq_lock` (547-554). Not vulnerable to this omission.
4. `xen/common/sched/core.c:667` (`sched_move_domain_cleanup`, rank 7 query), `core.c:850` (`sched_destroy_vcpu`, rank 17 query), `core.c:903` (`sched_destroy_domain`, rank 6 query): confirm the generic scheduler lifecycle contract always removes and frees all `sched_unit`s before calling `sched_free_domdata()`, which Credit1, RTDS, and Null honor in `*_unit_remove`, while Credit2 does not.

### Optional features / modes / parameters and Qubes defaults

| Feature / parameter | Qubes default | Source | Guest can change? |
|---|---|---|---|
| Default scheduler (`sched=credit2`) | Enabled (`credit2`) | `r44/xen/.config`: `CONFIG_SCHED_CREDIT2_DEFAULT=y`, `CONFIG_SCHED_DEFAULT="credit2"` | No |
| Credit2 CPU cap (`sdom->cap`) | `0` (uncapped) | `xen/common/sched/credit2.c:3182` (`sdom->cap = 0U`); `tools/include/libxl.h:2804` (`LIBXL_DOMAIN_SCHED_PARAM_CAP_DEFAULT = -1`); `qubes-core-admin/templates/libvirt/xen.xml` sets no `<cputune>` / scheduler cap and `qubes-core-admin` has no `setSchedulerParameters` call | No (`XEN_DOMCTL_scheduler_op` requires `XSM_PRIV` / `is_control_domain`) |
| `credit2_cap_period_ms` (`opt_cap_period`) | `10` ms | `xen/common/sched/credit2.c:418` | No (Xen boot command line) |
| Multiple cpupools (`sched_move_domain`) | Single `cpupool0` | `qubes-core-admin/templates/libvirt/xen.xml` configures no secondary cpupool | No (`XEN_SYSCTL_cpupool_op` requires `XSM_PRIV`) |
| `<on_poweroff>` / `<on_crash>` | `destroy` | `qubes-core-admin/templates/libvirt/xen.xml` (`<on_poweroff>destroy</on_poweroff>`, `<on_crash>destroy</on_crash>`) | Guest triggers via `SCHEDOP_shutdown` / crash (cannot change policy) |

### Ratings

- **defect: high** — `csched2_unit_remove()` fails to unlink `svc->parked_elem` from `sdom->parked_units`, fails to clear `_VPF_parked`, and does not synchronize with `sdom->repl_timer` / `unpark_parked_units()` before `svc` and `unit` are freed (while every other Xen scheduler cleans up its parked/replenishment/waitqueue lists in `*_unit_remove`), causing deterministic vCPU wedge and NULL-deref/UAF on cpupool moves and a timer-vs-teardown UAF on domain destruction in Xen's default scheduler.
- **trigger under Qubes defaults: low** — Qubes OS does not set a Credit2 CPU cap (`sdom->cap == 0`) or secondary cpupools by default, and guests cannot enable a cap themselves (`XSM_PRIV`). The defect is guest-triggerable only on Qubes installations where dom0/an admin explicitly configures a Credit2 CPU cap on an untrusted qube (or moves a capped qube between cpupools).
