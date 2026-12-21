# Findings - X44-0297

No guest-reachable security vulnerabilities were found in chunk `X44-0297` (`xen/common/sched/rt.c:1396-1645`, tree `r44`). Both functions (`rt_dom_cntl` and `repl_timer_handler`) remain `D0` (dom0 only under Qubes OS defaults).

One clear dom0-only memory-safety defect in `rt_dom_cntl()` is recorded below as a `code-note` lead (not a security issue under the Qubes OS threat model).

---

## LEAD X44-0297-01 | xen/common/sched/rt.c:1479 | code-note: rt_dom_cntl races with concurrent sched_move_domain, causing UAF, cross-scheduler type confusion, and heap OOB access

**Classification:** `code-note` (not security; requires dom0 `XSM_PRIV` on both `do_domctl` and `do_sysctl`, plus non-default RTDS and multiple cpupools).

### Path
Two concurrent dom0 hypercalls targeting the same live domain `d` (`d != dom0`, initially in an RTDS cpupool `pool_rt`) execute without mutual exclusion:

- **Thread A (dom0 `XEN_DOMCTL_scheduler_op`):**
  1. `do_domctl()` (`xen/common/domctl.c:409, 550, 591, 783-785`) takes `rcu_lock_domain_by_id(op->domain)`, passes `xsm_domctl(XSM_PRIV, d, op)`, acquires `domctl_lock`, and calls `sched_adjust(d, &op->u.scheduler_op)`.
  2. `sched_adjust()` (`xen/common/sched/core.c:2089-2117`) checks `op->sched_id != dom_scheduler(d)->sched_id` (`core.c:2093`), enters `rcu_read_lock(&sched_res_rculock)` (`core.c:2109`), and calls `sched_adjust_dom(dom_scheduler(d), d, op)` (`core.c:2111`, `xen/common/sched/private.h:512`) -> `rt_dom_cntl(ops, d, op)` (`xen/common/sched/rt.c:1401-1533`). Neither `sysctl_lock` nor `cpupool_lock` is held.
  3. Inside `rt_dom_cntl()`, `XEN_DOMCTL_SCHEDOP_putinfo` (`rt.c:1427-1434`) iterates `for_each_sched_unit(d, unit)` and accesses `svc = rt_unit(unit)` (`unit->priv`); `XEN_DOMCTL_SCHEDOP_getvcpuinfo` (`rt.c:1453-1471`) and `XEN_DOMCTL_SCHEDOP_putvcpuinfo` (`rt.c:1472-1521`) loop over `op->u.v.nr_vcpus`, drop `prv->lock` across `copy_from_guest_offset()` / `copy_to_guest_offset()` / `rt_validate_params()`, and on each iteration re-read `svc = rt_unit(d->vcpu[local_sched.vcpuid]->sched_unit)` (`rt.c:1456, 1479`) under `prv->lock` without verifying `dom_scheduler(d) == ops`.

- **Thread B (dom0 `XEN_SYSCTL_cpupool_op`, `XEN_SYSCTL_CPUPOOL_OP_MOVEDOMAIN`):**
  1. `do_sysctl()` (`xen/common/sysctl.c:45, 54, 240-241`) passes `xsm_sysctl(XSM_PRIV, op)`, acquires `sysctl_lock` (not `domctl_lock`), and calls `cpupool_do_sysctl()`.
  2. `cpupool_do_sysctl()` (`xen/common/sched/cpupool.c:931-965`) takes `rcu_lock_remote_domain_by_id(op->domid, &d)` and `spin_lock(&cpupool_lock)` (not held by Thread A), and calls `cpupool_move_domain_locked(d, c)` (`cpupool.c:389-404`) -> `sched_move_domain(d, c)` (`xen/common/sched/core.c:712-847`), moving `d` from `pool_rt` to a cpupool `c` with a different scheduler (`credit2`, `credit`, or `null`). (An analogous sysctl path exists via `XEN_SYSCTL_CPUPOOL_OP_RMCPU` -> `cpupool_unassign_cpu_start()` at `cpupool.c:552` when moving a dying domain back to `cpupool0`.)
  3. `sched_move_domain()` takes only `rcu_read_lock(&sched_res_rculock)` (`core.c:731`, shared with Thread A) and `domain_pause(d)` (`core.c:765`, which pauses `d`'s vCPUs, not dom0's Thread A). After `rt_unit_remove()` (`core.c:780`) and `sched_set_res()` (`core.c:783`) release RTDS `prv->lock`, it overwrites `d->cpupool = c` (`786`), `d->sched_priv = domdata` (`787`), `v->sched_unit = unit` (`802`), and `d->sched_unit_list = new_units` (`805`), unpauses `d`, and synchronously calls `sched_move_domain_cleanup(old_ops, old_units, old_domdata)` (`core.c:842` -> `667-683`) without an RCU grace period.

