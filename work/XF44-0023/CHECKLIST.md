# Bug-Class Audit Checklist - X44-0023

Chunk: `X44-0023` (`r44`, `xen/common/sched/core.c:2944-3514`, 17 functions, 571 lines).

## Reachability Note Check (`scope.tsv`)

`scope.tsv` marks `xen/common/sched/core.c` as class `G` because earlier chunks (`X44-0021`, `X44-0022`) contain guest-reachable `do_sched_op`, `do_poll`, `do_set_timer_op`, `vcpu_block`/`vcpu_wake`, and scheduling paths. This tail chunk (`2944-3514`) contains **no** guest-reachable hypercall, trap, I/O, or VM-event entry points under Qubes OS defaults (`CONFIG_XSM` off, dummy policy in `xen/include/xsm/dummy.h`, `CONFIG_PV_SHIM` off, `CONFIG_MEM_PAGING` off, `CONFIG_MEM_SHARING` off, no dom0 `vm_event` ring attached):

- Boot-only `__init` functions freed before domains run: `sched_get_by_name`, `sched_get_id_by_name`, `scheduler_init`, `sched_setup_dom0_vcpus`, plus `scheduler_get_default` (sole caller is `__init cpupool_create_pool` at `cpupool.c:1297`).
- Dom0-only ACPI sleep/resume (`XSM_PRIV` at `xen/arch/x86/platform_hypercall.c:254`): `schedule_dummy`, `scheduler_disable`, `scheduler_enable`.
- Dom0-only cpupool/CPU-hotplug/hypfs/debug-keys (`XSM_PRIV` at `xen/common/sysctl.c:45`, `xen/common/hypfs.c:687`, `xen/arch/x86/platform_hypercall.c:254`, or physical serial console): `sched_get_opt_cpumask`, `schedule_cpu_add`, `alloc_cpu_rm_data`, `free_cpu_rm_data`, `schedule_cpu_rm`, `scheduler_alloc`, `scheduler_free`, `schedule_dump`.
- Dormant `vm_event` waitqueue hook: `wait()` (`core.c:3483-3486`), called only via `wait_event()` in `vm_event_wait_slot()` (`xen/common/vm_event.c:508`), which is unreachable under Qubes defaults because `vm_event_check_ring()` (`vm_event.c:533`) returns `-EOPNOTSUPP` unless dom0 attaches a ring via `XEN_DOMCTL_vm_event_op` (gated by `xsm_domctl(XSM_PRIV)` at `xen/common/domctl.c:550`).
- Line 3501 (`#include "compat.c"`) pulls in `xen/common/sched/compat.c`, which is audited separately in chunk `X44-0020` and re-includes `core.c` only for `do_sched_op` (`1906-2040`, audited in `X44-0022`).

## Bug-Class Pass

### (a) Sizes, counts, and indices from a guest
- Checked all 17 functions in `xen/common/sched/core.c:2944-3514` for integer overflow, truncation, signedness, off-by-one, and upper bounds.
- No guest-controlled sizes, counts, or indices enter any function in this range.
- Checked internal integer arithmetic and bounds:
  - `sched_get_opt_cpumask` (`2949-2970`): `cpu` is a host pCPU ID from `for_each_online_cpu` or cpupool CPU ops; `opt` is `enum sched_gran` (`0..2`).
  - `sched_get_by_name` (`2992-3001`), `scheduler_init` (`3019`), `scheduler_alloc` (`3411`): loops bounded by `NUM_SCHEDULERS`.
  - `alloc_cpu_rm_data` (`3246`, `3265`): `sr->granularity - 1` assumes `sr->granularity >= 1`; `cpu_schedule_up` sets `sr->granularity = 1` (`2831`), `schedule_cpu_add` sets `sr->granularity = cpupool_get_granularity(c)` (`>= 1`), and `schedule_cpu_rm` asserts `sr->granularity` (`3334`) and resets it to `1` (`3382`).
  - `schedule_cpu_rm` (`3321`, `3342-3379`): `idx` increments up to `cpumask_weight(sr->cpus) - 1 == sr->granularity - 1`, matching `alloc_cpu_rm_data` allocation size.
  - `sched_setup_dom0_vcpus` (`3493`): loop `for ( i = 1; i < d->max_vcpus; i++ )` on boot dom0 only.
