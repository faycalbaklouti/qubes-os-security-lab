## LEAD X44-0195-01 | xen/common/sched/credit2.c:2545 | csched2_res_pick() omits `min_rqd = min_s_rqd` in soft-affinity branch, overwriting another runqueue's `pick_bias`

- **Path from attacker to line:**
  1. Guest (HVM, PVH, or PV stub domain) executes a CPU-bound workload on a multi-runqueue host (>1 socket, or >16 pCPUs in one socket per `MAX_CPUS_RUNQ = 16`), triggering credit epoch resets in `csched2_schedule()` (`xen/common/sched/credit2.c:3720-3723`).
  2. `balance_load()` (`credit2.c:2701-2877`) selects a running unit and calls `migrate()` (`credit2.c:2639-2647`), setting `_VPF_migrating`, `CSFLAG_runq_migrate_request`, and `svc->migrate_rqd = trqd`, and tickling the CPU.
  3. On context switch out, `sched_context_switched()` -> `unit_context_saved()` (`xen/common/sched/core.c:2343`) -> `sched_unit_migrate_finish()` (`core.c:1156`) calls `sched_pick_resource()` -> `csched2_res_pick()` (`credit2.c:2353`).
  4. If the unit arrives without `CSFLAG_runq_migrate_request` (e.g., via `csched2_unit_insert()` at `credit2.c:3232`, or a `vcpu_set_affinity()` / `vcpu_temporary_affinity()` migration, or a `sched_unit_migrate_finish()` retry iteration at `core.c:1156` after `__test_and_clear_bit(__CSFLAG_runq_migrate_request)` cleared the flag on iteration 1 and the target runqueue lock did not match `new_lock` at `core.c:1158`), execution enters the runqueue scan at `credit2.c:2439-2547`.
  5. Note that on the very first `sched_unit_migrate_finish()` iteration for a cross-runqueue migration triggered by `balance_load()`, `old_lock == new_lock` (because `old_cpu == new_cpu` initially at `core.c:1129`). Iteration 1 calls `csched2_res_pick()`, clears `CSFLAG_runq_migrate_request`, and returns a CPU on `trqd` whose lock != `new_lock`, so `core.c:1158` fails, `pick_called` becomes `true`, locks are re-taken for `(old_cpu, new_cpu)` on iteration 2 (`core.c:1149-1153` succeeds unless affinity/cpupool changed). Thus reaching lines 2497-2547 from `balance_load()` requires either an affinity/online change between iterations or `migrate_rqd` not intersecting hard affinity; otherwise it is reached on `csched2_unit_insert()` (domain/vCPU creation) and `vcpu_set_affinity()` / `vcpu_temporary_affinity()`.