### Defect and relevant code

```c
/* xen/common/sched/rt.c:1427-1434 (putinfo) and 1478-1520 (putvcpuinfo) */
        spin_lock_irqsave(&prv->lock, flags);
        for_each_sched_unit ( d, unit )
        {
            svc = rt_unit(unit);
            svc->period = period;
            svc->budget = budget;
        }
        spin_unlock_irqrestore(&prv->lock, flags);
...
                spin_lock_irqsave(&prv->lock, flags);
                svc = rt_unit(d->vcpu[local_sched.vcpuid]->sched_unit);
                svc->period = period;
                svc->budget = budget;
                if ( local_sched.u.rtds.flags & XEN_DOMCTL_SCHEDRT_extra )
                {
                    if ( !has_extratime(svc) && svc->cur_budget <= 0 )
                    {
                        svc->priority_level++;
                        svc->cur_budget = svc->budget;
                        __clear_bit(__RTDS_depleted, &svc->flags);
                        if ( unit_on_q(svc) )
                        {
                            q_remove(svc);
                            runq_insert(ops, svc);
                        }
                    }
                    __set_bit(__RTDS_extratime, &svc->flags);
                }
                else
                    __clear_bit(__RTDS_extratime, &svc->flags);
                spin_unlock_irqrestore(&prv->lock, flags);
```

```c
/* xen/common/sched/core.c:667-683 */
static void sched_move_domain_cleanup(const struct scheduler *ops,
                                      struct sched_unit *units,
                                      void *domdata)
{
    struct sched_unit *unit, *old_unit;

    for ( unit = units; unit; )
    {
        if ( unit->priv )
            sched_free_udata(ops, unit->priv);
        old_unit = unit;
        unit = unit->next_in_list;
        xfree(old_unit);
    }

    sched_free_domdata(ops, domdata);
}
```

Because `sched_adjust()` / `rt_dom_cntl()` and `sched_move_domain()` share no mutually exclusive lock and `sched_move_domain_cleanup()` frees `old_units` and `old_unit->priv` synchronously (without RCU deferral, and in `r44`/`r43` before `rt_free_domdata()` ever acquires `prv->lock`), two distinct memory-safety failures occur:

1. **Use-after-free of `old_unit` and `struct rt_unit` (`rt.c:1428-1433, 1456-1462, 1479-1519`):**
   If Thread A loads `unit` from `d->sched_unit_list` or `d->vcpu[vcpuid]->sched_unit` after Thread B releases RTDS `prv->lock` at `core.c:784` and before Thread B swaps `v->sched_unit` / `d->sched_unit_list` at `core.c:802-805`, Thread B proceeds directly to `sched_move_domain_cleanup()` (`core.c:673-680`), calling `rt_free_udata()` (`xfree(svc)`, `rt.c:892`, which does not take `prv->lock` in `r44`/`r43`) and `xfree(old_unit)` (`core.c:679`) while Thread A is still dereferencing `unit` and `svc` under `prv->lock`.