- Leads produced: none.

### (b) Guest-controlled array indices without `array_index_nospec()` / `evaluate_nospec()`
- Checked all array/per-CPU indexing in `2944-3514`: `per_cpu(cpu_sibling_mask/cpu_core_mask, cpu)` (`2959`, `2962`), `schedulers[i]` (`2997`, `3022`, `3039`, `3412`, `3419`), `idle_vcpu[cpu]` (`3085`, `3092-3093`, `3131`, `3177`, `3191`, `3262`, `3347`, `3358-3359`), `per_cpu(sched_res_idx, cpu_iter)` (`3184`, `3344`), `data->sr[idx]` (`3267-3291`, `3355-3375`).
- None of these indices come from an untrusted guest; all are internal host CPU IDs or loop counters bounded by `NUM_SCHEDULERS` or `sr->granularity`.
- Leads produced: none.

### (c) Guest memory access (double fetch, `copy_from_guest` / `copy_to_guest`, handles)
- Checked lines `2944-3514` for any `copy_from_guest`, `copy_to_guest`, `__copy_*`, `guest_handle_*`, or guest pointer dereferences.
- None exist anywhere in this chunk.
- Leads produced: none.

### (d) Locking, RCU, races with vCPU/domain teardown, use-after-free
- Checked all locks and RCU critical sections in `2944-3514`:
  - `scheduler_init` (`3090-3095`): balanced `rcu_read_lock(&sched_res_rculock)` / `rcu_read_unlock(&sched_res_rculock)`.
  - `schedule_cpu_add` (`3113-3222`): holds `sched_res_rculock` and `old_lock = pcpu_schedule_lock_irqsave(cpu, &flags)`, merges `sr_old` via `call_rcu(&sr_old->rcu, sched_res_free)`, updates `sr` fields before `smp_wmb(); sr->schedule_lock = new_lock;` (`3212-3213`), then unlocks `old_lock` (`3216`) and `sched_res_rculock` (`3222`).
  - `alloc_cpu_rm_data` (`3243-3295`): balanced `sched_res_rculock` around reading `sr` and allocating `data`.
  - `schedule_cpu_rm` (`3330-3393`): holds `sched_res_rculock` and `old_lock = pcpu_schedule_lock_irqsave(cpu, &flags)`, installs split `data->sr[idx]` with `smp_mb()` before rerouting `schedule_lock` to `&sched_free_cpu_lock` (`3374-3375`, `3385-3386`), unlocks `old_lock` (`3389`), calls `sched_deinit_pdata` (`3391`), unlocks `sched_res_rculock` (`3393`).
  - `schedule_dump` (`3444-3480`): holds `sched_res_rculock` across loop and `pcpu_schedule_lock_irqsave`/`unlock_irqrestore` per CPU (`3466-3475`).
  - **Dom0-only / non-security UAF defect noted (outside threat model):** In `free_cpu_rm_data` (`3300-3307`) called from `xen/common/sched/cpupool.c:1040` (`cpu_callback` `CPU_DOWN_FAILED`), if `cpu_down()` fails after `cpupool.c`'s `CPU_DOWN_PREPARE` succeeded (for example if `cpu_schedule_callback` fails `cpu_disable_scheduler_check()` or `stop_machine_run()` returns `-EBUSY`), `schedule_cpu_rm()` never ran, yet `free_cpu_rm_data(mem, cpu)` frees the still-live `mem->vpriv_old` and `mem->ppriv_old` (without `deinit_pdata` and while `sr->sched_priv` and `idle_vcpu[cpu]->sched_unit->priv` still point to them) and leaks any `mem->sr[]` entries allocated for `granularity > 1`. Only reachable via dom0 CPU offlining (`XSM_PRIV`); cannot be triggered by an untrusted guest, stub domain, or driver domain.
- Leads produced: none (no guest/stubdom/driver-domain reachable defect).

