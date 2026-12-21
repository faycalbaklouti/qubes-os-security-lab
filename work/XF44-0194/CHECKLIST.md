# Bug-Class Checklist — X44-0194 (`xen/common/sched/credit2.c:1-1495`)

Chunk scope: `xen/common/sched/credit2.c:1-1495` (33 functions, tree `r44`, Xen 4.22.0 + Qubes `main` queue; Qubes `xen/.config` has `CONFIG_SCHED_CREDIT2_DEFAULT=y`, `CONFIG_DEBUG` unset, `CONFIG_XSM` unset).

## a. Sizes, counts, and indices from a guest
- Checked all arithmetic, shift, division, and array/per-CPU indexing across lines 1-1495:
  - `cpu_nr_siblings` (36-43): indexes `cpu_data[cpu]` using host pCPU id from `cpu_runqueue_siblings_match` <- `cpu_add_to_runqueue` <- `csched2_alloc_pdata` (boot/hotplug/cpupool only).
  - `parse_credit2_runqueue` (466-480): bounded loop `i < ARRAY_SIZE(opt_runqueue_str)` on boot command-line string.
  - `csched2_pcpu` (610-613), `c2r` (626-629), `c2rqd` (632-635), `smt_idle_mask_set` (698-705), `smt_idle_mask_clear` (711-717), `tickle_cpu` (1490-1495): index `per_cpu(sched_res, cpu)` and cpumasks using hypervisor-owned pCPU ids (`< nr_cpu_ids`).
  - `get_fallback_cpu` (732-806): checks `cpumask_test_cpu`, `cpumask_intersects`, and `cpu < nr_cpu_ids` (754, 761, 797); `unit->cpu_hard_affinity` and `cpupool_domain_master_cpumask` are maintained non-disjoint by `sched/core.c`.
  - `t2c_update` (816-828): computes `int64_t val = time * rqd->max_weight + svc->residual` and `do_div(val, svc->weight)`. Caller `burn_credits` (1872, 1880) filters idle units (so `svc->weight` is in `[1, 65535]`) and enforces `delta > 0` before calling `t2c_update`; `val` cannot be negative on entry to unsigned `do_div`, `rqd->max_weight` is in `[1, 65535]`, and resulting `svc->credit` is clamped at `>= CSCHED2_CREDIT_MIN` (824-825).
  - `c2t` (830-834): computes `credit * svc->weight / rqd->max_weight`. Caller `csched2_runtime` (3295, 3351) filters idle units and enforces `rt_credit > 0`; `rqd->max_weight >= 1` is maintained by `init_cpu_runqueue` (3973) and `update_max_weight` (1078); product fits well within signed `s_time_t`.
  - `cpu_runqueue_siblings_match` (888-930) and `cpu_add_to_runqueue` (933-1058): compute `tot_sibls + nr_sibls <= max_cpus_runq` (929) and `min_rqs` / `max_cpus_runq` (954-955) solely from host `num_online_cpus()`, host sibling counts, and boot param `opt_max_cpus_runqueue`.
  - `update_max_weight` (1061-1103): takes `int new_weight, int old_weight` compared against `unsigned int rqd->max_weight` (1070, 1075), but all callers (`_runq_assign`:1113, `_runq_deassign`:1153, `csched2_dom_cntl`:2962) pass non-negative weights in `[0, 65535]`.
  - `_runq_assign` (1116) / `_runq_deassign` (1156): update `rqd->b_avgload` by `svc->avgload <= (1ULL << 18)` with lower-bound clamp `max_t(s_time_t, ..., 0)` on removal.
  - `update_runq_load` (1278-1364) and `update_svc_load` (1367-1423): use boot-validated shifts `W = prv->load_window_shift` (default 20) and `P = prv->load_precision_shift` (default 18), reset when `load_last_update + (1ULL << W) < now` (1308, 1385), clamp negative `delta` to `0` (1316-1321, 1392-1397), and keep `delta * (load << P)` and `delta * avgload` well below `INT64_MAX` (overflow would require `>= 2^25` runnable units).
- Leads: none.