2. **Cross-scheduler type confusion, heap out-of-bounds read/write, and linked-list corruption (`rt.c:1428-1433, 1456-1462, 1479-1519`):**
   If Thread B completes `core.c:802-805` after Thread A has entered `rt_dom_cntl(ops_rt, d, op)` (a particularly wide window during `getvcpuinfo`/`putvcpuinfo` because `prv->lock` is dropped around `copy_from_guest_offset()` and `copy_to_guest_offset()` on every iteration), Thread A reads the destination cpupool's new `sched_unit` and treats `unit->priv` as a 96-byte `struct rt_unit` (x86_64 LP64 offsets verified with `gcc`: `q_elem=0`, `replq_elem=16`, `period=32`, `budget=40`, `cur_budget=48`, `priority_level=88`, `flags=92`, `sizeof=96`):
   - **Destination `null` cpupool (`sizeof(struct null_unit) == 24`):** `rt_dom_cntl` reads/writes offsets `32..47` (`putinfo`) and `32..95` (`getvcpuinfo`/`putvcpuinfo`), performing up to **72 bytes of out-of-bounds heap read/write** past the 24-byte `struct null_unit` allocation.
   - **Destination `credit` cpupool (`sizeof(struct csched_unit) == 80` in release builds without `CSCHED_STATS`):** `rt_dom_cntl` overwrites `csched_unit.sdom` (offset `32`) and `csched_unit.unit` (offset `40`) with `period`/`budget`, and reads/writes `priority_level`/`flags` at offsets `88..95` (**16 bytes out-of-bounds** past `struct csched_unit`).
   - **Destination `credit2` cpupool (e.g., default `cpupool0`, `sizeof(struct csched2_unit) == 144`):** `rt_dom_cntl` overwrites `csched2_unit.residual`/`flags` (offsets `32..39`) and `csched2_unit.budget` (`40..47`), reads `csched2_unit.budget_quota` (offset `48`, which is `0` for every uncapped credit2 domain) as `svc->cur_budget <= 0`, and reads the upper 32 bits of `csched2_unit.runq_elem.prev` (offset `92`) as `svc->flags`. On `putvcpuinfo` with `XEN_DOMCTL_SCHEDRT_extra` when bit 4 of offset `92` is clear, `unit_on_q(svc)` sees `csched2_unit.sdom != (void *)svc` (`q_elem.next != &q_elem`) as true; `q_remove(svc)` (`rt.c:1512`) then executes `list_del_init` using `csched2_unit.sdom` and `csched2_unit.unit` as `list_head` pointers (writing `sdom + 8` and `unit + 0`, corrupting live `struct csched2_dom` and `struct sched_unit` objects), and `runq_insert(ops, svc)` (`rt.c:1513`) overwrites `csched2_unit.sdom` and `csched2_unit.unit` by linking the `struct csched2_unit` onto the RTDS runqueue.

### Preconditions under Qubes OS defaults
- **RTDS scheduler active:** Qubes OS defaults to `CONFIG_SCHED_DEFAULT="credit2"` (`# CONFIG_SCHED_RTDS_DEFAULT is not set` in `trees/r44/xen/.config`), with no `sched=rtds` boot parameter and no secondary RTDS cpupool configured.
- **Multiple cpupools (`XEN_SYSCTL_CPUPOOL_OP_MOVEDOMAIN`):** Qubes OS runs all domains in `cpupool0`.
- **Dom0 privileges (`XSM_PRIV`):** Under Qubes OS defaults (`# CONFIG_XSM is not set`, dummy policy in `xen/include/xsm/dummy.h`), both `XEN_DOMCTL_scheduler_op` (`domctl.c:550`) and `XEN_SYSCTL_cpupool_op` (`sysctl.c:45`) require `is_control_domain(current->domain)` (dom0 only). Untrusted HVM/PVH qubes, PV64 stub domains, and driver domains cannot trigger either hypercall.
- **What could not be established from source alone:** exact race-hit rate under specific host CPU counts (not tested in a lab per source-review-only constraint).