- **What the attacker controls and what goes wrong:**
  In `csched2_res_pick()` (`xen/common/sched/credit2.c:2497-2547`):
  ```c
      if ( has_soft && min_s_rqd )
      {
          cpumask_and(cpumask_scratch_cpu(cpu), cpumask_scratch_cpu(cpu),
                      unit->cpu_soft_affinity);
          cpumask_and(cpumask_scratch_cpu(cpu), cpumask_scratch_cpu(cpu),
                      &min_s_rqd->active);
      }
      else if ( min_rqd )
      {
          cpumask_and(cpumask_scratch_cpu(cpu), cpumask_scratch_cpu(cpu),
                      &min_rqd->active);
      }
      else
      {
          new_cpu = get_fallback_cpu(svc);
          min_rqd = c2rqd(new_cpu);
          min_avgload = min_rqd->b_avgload;
          goto out_up;
      }

      new_cpu = cpumask_cycle(min_rqd->pick_bias, cpumask_scratch_cpu(cpu));
      min_rqd->pick_bias = new_cpu;
      BUG_ON(new_cpu >= nr_cpu_ids);
  ```
  - **Defect (`shown`):** When `has_soft && min_s_rqd` is true (`2497-2518`), `cpumask_scratch_cpu(cpu)` is narrowed to CPUs in `min_s_rqd->active`, but `min_rqd` is **not** updated to `min_s_rqd` (nor is `min_avgload` updated to `min_s_avgload`). Whenever a non-soft-affinity runqueue had a strictly lower `b_avgload` than `min_s_rqd`, `min_rqd != min_s_rqd` (yet `min_rqd` is guaranteed non-NULL because any `rqd` satisfying `rqd_avgload < min_s_avgload <= MAX_LOAD` also satisfies `rqd_avgload < MAX_LOAD`, ensuring `min_rqd` was set at least once).
  - **Consequence 1 (`shown`):** Line 2546 writes `min_rqd->pick_bias = new_cpu`, where `new_cpu` belongs to `min_s_rqd` (a different runqueue, typically on a different NUMA node / socket), **not** to `min_rqd`. In addition, line 2545 cycles from `min_rqd->pick_bias` instead of `min_s_rqd->pick_bias`, and line 2559-2562 traces `min_rqd->id` and `min_avgload` instead of `min_s_rqd`.
  - **Consequence 2 (`shown`):** `cpu_runqueue_match()` (`credit2.c:867-878`) uses `unsigned int peer_cpu = rqd->pick_bias;` as the topology representative of `rqd` (checking `same_socket(peer_cpu, cpu)` / `same_node(peer_cpu, cpu)` / `same_core(peer_cpu, cpu)` and `BUG_ON(cpu_to_socket(peer_cpu) == XEN_INVALID_SOCKET_ID)` at line 871). Once `min_rqd->pick_bias` holds a CPU from `min_s_rqd`, `min_rqd` appears to belong to `min_s_rqd`'s socket/node/core during subsequent CPU hotplug or cpupool additions. Worse, `csched2_deinit_pdata()` (`credit2.c:4107-4108`) only updates `rqd->pick_bias` on the runqueue `spc->rqd` that owns the offlined `cpu` (`else if ( rqd->pick_bias == cpu ) rqd->pick_bias = cpumask_first(&rqd->active);`). If dom0 later offlines `new_cpu` (which lives in `min_s_rqd`, not `min_rqd`), `min_rqd->pick_bias` is **never** updated and keeps pointing at the offline `new_cpu` whose `cpu_data[new_cpu].phys_proc_id == XEN_INVALID_SOCKET_ID` (`xen/arch/x86/include/asm/cpufeature.h:94`). When a CPU is subsequently added to the cpupool (`cpu_add_to_runqueue()` -> `cpu_runqueue_match()`), line 871 hits `BUG_ON(cpu_to_socket(peer_cpu) == XEN_INVALID_SOCKET_ID)`, crashing the host.
  - **Note on `BUG_ON(new_cpu >= nr_cpu_ids)` at line 2547 (`shown` not triggered here):** Because `min_s_rqd` was only set when `cpumask_intersects(cpumask_scratch & rqd->active, cpu_soft_affinity)` was true while holding `prv->lock` read lock and the unit schedule lock, `cpumask_scratch_cpu(cpu)` at line 2545 is non-empty, so `cpumask_cycle()` wraps around to `cpumask_first()` and always returns `< nr_cpu_ids`.