## b. Guest-controlled array indices without `array_index_nospec()` / `evaluate_nospec()`
- Checked every array and per-CPU access in lines 1-1495: `cpu_data[cpu]` (39), `opt_runqueue_str[i]` (472), `get_sched_res(cpu)` -> `per_cpu(sched_res, cpu)` (612), `cpumask_scratch_cpu(cpu)` -> `per_cpu(cpumask_scratch, cpu)` (746-805, 898-925), `per_cpu(cpu_sibling_mask, ...)` (902, 917, 926, 985), and `cpu_to_node`/`cpu_to_socket`/`cpu_to_core` (852, 857, 863, 871).
- None of these indices originate from a guest, stub domain, or driver domain; all are hypervisor-owned host pCPU ids or internal loop counters.
- Leads: none.

## c. Guest memory copies, double fetches, and guest handles
- Searched lines 1-1495 for `copy_from_guest`, `copy_to_guest`, `__copy_`, `guest_handle`, and guest pointer dereferences.
- None exist in this chunk; credit2 operates exclusively on hypervisor-private scheduler structures (`csched2_private`, `csched2_runqueue_data`, `csched2_pcpu`, `csched2_unit`, `csched2_dom`, `sched_unit`).
- Leads: none.

## d. Locking, RCU, teardown races, and use-after-free
- Checked locking hierarchy (lines 180-223: `prv->lock` rwlock before `rqd->lock` spinlock; `trylock` between runqueue locks; `rqd->lock` before `sdom->budget_lock`) against every function and its callers:
  - `csched2_pcpu` (610-613): uses `get_sched_res(cpu)` (`rcu_dereference(per_cpu(sched_res, cpu))`, `sched/private.h:68`); callers hold `rqd->lock` or `sched_res_rculock`.
  - `smt_idle_mask_set` (698-705), `smt_idle_mask_clear` (711-717), `tickle_cpu` (1490-1495): all callers (`csched2_schedule`, `runq_tickle`, `reset_credit`, `csched2_unit_sleep`, `migrate`) hold `rqd->lock` while mutating `rqd->smt_idle` and `rqd->tickled`.
  - `get_fallback_cpu` (732-806): called only from `csched2_res_pick` (2386, 2539), which requires `get_sched_res(cpu)->schedule_lock` (`rqd->lock`) to be held (2380), protecting `cpumask_scratch_cpu(cpu)`. Also checked `svc->rqd` dereference at line 762 (`&svc->rqd->active`): during `csched2_unit_insert` (3232), `csched2_res_pick` runs before `runq_assign` while `svc->rqd == NULL`, but `sched_init_vcpu` (`sched/core.c:564,604-633`) and `sched_move_domain` (`sched/core.c:823-825`) always guarantee the unit's initial `master_cpu` is in its affinity mask so line 754 returns `cpu` before reaching line 762 (and `csched2_unit_insert` is dom0-only). During guest-reachable `sched_unit_migrate_finish`, `svc->rqd` is always non-NULL because `migrate()` holds both runqueue locks across `_runq_deassign`/`_runq_assign` (2658-2670) and `csched2_unit_remove` only runs on paused or dying domains.
  - `cpu_add_to_runqueue` (933-1058): allocates `rqd_new` before taking `write_lock_irqsave(&prv->lock, flags)` (945, 957) and frees unused `rqd_new` after `write_unlock_irqrestore` (1053, 1055).
  - `update_max_weight` (1061-1103), `_runq_assign` (1107-1132), `runq_assign` (1135-1142), `_runq_deassign` (1145-1159), `runq_deassign` (1162-1169): all callers hold `rqd->lock` (and both source and target locks in `migrate`); `csched2_dom_cntl` acquires `prv->lock` write lock before `unit_schedule_lock(unit)` (matching documented lock order).
  - `update_runq_load` (1278-1364), `update_svc_load` (1367-1423), `update_load` (1426-1435), `runq_insert` (1437-1478), `runq_remove` (1480-1484): all callers (`csched2_schedule`, `csched2_unit_wake`, `csched2_unit_sleep`, `csched2_context_saved`, `park_unit`, `unpark_parked_units`, `migrate`, `balance_load`) hold the corresponding `rqd->lock`; `runq_insert` callers check `!unit_on_runq(svc)` and `!(svc->flags & CSFLAG_scheduled)` before inserting, preventing circular list corruption or UAF on teardown.
- Leads: none.