### (e) Reference counts (pages, domains, RCU domain locks, grants)
- Checked lines `2944-3514` for `get_page`, `put_page`, `get_domain`, `put_domain`, `rcu_lock_domain_by_id`, `rcu_unlock_domain`, and grant refcounts.
- None of those primitives appear in this chunk. `sched_res_rculock` is paired on every path in `scheduler_init`, `schedule_cpu_add`, `alloc_cpu_rm_data`, `schedule_cpu_rm`, and `schedule_dump`.
- Leads produced: none.

### (f) Error paths leaving state half-updated
- Checked every error path in `2944-3514`:
  - `scheduler_init` (`3021-3044`): **Dom0/boot-only defect noted (already fixed upstream in commit `dd8d3dc9fa`):** when `sched_test_func(f)` detects a missing mandatory callback and sets `schedulers[i] = NULL;`, it lacks `continue;`, so subsequent `sched_test_func(...)` checks and `schedulers[i]->global_init` dereference NULL during boot. Not triggerable in Qubes builds because all built-in schedulers (`credit`, `credit2`, `rtds`, `null`) populate every mandatory callback, and `__init` is unreachable from guests.
  - `schedule_cpu_add` (`3133-3146`): `IS_ERR(ppriv)` jumps to `out` unlocking RCU; `vpriv == NULL` frees `ppriv` via `sched_free_pdata` and returns `-ENOMEM` after unlocking RCU. Clean.
  - `alloc_cpu_rm_data` (`3247-3284`):
    - **Dom0-only OOM error-path defect noted (outside threat model):** When `sr->granularity > 1` (not Qubes default `cpu` granularity) and an allocation fails at `idx > 0`, the unwind loop at `3279-3280` calls `sched_res_free(&data->sr[--idx]->rcu)`, which calls `sched_free_unit_mem(sr->sched_unit_idle)` (`core.c:2788`). `sched_free_unit_mem()` (`core.c:399-401`) dereferences `unit->domain->sched_unit_list`, but `sched_alloc_unit_mem()` (`core.c:3270`) never set `unit->domain` (it is `NULL`), causing a NULL pointer dereference in dom0 CPU hotplug/cpupool unassign under OOM when `sched-gran > 1`. (Note: the same `sched_free_unit_mem` NULL-domain dereference also exists in `sched_alloc_unit_mem()` itself at `core.c:472`, which is in chunk `X44-0021`.) Unreachable from untrusted domains (requires `XSM_PRIV` `do_sysctl` or host CPU hotplug).
  - `free_cpu_rm_data` (`3300-3307`): see class (d) above regarding `CPU_DOWN_FAILED` error recovery from `cpupool.c:1040` (dom0-only).
  - `scheduler_alloc` (`3417-3424`): frees `sched` via `xfree(sched)` if `sched_init(sched)` fails. Clean.
- Leads produced: none (all noted error-path defects are boot-only or dom0-only under `XSM_PRIV`).

### (g) Hypercall continuations and preemption
- Checked all loops and call sites in `2944-3514` for hypercall continuations and unbounded guest-driven work.
- No hypercall continuations exist in this chunk. All loops iterate over `NUM_SCHEDULERS` (<= 5), host pCPU masks (`<= CONFIG_NR_CPUS = 256`), or dom0 boot `max_vcpus`. None are guest-reachable.
- Leads produced: none.

### (h) `ASSERT()`, `BUG()`, `BUG_ON()`, `domain_crash()`, `panic()`
- Inspected all 14 sites in `2944-3514`:
  - `2965`: `ASSERT_UNREACHABLE()` in `sched_get_opt_cpumask` default branch (returns `NULL` in release; unreachable from guests; `opt` is validated enum).
  - `3052`, `3058`, `3063`, `3083`, `3084`, `3088`: `BUG_ON`/`BUG`/`panic` in `__init scheduler_init` (boot only).
  - `3117-3119`: `ASSERT`s in `schedule_cpu_add` (dom0/boot only).
  - `3334-3337`: `ASSERT`s in `schedule_cpu_rm` (dom0/hotplug only).
  - `3431`: `BUG_ON(sched == &operations)` in `scheduler_free` (dom0 `cpupool_destroy` only; `cpupool_create` always allocates a fresh `struct scheduler` copy via `scheduler_alloc`).
