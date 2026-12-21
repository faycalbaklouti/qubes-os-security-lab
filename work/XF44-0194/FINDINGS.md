# Findings — X44-0194 (`xen/common/sched/credit2.c:1-1495`)

No leads.

## Why the bug-class pass found nothing

All 33 functions in `xen/common/sched/credit2.c:1-1495` (tree `r44`, Xen 4.22.0 + Qubes `main` queue) were reviewed line by line in source order and re-checked across bug classes `a`–`l`:

- **No guest-controlled inputs:** None of the 33 functions parse guest memory, copy to/from guest handles, or accept untrusted scalar indices or counts. All 24 guest-reachable functions (`csched2_priv`, `csched2_pcpu`, `csched2_unit`, `c2r`, `c2rqd`, `has_cap`, `smt_idle_mask_set`, `smt_idle_mask_clear`, `get_fallback_cpu`, `t2c_update`, `c2t`, `unit_on_runq`, `runq_elem`, `update_max_weight`, `_runq_assign`, `runq_assign`, `_runq_deassign`, `runq_deassign`, `update_runq_load`, `update_svc_load`, `update_load`, `runq_insert`, `runq_remove`, `tickle_cpu`) operate solely on hypervisor-owned scheduler structures (`struct scheduler`, `struct sched_unit`, `struct csched2_unit`, `struct csched2_runqueue_data`), host pCPU ids (`< nr_cpu_ids`), Xen monotonic `NOW()` timestamps, and dom0-configured weights/caps/affinities.
- **Unreachable boot/host-topology/dom0-only helpers:** 9 of the 33 functions (`cpu_nr_siblings`, `parse_credit2_runqueue`, `csched2_dom`, `same_node`, `same_socket`, `same_core`, `cpu_runqueue_match`, `cpu_runqueue_siblings_match`, `cpu_add_to_runqueue`) are unreachable by untrusted HVM/PVH qubes, PV stub domains, and driver domains under Qubes defaults (`CONFIG_DEBUG` off, `CONFIG_XSM` off / dummy policy).
- **Arithmetic, locking, and release-build `ASSERT` verification:**
  - `t2c_update` and `c2t` are protected by caller checks (`burn_credits` filters idle units and enforces `delta > 0`; `csched2_runtime` filters idle units and enforces `rt_credit > 0`) and `rqd->max_weight >= 1` / `svc->weight >= 1`, preventing divide-by-zero, negative `do_div`, and integer overflow.
  - `update_runq_load` and `update_svc_load` bound `delta` to `[0, 1ULL << W]` (default `W=20`, `P=18`), leaving 25 bits of headroom for unit count before `int64_t` overflow.
  - `get_fallback_cpu` runs under `get_sched_res(cpu)->schedule_lock` (`credit2.c:2380`), protecting `cpumask_scratch_cpu(cpu)`. While `csched2_unit_insert` (`credit2.c:3232`) invokes `csched2_res_pick` before `runq_assign` (so `svc->rqd == NULL` if `get_fallback_cpu` is reached there), both `sched_init_vcpu` and `sched_move_domain` ensure the unit's initial `master_cpu` is in its affinity mask so `get_fallback_cpu` returns at line 755 before touching `&svc->rqd->active` at line 762, and `csched2_unit_insert` is dom0-only; on all guest-reachable migration paths `svc->rqd` is non-NULL.
  - Every caller of `runq_insert`, `runq_remove`, `_runq_assign`, `_runq_deassign`, `smt_idle_mask_set`, `smt_idle_mask_clear`, and `tickle_cpu` holds `rqd->lock` and enforces queue-membership and `CSFLAG_scheduled` preconditions independently of compiled-out release `ASSERT`s.
  - All 5 `trace_time()` structures in this chunk are fully initialized with zeroed `_pad` fields and write only to dom0-only `xentrace` buffers.

## Check of `scope.tsv` reachability note

`scope.tsv` assigns `xen/common/sched/credit2.c` class `G` with the generic G10 note:
`"core services every hypercall and exit path uses (locks, RCU, timers, scheduling, allocation, string and page helpers, speculation thunks); guest debug output reaches the console code"`.

- **What is right:** Class `G` is correct for `credit2.c` as a whole and for 24/33 functions in lines 1-1495, because Credit2 is the default scheduler under Qubes OS (`CONFIG_SCHED_CREDIT2_DEFAULT=y`) and guest VMEXITs, timers, event channels, and `SCHEDOP_*` calls routinely enter Credit2 scheduling paths.
- **What is imprecise/wrong for this chunk:**
  1. The trailing clause `"guest debug output reaches the console code"` does not apply to `credit2.c` (it is generic boilerplate shared across G10 files).
  2. 9 of the 33 functions in lines 1-1495 are strictly boot/hotplug/dom0-only (`parse_credit2_runqueue`, `csched2_dom` in release builds, and the 7 `csched2_alloc_pdata` -> `cpu_add_to_runqueue` topology helpers) and are not reachable by any untrusted guest, stub domain, or driver domain.
  3. Even in the 24 guest-reachable functions, no direct guest-supplied data reaches lines 1-1495; guests only drive scheduling state transitions indirectly.