## e. Reference counts
- Checked lines 1-1495 for `get_page`/`put_page`, `get_domain`/`put_domain`, `rcu_lock_domain_by_id`/`rcu_unlock_domain`, and grant reference counts: none appear in this chunk.
- Checked internal `rqd->refcnt` in `cpu_add_to_runqueue` (1050): incremented under `prv->lock` write lock only on non-error return (skipped when `!rqd_new` jumps to `out` at line 1038), paired with `csched2_free_pdata`.
- Leads: none.

## f. Error paths leaving state half-updated
- Checked all functions with error returns in lines 1-1495:
  - `parse_credit2_runqueue` (466-480): returns `-EINVAL` without modifying `opt_runqueue`.
  - `cpu_add_to_runqueue` (933-1058): on allocation failure (`!rqd_valid && !rqd_new`, lines 1035-1039), leaves `prv->rql` unmodified, releases `prv->lock`, and returns `ERR_PTR(-ENOMEM)`.
- All other 31 functions have no fallible error-return paths.
- Leads: none.

## g. Hypercall continuations, preemption, and unbounded work
- Checked lines 1-1495 for hypercall continuations and loops:
  - No hypercall continuations exist in this chunk.
  - Loops in lines 1-1495: `parse_credit2_runqueue` (470, fixed 5 iterations), `get_fallback_cpu` (739, at most 2 balance steps), `cpu_runqueue_siblings_match` (899, host CPUs in `rqd->active`), `cpu_add_to_runqueue` (960, host runqueues in `prv->rql`), `update_max_weight` (1080, units in `rqd->svc`), `runq_insert` (1454, runnable units in `rqd->runq`).
  - All guest-reachable loops (`get_fallback_cpu`, `update_max_weight`, `runq_insert`) are bounded by at most 2 iterations or by the dom0-configured count of vCPUs/units in the runqueue; guests cannot allocate new units or grow list length.
- Leads: none.

## h. `ASSERT()`, `BUG()`, `BUG_ON()`, `domain_crash()`, and `panic()` paths
- Enumerated every `ASSERT*` and `BUG*` in lines 1-1495 (`CONFIG_DEBUG` is off in Qubes release builds, so `ASSERT` and `ASSERT_UNREACHABLE` are compiled out):
  - `get_fallback_cpu`: `ASSERT(bs == BALANCE_HARD_AFFINITY && !cpumask_empty(...))` (794-795), `ASSERT_UNREACHABLE()` (800). Fallback at line 805 (`cpumask_any(...)`) is unreachable because `sched/core.c` preserves a non-empty intersection between `unit->cpu_hard_affinity` and `cpupool_domain_master_cpumask(unit->domain)`; guests cannot modify hard affinity or offline CPUs.
  - `cpu_runqueue_match`: `BUG_ON(cpu_to_socket(peer_cpu) == XEN_INVALID_SOCKET_ID)` (871). Only reachable from boot/CPU hotplug/dom0 cpupool ops via `cpu_add_to_runqueue`, and `peer_cpu` is an active online pCPU.
  - `cpu_runqueue_siblings_match`: `ASSERT(rcpu != cpu)` (901), `ASSERT(!cpumask_intersects(...))` (925) — boot/hotplug/dom0 only.
  - `runq_assign` / `_runq_deassign` / `runq_deassign`: `ASSERT(svc->rqd == NULL)` (1139), `ASSERT(!unit_on_runq(svc))` (1149), `ASSERT(!(svc->flags & CSFLAG_scheduled))` (1150), `ASSERT(svc->rqd == c2rqd(...))` (1166) — checked all callers (`csched2_unit_wake`:2285, `csched2_unit_insert`:3239, `migrate`:2639,2652, `csched2_unit_remove`:3265); invariants hold in release builds.
  - `update_runq_load` / `update_svc_load`: `ASSERT(rqd->avgload >= 0 && rqd->b_avgload >= 0)` (1345), `ASSERT(svc->avgload >= 0)` (1406) — mathematically preserved by bounded `delta` and non-negative `load`/`unit_load`.
  - `runq_insert` / `runq_remove`: `ASSERT`s at 1444-1452 and 1482 — checked every caller (`unpark_parked_units`, `csched2_unit_wake`, `csched2_context_saved`, `migrate`, `park_unit`, `csched2_unit_sleep`, `csched2_schedule`); all hold `rqd->lock` and enforce queue-membership/scheduled state checks before calling.
  - No `domain_crash()` or `panic()` calls exist in lines 1-1495.