- None are reachable by an untrusted qube, stub domain, or driver domain.
- Leads produced: none.

### (i) Uninitialized data copied to a guest
- Checked all 17 functions in `2944-3514` for copies to guest memory or shared guest pages.
- No function copies any data to guest memory.
- Leads produced: none.

### (j) 32-bit compat translation; PV/HVM/PVH differences; state of other vCPUs
- Checked lines `3500-3504`: `#ifdef CONFIG_COMPAT` includes `"compat.c"` (`xen/common/sched/compat.c`, chunk `X44-0020`), which defines `COMPAT` and re-includes `core.c` solely to compile `compat_sched_op` (`1906-2040`, chunk `X44-0022`). None of the 17 functions in `2944-3514` are compiled under `COMPAT` (`#ifndef COMPAT` at `2041` .. `#endif /* !COMPAT */` at `3504`).
- `sched_setup_dom0_vcpus` (`3489-3497`) is `#ifdef CONFIG_X86` and handles both PV and PVH dom0 during boot only.
- `wait()` (`3483-3486`) is x86/ARM common and only invoked via `vm_event_wait_slot` (only for HVM `CONFIG_VM_EVENT`, disabled by default in Qubes because no ring is enabled).
- Leads produced: none.

### (k) XSM checks for stub domains and driver domains
- Audited every external entry point that can transitively reach any of the 17 functions under Qubes defaults (`CONFIG_XSM` disabled -> `xen/include/xsm/dummy.h`):
  - `do_sysctl` (`xen/common/sysctl.c:45`): `xsm_sysctl(XSM_PRIV, op)` -> `is_control_domain(current->domain)` only; rejects AppVMs, stub domains (`XSM_DM_PRIV`), and driver domains.
  - `do_hypfs_op` (`xen/common/hypfs.c:687`): `xsm_hypfs_op(XSM_PRIV)` -> `is_control_domain(current->domain)` only.
  - `do_platform_op` (`xen/arch/x86/platform_hypercall.c:254`): `xsm_platform_op(XSM_PRIV, op->cmd)` -> `is_control_domain(current->domain)` only.
  - `do_domctl` `XEN_DOMCTL_vm_event_op` (enable/disable/resume, `xen/common/domctl.c:550`): `xsm_domctl(XSM_PRIV, d, op)` -> `is_control_domain(current->domain)` only (only `XEN_VM_EVENT_GET_VERSION` skips XSM at `domctl.c:515-522`, and it does not attach a ring or reach `wait()`).
  - `SCHEDOP_pin_override` (`xen/common/sched/core.c:2016`): `is_hardware_domain(current->domain)` only.
- No stub domain or driver domain can reach any function in this chunk.
- Leads produced: none.

### (l) Chunk's own XSA history (`xsa-history.tsv`)
- `xsa-history.tsv` lists 7 XSAs for `xen/common/sched/core.c`:
  - `XSA-9` (`8e66050e3223`): `domain_create()` returning `ERR_PTR` instead of `NULL`; touched `scheduler_init` line `3083` (`BUG_ON(IS_ERR(idle_domain))`), which is properly checked.
  - `XSA-221` (`e7719a0dfac7`): `do_poll()` NULL deref on evtchn bucket (in `X44-0022`, outside `2944-3514`).
  - `XSA-342` & `XSA-343` (`62bcdc4edbf6`): `do_poll()` 32-bit evtchn limit / locking race (in `X44-0022`, outside `2944-3514`).
  - `XSA-453` (`197ecd838a2a`): always-inline locking wrappers with speculation barriers (`pcpu_schedule_lock_irqsave`, etc.); checked all lock sites in `2944-3514` (`3159`, `3340`, `3466`), which all use the inlined `pcpu_schedule_lock_irqsave` helper in `private.h`.
  - `XSA-492` (`3ba374d3886f`): dropped `.scheduler_op()` domctl hook into `xsm_domctl()` (outside `2944-3514`).
  - `XSA-499` (`751e371c913c`): dropped `.scheduler_op()` sysctl hook into `xsm_sysctl()` (outside `2944-3514`).
- Verified none of these XSA defect classes recur in `2944-3514`.
- Leads produced: none.