- **Preconditions under Qubes defaults (and what could not be established):**
  - Requires `has_soft_affinity(unit)` to be true (`unit->soft_aff_effective` set and `cpu_soft_affinity` a strict subset of the cpupool's online CPUs) AND at least two credit2 runqueues (`>1` socket or `>16` pCPUs in one socket) where a runqueue outside `cpu_soft_affinity` has lower load than `min_s_rqd`.
  - **Qubes defaults:** `libxl__domain_build_info_setdefault()` (`tools/libs/light/libxl_create.c:249`) defaults `b_info->numa_placement` to `true`, which in `libxl__build_pre()` (`tools/libs/light/libxl_dom.c:266-315`) sets per-vCPU soft affinity to a chosen NUMA node's CPUs on multi-NUMA hosts (unless disabled by the caller). Qubes' `qubes-core-admin/templates/libvirt/xen.xml:20` sets `<vcpu placement="static">{{ vm.vcpus }}</vcpu>` without `<cputune>` soft affinity; whether Qubes' libvirt (`12.8.0`) libxl driver leaves `b_info->numa_placement` at libxl's default (`true`) or sets it to `false` when `placement="static"` is **unknown** (the upstream libvirt source tree is not checked out on `aws`; only `qubes-core-libvirt` patches and spec are present). Even when `has_soft_affinity()` is true on a multi-NUMA host, turning the corrupted `pick_bias` into the `BUG_ON` host crash at line 871 additionally requires dom0 to offline `new_cpu` and then online/add a CPU to the cpupool (dom0-only `XSM_PRIV` operations).
  - Guests cannot modify their own `cpu_soft_affinity` (`XEN_DOMCTL_vcpuaffinity` is `XSM_PRIV`).

- **Decisive observation for a lab test:**
  On a host with >=2 credit2 runqueues and a domain with `cpu_soft_affinity` restricted to runqueue B while runqueue A has lower `b_avgload`, trigger `csched2_res_pick()` (e.g., via `xl vcpu-pin` or `xl create` with soft affinity). Inspecting the credit2 debug dump (`xl debug-keys r`) will show runqueue A's `pick_bias` set to a pCPU belonging to runqueue B (outside runqueue A's `active` mask). If dom0 subsequently offlines that pCPU and adds a CPU back to the cpupool, Xen panics at `credit2.c:871` (`BUG_ON(cpu_to_socket(peer_cpu) == XEN_INVALID_SOCKET_ID)`).

- **Duplicate search:**
  - `git log -L 2490,2550:xen/common/sched/credit2.c` in newest upstream `/srv/qubes-lab/repos/xen` (`HEAD` `119f9b8f47`, dev-qubes 4.23-unstable): **unfixed**; identical code at lines 2495-2546 (`min_rqd = min_s_rqd` has been missing since commit `a5948a2b52`, Aug 2017, and preserved through `9c84bc0046`, Feb 2020).
  - `xsa-history.tsv`: no XSAs for `xen/common/sched/credit2.c`.
  - Tracker grep (`/srv/qubes-lab/tracker`): no mentions of `min_s_rqd` or this bug.

- **Other tree (`r43`):**
  Identical code in `/srv/lanes/xenwave/trees/r43/xen/common/sched/credit2.c:2490-2540`.

- **Variants (`xenidx.py`):**
  - Ran `xenidx.py similar r44:xen/common/sched/credit2.c:csched2_res_pick -k 15` and `xenidx.py query --tree r44 "runqueue soft affinity pick_bias min_rqd" -k 15`.
  - Checked top hits:
    - `xen/common/sched/credit.c:_csched_cpu_pick` (`731-868`): uses a single `spc` updated on the chosen CPU (`spc = CSCHED_PCPU(nxt)`) and commits `spc->idle_bias = cpu`; no mismatch.
    - `xen/common/sched/rt.c:runq_pick` (`1030-1072`): no `pick_bias` or separate soft-affinity runqueue variable.
    - `xen/common/sched/null.c:pick_res` (`272-342`): no `pick_bias` or per-runqueue pointer mismatch.
    - `xen/common/sched/credit2.c:get_fallback_cpu` (`732-806`), `runq_tickle` (`1601-1778`), `migrate` (`2616-2681`): no separate `min_s_rqd` vs `min_rqd` split.