- Leads: none.

## i. Uninitialized data copied to a guest
- No structures are copied to guest memory in lines 1-1495.
- Checked all 5 `trace_time()` record structs (which go to dom0-only `xentrace` buffers when `tb_init_done`): `update_max_weight` (1094-1101, 4 bytes, no padding), `_runq_assign` (1120-1129, explicit `_pad` zero-initialized by C99 designated initializer), `update_runq_load` (1349-1362, explicit `_pad` zero-initialized by C99 designated initializer), `update_svc_load` (1410-1421, 16 bytes, no padding), `runq_insert` (1467-1476, 8 bytes, no padding). None contain uninitialized stack bytes.
- Leads: none.

## j. 32-bit compat translation, PV/HVM/PVH differences, and other vCPUs' state
- Credit2 lines 1-1495 have no 32-bit compat layer (`xen/common/sched/compat.c` translates `SCHEDOP_*` before entering core scheduling) and no PV/HVM/PVH branching; all domain types share `struct sched_unit` uniformly.
- Multi-vCPU scheduling units (`CONFIG_HAS_SCHED_GRANULARITY=y`) and cross-vCPU state: checked `get_fallback_cpu`, `csched2_pcpu`, `runq_insert`, `update_svc_load`, and `tickle_cpu` for use of `sched_unit_master(unit)`, `cpupool_domain_master_cpumask(unit->domain)`, and `unit_runnable(svc->unit)`; all operate consistently at `sched_unit` / `sched_resource` granularity under `rqd->lock`.
- Leads: none.

## k. XSM checks for stub domains and driver domains
- No XSM hooks are called directly in lines 1-1495.
- Checked upstream XSM gating for privileged entry points reaching helpers in this chunk:
  - `csched2_dom` (620-623) is only called in Qubes release builds from `csched2_dom_cntl` <- `sched_adjust` <- `do_domctl(XEN_DOMCTL_scheduler_op)` (`xen/common/domctl.c:784`), gated by `xsm_domctl(XSM_PRIV, d, op)` at `xen/common/domctl.c:550` (dom0-only under dummy XSM; rejects stub domains and driver domains).
  - `cpu_add_to_runqueue` (933-1058) and its topology helpers are only reached via boot/hotplug or `XEN_SYSCTL_cpupool_op`, gated by `xsm_sysctl(XSM_PRIV)` (dom0-only).
- Leads: none.

## l. Chunk XSA history and related scheduler XSAs
- `xsa-history.tsv` lists no XSAs directly touching `xen/common/sched/credit2.c`.
- Checked XSAs that touched `xen/common/sched/core.c` and `xen/common/sched/private.h` (`XSA-9`, `XSA-221`, `XSA-342`, `XSA-343`, `XSA-453`, `XSA-492`, `XSA-499`):
  - `XSA-453` (`197ecd838a`, lock wrapper inlining in `private.h`): checked lock acquisition/ordering in `credit2.c:1-1495`; `credit2.c` uses `private.h`'s `always_inline` lock helpers and `spin_lock`/`read_trylock`/`write_lock_irqsave` directly with no out-of-line wrapper bug.
  - `XSA-492` (`3ba374d388`) and `XSA-499` (`751e371c91`, dropping redundant scheduler XSM hooks in domctl/sysctl): confirmed `XEN_DOMCTL_scheduler_op` and `XEN_SYSCTL_scheduler_op` remain gated by `XSM_PRIV` before entering credit2.
  - `XSA-9` (`8e66050e32`), `XSA-221` (`e7719a0dfa`), `XSA-342`/`XSA-343` (`62bcdc4edb`): domain-creation error codes and event-channel NULL/limit checks, none of which have analogous patterns in `credit2.c:1-1495`.
- Also reviewed recent upstream `credit2.c` commits on `dev-qubes` (`/srv/qubes-lab/repos/xen`, 4.23-unstable); the post-4.22 bug fix `e4da182973` (`runq_candidate` migration-resistance stall under nested virt) lies outside this chunk (`runq_candidate` starts at line 3384), and earlier trace-padding fix `2992f4dcd5` is already present in `r44`.
- Leads: none.