### Decisive observation for a lab test
In a Xen build with two cpupools (an RTDS cpupool and a `credit2` or `null` cpupool) and a live multi-vCPU guest `d`, run two concurrent dom0 threads: one repeatedly calling `xc_sched_rtds_vcpu_set()` (with `XEN_DOMCTL_SCHEDRT_extra` set across an array of vCPUs) on `d`, and the other repeatedly moving `d` between the RTDS cpupool and the `credit2`/`null` cpupool (`xl cpupool-migrate`). With KASAN/debug slab poisoning or a debug build (`CONFIG_DEBUG=y`), observe either a use-after-free/slab-poison dereference in `rt_dom_cntl()`, an out-of-bounds heap write past `struct null_unit`, an `ASSERT(unit_on_replq(svc))` trip in `runq_insert()` from `rt_dom_cntl()`, or a hypervisor page fault when `credit2` later dereferences corrupted `csched2_unit.sdom`/`unit` pointers.

### Duplicate search and cross-tree comparison
- **Upstream `QubesOS/xen` `dev-qubes` (`HEAD 119f9b8f47`, `/srv/qubes-lab/repos/xen`):** `git log -L :rt_dom_cntl:xen/common/sched/rt.c` and inspection of `xen/common/sched/core.c:671-687, 2128-2155` confirm the race is **still unfixed**. `dev-qubes` added admission control (`04584da792`, `5772eaafe3`), causing `rt_free_udata()` to acquire `prv->lock` (which narrows the `svc` UAF while `rt_dom_cntl` holds `prv->lock`), but `sched_move_domain_cleanup()` still executes `xfree(old_unit)` unlocked without an RCU grace period, and the cross-scheduler type confusion / OOB / `q_remove`+`runq_insert` corruption window remains completely unfixed (and `rt_dom_cntl` additionally passes type-confused `svc->period`/`svc->budget` into `rt_try_set_utilization()`).
- **Tree `r43` (`xen/common/sched/rt.c:1369-1473`):** **Same UAF and type-confusion / heap OOB bug.** `r43` lacks commit `37b49cb48e` (`rt.c:1505-1515` `q_remove`/`runq_insert`), so `putvcpuinfo` writes `period` (32), `budget` (40), and `flags` (92) — still producing the 72-byte OOB write on `struct null_unit`, 16-byte OOB write on `struct csched_unit`, `csched2_unit` corruption, and synchronous UAF via `sched_move_domain_cleanup()`.
- **`xsa-history.tsv`:** No XSAs listed for `xen/common/sched/rt.c`.
- **Tracker (`/srv/qubes-lab/tracker/`) and completed wave lanes (`XF44-0021`, `XF44-0022`, `XF44-0192`..`XF44-0197`, `XV-020`):** Not previously reported.

### Variants checked (`xenidx.py`)
Ran `xenidx.py similar r44:xen/common/sched/rt.c:rt_dom_cntl -k 15` and `xenidx.py query --tree r44 "scheduler dom_cntl adjusts domain or vcpu scheduling parameters without locking against cpupool move" -k 15`:
- `xen/common/sched/core.c:2089` (`sched_adjust`, rank 4 query / rank 5 similar): root-cause caller. Checks `op->sched_id != dom_scheduler(d)->sched_id` (`2093`) and then re-reads `dom_scheduler(d)` at `2111` without holding `cpupool_lock`, creating both a TOCTOU where the destination scheduler's `.adjust` receives another scheduler's `op->u.*` union and the concurrent `sched_move_domain()` race inside every `.adjust` callback.
- `xen/common/sched/credit.c:1186` (`csched_dom_cntl`, rank 4 similar / rank 6 query) and `xen/common/sched/credit2.c:2912` (`csched2_dom_cntl`, rank 3 similar): **same dom0-only race family** — both read `d->sched_priv` (`CSCHED_DOM(d)` / `csched2_dom(d)`) and walk `for_each_sched_unit(d, unit)` without excluding `sched_move_domain()`, exposing `sdom` and `unit->priv` to UAF/type confusion on concurrent `XEN_SYSCTL_CPUPOOL_OP_MOVEDOMAIN` (all dom0-only behind `xsm_domctl(XSM_PRIV)`).
- `xen/common/sched/core.c:1706` (`vcpu_affinity_domctl`, rank 8 query): **related dom0-only variant** — caches `unit = v->sched_unit` at `core.c:1722` and copies `unit->cpu_hard_affinity` at `core.c:1737` without holding `cpupool_lock` or `sched_res_rculock`, racing with `sched_move_domain()` freeing `old_unit` (also dom0-only behind `xsm_domctl(XSM_PRIV)`).
- `xen/common/sched/core.c:2120` (`sched_adjust_global`, rank 13 query): runs under `sysctl_lock` (serialized with `cpupool_do_sysctl`) and holds a `cpupool_get_by_id()` reference; not vulnerable.