- **Optional features/modes/parameters:**
  - `sched=credit2`: Qubes default (`CONFIG_SCHED_DEFAULT="credit2"` in `qubes-vmm-xen/config:98`). Guest cannot change.
  - Multiple runqueues (`>1` socket or `>16` pCPUs per socket, `sched_credit2_max_cpus_runqueue=16` default at `credit2.c:495-496`): depends on host hardware topology; guest cannot change.
  - Per-vCPU `cpu_soft_affinity` (from `libxl` `numa_placement` default `true` in `libxl_create.c:249` on multi-NUMA hosts, or explicit dom0 `xl vcpu-pin`): Qubes libvirt behavior for `<vcpu placement="static">` is `unknown`; guest cannot change.
  - CPU hotplug / cpupool CPU removal (for the `BUG_ON` escalation): off by default, dom0-only (`XSM_PRIV`); guest cannot trigger.

- **Ratings:**
  - `defect: high` — Clear, unambiguous logic bug (`min_rqd = min_s_rqd;` missing in `if ( has_soft && min_s_rqd )`) that writes a foreign runqueue's CPU into `min_rqd->pick_bias` and can later trigger a host `BUG_ON` during CPU hotplug.
  - `trigger under Qubes defaults: low` — Requires a multi-NUMA/multi-runqueue host with soft affinity active, and escalating from wrong `pick_bias` to a host crash (`BUG_ON` at `credit2.c:871`) requires dom0 to perform CPU offlining and re-addition; untrusted guests cannot set soft affinity or trigger CPU hotplug.

---

## LEAD X44-0195-02 | xen/common/sched/credit2.c:2765 | `balance_load()` reads stale `st.orqd` and dereferences/trylocks freed `csched2_runqueue_data` after dropping `prv->lock` (plus `migrate_rqd` in `csched2_res_pick()`)

- **Path from attacker to line:**
  1. Guest (HVM, PVH, or PV stub domain) runs CPU-bound workload on a multi-runqueue host, causing credit resets in `csched2_schedule()` (`xen/common/sched/credit2.c:3720-3723`) -> `balance_load()` (`credit2.c:2701`).
  2. Concurrently, dom0 removes the last pCPU from a credit2 runqueue via CPU offlining (`XENPF_cpu_offline`) or cpupool CPU unassignment (`XEN_SYSCTL_cpupool_op` `UNASSIGN_CPU`), invoking `schedule_cpu_rm()` -> `csched2_deinit_pdata()` (`credit2.c:4060`) -> `free_cpu_rm_data()` -> `csched2_free_pdata()` (`credit2.c:4120-4146`).

