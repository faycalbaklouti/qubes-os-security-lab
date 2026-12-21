No leads

## Why the bug-class pass found no security leads

All 17 functions in chunk `X44-0023` (`xen/common/sched/core.c:2944-3514`, tree `r44`) are unreachable by an untrusted HVM/PVH qube, stub domain, or driver domain under Qubes OS defaults:

- Five are boot-only (`__init` or called exclusively from `__init`): `sched_get_by_name`, `sched_get_id_by_name`, `scheduler_init`, `scheduler_get_default`, and `sched_setup_dom0_vcpus`.
- Three are host ACPI sleep/resume functions gated by `xsm_platform_op(XSM_PRIV)`: `schedule_dummy`, `scheduler_disable`, and `scheduler_enable`.
- Eight are cpupool, CPU-hotplug, hypfs, or debug-keyhandler routines gated by `XSM_PRIV` (`do_sysctl`, `do_hypfs_op`, `do_platform_op`) or physical serial console input: `sched_get_opt_cpumask`, `schedule_cpu_add`, `alloc_cpu_rm_data`, `free_cpu_rm_data`, `schedule_cpu_rm`, `scheduler_alloc`, `scheduler_free`, and `schedule_dump`.
- One (`wait`) is called exclusively by `wait_event()` in `vm_event_wait_slot()` (`xen/common/vm_event.c:508`), which requires an attached `vm_event` ring; Qubes OS never attaches `vm_event` rings, and enabling one requires `XEN_DOMCTL_vm_event_op` gated by `xsm_domctl(XSM_PRIV)` (`xen/common/domctl.c:550`).

Note on `scope.tsv`: `xen/common/sched/core.c` as a whole is class `G` because earlier chunks (`X44-0021`, `X44-0022`) contain guest-reachable `do_sched_op`, `do_poll`, `do_set_timer_op`, and scheduler core paths; the tail slice `2944-3514` contains only boot, dom0 administration, CPU hotplug, ACPI sleep, debug-dump, and unused `vm_event` waitqueue code. Tree `r43` (`xen/common/sched/core.c:2905-3475`) is byte-for-byte identical to `r44` (`2944-3514`) across the entire chunk.

## Non-security / dom0-only bugs noted (outside threat model, not queued as leads)

Per the threat model ("dom0 and the toolstack are trusted: a bug only dom0 can trigger is not a security issue. Note it only when it's a clear bug"), three clear non-security bugs exist in this chunk and are noted for completeness:

1. **`free_cpu_rm_data()` (`xen/common/sched/core.c:3300-3307`) called on `CPU_DOWN_FAILED` (`xen/common/sched/cpupool.c:1035-1044`) — dom0-only UAF/corruption + memory leak:**
   When dom0 initiates CPU offlining (`cpu_down()`), `cpupool.c`'s `CPU_DOWN_PREPARE` callback allocates `mem = alloc_cpu_rm_data(cpu, true)` storing pointers to the CPU's still-active `sr->sched_priv` (`ppriv_old`) and `idle_vcpu[cpu]->sched_unit->priv` (`vpriv_old`), plus `sr->granularity - 1` newly allocated `mem->sr[]` structs. If a later `CPU_DOWN_PREPARE` notifier fails (e.g., `cpu_schedule_callback` returns `-EADDRINUSE` from `cpu_disable_scheduler_check()` when a vCPU has `affinity_broken` set) or `stop_machine_run()` returns `-EBUSY`, `CPU_DYING` / `schedule_cpu_rm()` never runs. `cpu_down()` then runs `CPU_DOWN_FAILED`, where `cpupool.c:1040` calls `free_cpu_rm_data(mem, cpu)`:
   - It frees the still-live `ppriv_old` and `vpriv_old` (without `sched_deinit_pdata()`, leaving the CPU's `sr->sched_priv`, `idle_vcpu[cpu]->sched_unit->priv`, and Credit2's `prv->initialized` / `rqd->active` referencing freed memory), and then `cpupool_cpu_add()` tries to re-add the CPU whose `sr->scheduler` is still Credit2.
   - It never frees the unused `mem->sr[0..gran-2]` resources allocated when `granularity > 1`.
   - Still present in upstream `HEAD` (`/srv/qubes-lab/repos/xen`, introduced by `d844736896`) and identical in `r43`. Dom0-only (`XSM_PRIV` gates CPU offlining).

2. **`alloc_cpu_rm_data()` (`xen/common/sched/core.c:3277-3284`) OOM unwind NULL dereference when `sr->granularity > 1` — dom0-only crash:**
   In `alloc_cpu_rm_data()`, `data->sr[idx]->sched_unit_idle = sched_alloc_unit_mem()` allocates a zeroed `struct sched_unit` with `unit->domain == NULL` (only set later in `schedule_cpu_rm()` via `sched_domain_insert_unit()`). If allocation fails for a later `idx > 0`, the unwind loop calls `sched_res_free(&data->sr[--idx]->rcu)` -> `sched_free_unit_mem(sr->sched_unit_idle)` (`core.c:2788`), which unconditionally dereferences `d = unit->domain` at `if ( d->sched_unit_list == unit )` (`core.c:401`), triggering a NULL pointer dereference. Requires dom0 CPU offlining or cpupool CPU unassignment under OOM with non-default `sched-gran` (`core` or `socket`); still present in upstream `HEAD` and `r43`.

3. **`scheduler_init()` (`xen/common/sched/core.c:3021-3044`) missing `continue` after dropping a scheduler — boot-only, already fixed upstream:**
   When `sched_test_func(f)` sets `schedulers[i] = NULL`, execution falls through to subsequent `sched_test_func(...)` checks and `schedulers[i]->global_init`, dereferencing NULL. Cannot trigger with Qubes' built-in schedulers (`credit`, `credit2`, `rtds`, `null` all define every required callback) and already fixed upstream in commit `dd8d3dc9fa` ("xen/sched: fix scheduler callback verification on init").