### Ratings and confidence
- `defect: high` - Unconditional memory-safety flaw (use-after-free, cross-scheduler type confusion, up to 72-byte heap out-of-bounds read/write, and `list_del_init`/`runq_insert` hypervisor heap corruption) in `r44`, `r43`, and upstream `dev-qubes`.
- `trigger under Qubes defaults: low` - Strictly dom0-only (`xsm_domctl(XSM_PRIV)` and `xsm_sysctl(XSM_PRIV)`), requires non-default RTDS scheduler and multiple cpupools, and is completely unreachable by untrusted HVM/PVH qubes, PV64 stub domains, or driver domains.
- **Confidence:** `high` - Every lock acquisition (`domctl_lock`, `sysctl_lock`, `cpupool_lock`, `sched_res_rculock`, `prv->lock`), synchronous `xfree` path in `sched_move_domain_cleanup()`, and exact x86_64 struct layouts/offsets were directly verified in `r44`, `r43`, and `dev-qubes`.

---

## Non-memory-safety observations (not leads)

1. **`repl_timer_handler` (`rt.c:1550`) AB-BA deadlock with `move_repl_timer` (`rt.c:778`, chunk `X44-0296`):** `rt_deinit_pdata()` (`rt.c:788-799`) and `rt_move_timers()` (`rt.c:802-817`) hold `prv->lock` while calling `move_repl_timer()` -> `kill_timer(&prv->repl_timer)` (`rt.c:778`), which spins until `repl_timer_handler()` finishes while `repl_timer_handler()` spins on `prv->lock` at `rt.c:1550`. Already recorded as `LEAD V-020-02` (`VERDICT: code-note`) in `/srv/qubes-lab/tracker/work/XV-020/VARIANTS.md` and `XF44-0193/FINDINGS.md:114`; not duplicated as a memory-safety lead here.
2. **`repl_timer_handler` (`rt.c:1564`) vs `deadline_replq_insert` (`rt.c:527`) ordering mismatch:** `deadline_replq_insert` sorts `replq` via `compare_unit_priority()` (`priority_level` first, then `cur_deadline`), whereas `repl_timer_handler` stops iterating at the first entry with `now < svc->cur_deadline`. A woken extratime-demoted unit (`priority_level > 0`, `!missed` in `rt_unit_wake:1345`) inserted behind a `priority_level == 0` unit with a later deadline has its replenishment delayed until that earlier entry's deadline expires. Scheduling/liveness bug only; does not cause memory corruption or `ASSERT` failures.
3. **`rt_dom_cntl` (`rt.c:1507`) missing `RTDS_MAX_PRIORITY_LEVEL` saturation check:** Commit `410d44fcf3` guarded `svc->priority_level++` in `burn_budget()` (`rt.c:992`) against wrapping `~0U` to `0`, but commit `37b49cb48e` later added an unchecked `svc->priority_level++` at `rt.c:1507`. Scheduling-priority wraparound only; not a memory-safety bug.