- **What the attacker controls and what goes wrong:**
  In `balance_load()` (`xen/common/sched/credit2.c:2729-2811`):
  ```c
      list_for_each_entry ( rqd, &prv->rql, rql )
      {
          s_time_t delta;

          st.orqd = rqd;

          if ( st.orqd == st.lrqd
               || !spin_trylock(&st.orqd->lock) )
              continue;

          update_runq_load(ops, st.orqd, 0, now);

          delta = st.lrqd->b_avgload - st.orqd->b_avgload;
          if ( delta < 0 )
              delta = -delta;

          if ( delta > st.load_delta )
          {
              st.load_delta = delta;
              max_delta_rqd = rqd;
          }

          spin_unlock(&st.orqd->lock);
      }

      /* Minimize holding the private scheduler lock. */
      read_unlock(&prv->lock);
      if ( !max_delta_rqd )
          goto out;

      {
          s_time_t load_max;
          int cpus_max;

          load_max = st.lrqd->b_avgload;
          if ( st.orqd->b_avgload > load_max )
              load_max = st.orqd->b_avgload;

          cpus_max = max(st.lrqd->nr_cpus, st.orqd->nr_cpus);
          ...
      }

      st.orqd = max_delta_rqd;
      if ( !spin_trylock(&st.orqd->lock) )
          goto retry;

      /* Make sure the runqueue hasn't been deactivated since we released prv->lock */
      if ( unlikely(st.orqd->id < 0) )
          goto out_up;
  ```
  And in `csched2_free_pdata()` (`credit2.c:4130-4145`):
  ```c
      write_lock_irqsave(&prv->lock, flags);

      rqd = spc->rqd;
      ...
      rqd->refcnt--;
      if ( !rqd->refcnt )
          list_del(&rqd->rql);
      else
          rqd = NULL;

      write_unlock_irqrestore(&prv->lock, flags);

      xfree(rqd);
      xfree(pcpu);
  ```
  - **Defect 1 (`shown`):** Between `read_unlock(&prv->lock)` (`2755`) and `st.orqd = max_delta_rqd` (`2804`), lines `2765-2777` read `st.orqd->b_avgload`, `st.orqd->nr_cpus`, and `st.orqd->id` where `st.orqd` still points to the **last** `rqd` visited by `list_for_each_entry` (`2733`), which can be `st.lrqd` itself or an unrelated runqueue (not `max_delta_rqd`), and is read without holding either `prv->lock` or `st.orqd->lock`. This computes the wrong `load_max` / `cpus_max` threshold on systems with >=3 runqueues or when `st.lrqd` is last in `prv->rql`.
  - **Defect 2 (`shown`):** Commit `9c84bc0046` (Feb 2020) converted `prv->rqd[]` from a static array (where deactivated slots stayed allocated with `rqd->id = -1`) to dynamically allocated `struct csched2_runqueue_data` objects freed directly via `xfree(rqd)` in `csched2_free_pdata()` (`4144`) with **no RCU grace period** and **without ever setting `rqd->id = -1`**. However:
    1. `balance_load()` drops `prv->lock` at line `2755`, then dereferences `st.orqd` (`2765-2777`), executes `spin_trylock(&max_delta_rqd->lock)` (`2805`), and checks the now-dead guard `if ( unlikely(st.orqd->id < 0) )` (`2809`). If `csched2_free_pdata()` runs on another CPU after line `2755`, `max_delta_rqd` (and `st.orqd`) is freed by `xfree(rqd)`, causing a **use-after-free** (read + atomic spinlock write to freed heap memory, and if `nr_cpus == 0` while not yet freed, `st.orqd->id` is still `>= 0` so balancing proceeds into a deactivated runqueue with empty `active` mask).
    2. Similarly, `migrate()` (`credit2.c:2642`) saves the raw pointer `svc->migrate_rqd = trqd`, and `csched2_res_pick()` (`credit2.c:2403-2422`) later dereferences `svc->migrate_rqd->id < 0` and `&svc->migrate_rqd->active` under `read_trylock(&prv->lock)` without verifying that `svc->migrate_rqd` is still in `prv->rql` — if `csched2_free_pdata()` freed `trqd` before `csched2_res_pick()` ran, line `2403` is a **use-after-free**.
  - **Consequence (`shown` for wrong threshold; `inferred` for heap UAF under concurrent dom0 CPU removal):** Incorrect load-balance threshold check on >=3 runqueues or when `lrqd` is tail of `rql`; Xen heap use-after-free / spinlock corruption if dom0 removes the last CPU of a runqueue concurrently with `balance_load()` or a pending `CSFLAG_runq_migrate_request`.

- **Preconditions under Qubes defaults (and what could not be established):**
  - Defect 1 (wrong `st.orqd` threshold): occurs on any host with >=2 credit2 runqueues whenever `lrqd` is last on `prv->rql` or >=3 runqueues exist, with no security impact (only miscomputes whether to skip balancing).
  - Defect 2 (UAF on `rqd`): requires dom0 to remove the last CPU of a credit2 runqueue (`xl cpupool-cpu-remove` or `xenpm`/CPU hotplug offlining, both gated by `XSM_PRIV`) concurrently with `balance_load()` or a pending `CSFLAG_runq_migrate_request`. Qubes OS defaults do not create extra cpupools or offline host CPUs at runtime (except S3 suspend/resume, where `cpu_callback` skips `cpupool_cpu_remove` when `system_state > SYS_STATE_active` per `cpupool.c:1054,1067,1074`). Guests cannot trigger CPU removal or cpupool ops.

- **Decisive observation for a lab test:**
  On a multi-runqueue host (e.g., `credit2_runqueue=cpu`), run CPU-intensive guests while dom0 repeatedly removes and re-adds CPUs from the cpupool (`xl cpupool-cpu-remove` / `xl cpupool-cpu-add`). Under a debug/poisoned-heap Xen build (or KASAN/freed-memory poison `0x55...`), `balance_load()` at `2765`/`2805` or `csched2_res_pick()` at `2403` dereferences a freed `csched2_runqueue_data` (faulting or spinning on poisoned lock memory).

- **Duplicate search:**
  - `git log -L 2750,2785:xen/common/sched/credit2.c` and `git log -L 4120,4146:xen/common/sched/credit2.c` in newest upstream `/srv/qubes-lab/repos/xen` (`HEAD` `119f9b8f47`): **unfixed**; UAF introduced by commit `9c84bc0046` (Feb 2020) when `prv->rqd[]` was replaced by `xfree(rqd)` without updating `balance_load()` or `svc->migrate_rqd`, and stale `st.orqd` pre-dates `ab8bc19850`.
  - `xsa-history.tsv`: no XSAs for `xen/common/sched/credit2.c`.
  - Tracker grep (`/srv/qubes-lab/tracker`): no prior report of `balance_load()` / `migrate_rqd` `xfree(rqd)` UAF or stale `st.orqd`.

- **Other tree (`r43`):**
  Identical code in `/srv/lanes/xenwave/trees/r43/xen/common/sched/credit2.c:2758-2804`, `2396-2416`, and `4113-4139`.

- **Variants (`xenidx.py`):**
  - Ran `xenidx.py similar r44:xen/common/sched/credit2.c:balance_load -k 15` and `xenidx.py query --tree r44 "unlock rwlock then dereference or trylock removed runqueue" -k 15`.
  - Checked `credit2.c:csched2_res_pick` (`2403`, included in this lead via `svc->migrate_rqd`), `credit2.c:csched2_deinit_pdata` (`4100-4106`, never sets `rqd->id = -1`), and `credit2.c:csched2_free_pdata` (`4136-4145`, frees `rqd` without `call_rcu`). Other schedulers (`credit.c:csched_load_balance`, `rt.c`) do not dynamically free per-runqueue structs via `xfree()`.

- **Optional features/modes/parameters:**
  - `sched=credit2`: Qubes default (`qubes-vmm-xen/config:98`). Guest cannot change.
  - Multiple runqueues (`>1` socket or `>16` pCPUs per socket): hardware-dependent default (`MAX_CPUS_RUNQ = 16`); guest cannot change.
  - Runtime CPU offlining or cpupool CPU removal: not used under Qubes defaults; dom0-only (`XSM_PRIV`); guest cannot change.

- **Ratings:**
  - `defect: high` — Definite UAF / dead `id < 0` check left behind by commit `9c84bc0046` in both `balance_load()` and `csched2_res_pick()`, plus unlocked read of stale `st.orqd` at `2765-2777`.
  - `trigger under Qubes defaults: low` — Triggering the UAF requires dom0 to remove the last pCPU of a runqueue via CPU hotplug or cpupool ops while guests are running; untrusted guests cannot remove CPUs, and Qubes does not perform runtime cpupool/CPU removal by default.

---

## LEAD X44-0195-03 | xen/common/sched/credit2.c:2664 | `migrate()` moves a non-running unit to a different pCPU without updating `per_cpu(sched_urgent_count)` and overrides `csched2_unit_migrate()`'s `new_cpu` (duplicate of XV-003 / V-003-01 & X44-0021-02)

- **Path from attacker to line:**
  1. Any guest (HVM, PVH, or PV stub domain) blocks a vCPU via `SCHEDOP_poll` (e.g., Linux PV spinlocks), setting `v->is_urgent = true` and incrementing `per_cpu(sched_urgent_count, old_cpu)` (`xen/common/sched/core.c:250-258`).
  2. Either:
     - **Path A (`balance_load()` direct migration):** On a host with >=2 credit2 runqueues, `csched2_schedule()` -> `reset_credit()` -> `balance_load()` (`credit2.c:2874-2877`) calls `migrate(ops, svc, trqd, now)` directly on a blocked unit (`!(svc->flags & CSFLAG_scheduled)`), executing `credit2.c:2648-2680`.
     - **Path B (`sched_unit_migrate_finish()` via `csched2_unit_migrate()`):** `sched_unit_move_locked()` (`core.c:1054-1067`) transfers `sched_urgent_count` from `old_cpu` to `new_cpu` (picked by `csched2_res_pick()`, which also set `trqd->pick_bias = new_cpu` at `2422`/`2546`), then calls `csched2_unit_migrate(ops, unit, new_cpu)` (`credit2.c:2885-2909`) -> `migrate(ops, svc, trqd, now)` (`credit2.c:2906`).

- **What the attacker controls and what goes wrong:**
  In `migrate()` (`xen/common/sched/credit2.c:2660-2668`):
  ```c
          cpumask_and(cpumask_scratch_cpu(cpu), unit->cpu_hard_affinity,
                      cpupool_domain_master_cpumask(unit->domain));
          cpumask_and(cpumask_scratch_cpu(cpu), cpumask_scratch_cpu(cpu),
                      &trqd->active);
          sched_set_res(unit,
                        get_sched_res(cpumask_cycle(trqd->pick_bias,
                                                    cpumask_scratch_cpu(cpu))));
          trqd->pick_bias = sched_unit_master(unit);
          ASSERT(sched_unit_master(unit) < nr_cpu_ids);
  ```
  - **Defect (`shown`):**
    1. In Path A (`balance_load()` -> `migrate()`), `sched_set_res()` changes `v->processor` from `old_cpu` to the new CPU in `trqd` without transferring `per_cpu(sched_urgent_count)` for urgent vCPUs (`v->is_urgent == 1`). When the vCPU later wakes (`vcpu_urgent_count_update()`, `core.c:242-249`) or is destroyed (`sched_destroy_vcpu()`, `core.c:857-858`), it decrements the new CPU's count (wrapping to `-1` / negative) while `old_cpu` permanently retains `+1`.
    2. In Path B (`sched_unit_move_locked()` -> `csched2_unit_migrate()` -> `migrate()`), `migrate()` ignores `new_cpu` and calls `cpumask_cycle(trqd->pick_bias, ...)` after `csched2_res_pick()` already set `trqd->pick_bias = new_cpu`, placing the unit on the *next* CPU in `trqd` (when `trqd` has >=2 compatible CPUs) rather than `new_cpu`, causing the same permanent `+1`/`-1` `sched_urgent_count` drift.
  - **Consequence (`shown`):** `sched_has_urgent_vcpu()` (`xen/include/xen/sched.h:1110-1113`) returns `!!atomic_read(&per_cpu(sched_urgent_count, smp_processor_id()))` (true for both `+1` and `-1`), permanently preventing affected pCPUs from entering deep ACPI/mwait C-states (limiting them to C1) until CPU offline/online. No crash, memory corruption, or cross-domain data leak.

- **Preconditions under Qubes defaults (and what could not be established):**
  - Requires default `credit2` scheduler with >=2 runqueues (`>1` socket, or `>16` pCPUs in one socket per `MAX_CPUS_RUNQ = 16`). Any HVM/PVH/PV guest can issue `SCHEDOP_poll`.

- **Decisive observation for a lab test:**
  Already confirmed from source by `XV-003` (`VERIFY.md` / `VARIANTS.md`); a lab test would observe `per_cpu(sched_urgent_count)` becoming non-zero (`+1` and `-1`) on idle pCPUs after cross-runqueue migration of `SCHEDOP_poll`-blocked vCPUs, blocking deep C-state residency in `xenpm get-cxstat`.

- **Duplicate search:**
  - **Duplicate of prior wave findings:** Already tracked in `/srv/qubes-lab/tracker/work/XF44-0021/FINDINGS.md` (`X44-0021-02`) and `/srv/qubes-lab/tracker/work/XV-003/VARIANTS.md` (`V-003-01`, verdict `confirmed-source`, non-security).
  - Newest upstream `/srv/qubes-lab/repos/xen` (`HEAD` `119f9b8f47`): unchanged / unfixed.
  - `xsa-history.tsv`: no XSAs for `xen/common/sched/credit2.c`.

- **Other tree (`r43`):**
  Identical code in `/srv/lanes/xenwave/trees/r43/xen/common/sched/credit2.c:2653-2661` and `2878-2902`.

- **Variants (`xenidx.py`):**
  - Already exhaustively checked in `XV-003/VARIANTS.md` (`V-003-01` and `V-003-02` for `sched_move_domain()`).

- **Optional features/modes/parameters:**
  - `sched=credit2`: Qubes default (`qubes-vmm-xen/config:98`). Guest cannot change.
  - Multiple runqueues (`>1` socket or `>16` pCPUs per socket, `sched_credit2_max_cpus_runqueue=16`): hardware-dependent default; guest cannot change.
  - `SCHEDOP_poll`: available to all HVM, PVH, and PV guests by default.

- **Ratings:**
  - `defect: medium` — Clear functional/power-management accounting bug (`sched_urgent_count` permanently drifts to `+1`/`-1`), but no crash, corruption, or isolation impact.
  - `trigger under Qubes defaults: high` — Triggerable by any guest using `SCHEDOP_poll` on hosts with >=2 credit2 runqueues (>16 pCPUs or >1 socket).

---

## Non-Security / Dom0-Only Notes (Not Queued as Security Leads)

Per the threat model ("dom0 and the toolstack are trusted: a bug only dom0 can trigger is not a security issue. Note it only when it's a clear bug"), two additional dom0-only CPU-cap bugs were observed in this chunk (`Qubes OS` does not set credit2 CPU caps by default, and `XEN_DOMCTL_scheduler_op` is `XSM_PRIV`):

1. **`replenish_domain_budget()` (`credit2.c:2153`) races with `csched2_dom_cntl(cap=0)` (`credit2.c:3079`):** When dom0 disables a domain's CPU cap (`cap = 0`), `csched2_dom_cntl()` calls `stop_timer(&sdom->repl_timer)` (`3079`), which does not wait for an in-flight `replenish_domain_budget()` callback on another CPU. If `replenish_domain_budget()` is already executing (`2089-2153`), its unconditional `set_timer(&sdom->repl_timer, sdom->next_repl)` at line `2153` re-arms the periodic replenishment timer even though `sdom->cap` is now `0`, leaving the timer firing every 10ms until domain destruction.
2. **`park_unit()` / `unpark_parked_units()` vs `csched2_unit_remove()` (`credit2.c:1945, 2041, 3259`):** `csched2_unit_remove()` (called during dom0 `sched_move_domain()` / cpupool migration while `domain_pause(d)` is held) does not remove `svc->parked_elem` from `sdom->parked_units` or clear `_VPF_parked`, and `sched_move_domain()` frees `old_units` (`csched2_free_udata()` -> `xfree(svc)`) before `csched2_free_domdata()` calls `kill_timer(&sdom->repl_timer)` (`3209`). If a capped domain has parked units when dom0 moves it between cpupools, a concurrent `replenish_domain_budget()` firing before `kill_timer()` can traverse `sdom->parked_units` into freed `old_units` / `svc` (and the domain's new units keep `_VPF_parked` set on `v->pause_flags`, stalling the domain after `domain_unpause(d)`). Dom0-only (requires both a dom0-set CPU cap and a dom0 cpupool move).
