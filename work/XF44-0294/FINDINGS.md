# Findings: X44-0294 (`xen/common/sched/cpupool.c:1-1348`)

Total leads: **5** (1 G-class lead on reclassified `cpupool_get_id`; 4 dom0-only `code-note` memory-safety leads).

---

## LEAD X44-0294-01 | xen/common/sched/cpupool.c:988 | Unsynchronized dereference of d->cpupool in stubdom-reachable cpupool_get_id() (UAF race with cpupool_destroy)

- **Class:** `G` (reclassified from `D0` — reachable by a compromised PV64 stub domain under Qubes OS defaults)
- **Path:**
  1. Compromised PV64 Linux stub domain (`current->domain->target == d`) calls `__HYPERVISOR_domctl` with `op->cmd = XEN_DOMCTL_getdomaininfo` and `op->domain = d->domain_id`.
  2. `do_domctl()` (`xen/common/domctl.c:309,369`) acquires only `d = rcu_lock_domain_by_id(op->domain)` (`rcu_read_lock(&domlist_read_lock)`).
  3. `xen/common/domctl.c:379-388` handles `XEN_DOMCTL_getdomaininfo` in the lock-free sub-op block (without `domctl_lock`), calling `xsm_getdomaininfo(XSM_XS_PRIV, d)`.
  4. Under Qubes defaults (`# CONFIG_XSM is not set`), `xsm_getdomaininfo()` (`xen/include/xsm/dummy.h:137-141`) calls `xsm_default_action(XSM_XS_PRIV, current->domain, d)` (`dummy.h:83-102`), which falls through to `XSM_DM_PRIV` and returns `0` because `src->target == target`.
  5. `getdomaininfo(d, &op->u.getdomaininfo)` (`xen/common/domctl.c:109`) calls `cpupool_get_id(d)` (`xen/common/sched/cpupool.c:986-989`), and `do_domctl()` copies `op->u.getdomaininfo.cpupool` back to the stub domain (`copyback = true`).
- **What goes wrong:**
  ```c
  unsigned int cpupool_get_id(const struct domain *d)
  {
      return d->cpupool ? d->cpupool->cpupool_id : CPUPOOLID_NONE;
  }
  ```
  `cpupool_get_id(d)` reads `d->cpupool` and dereferences `->cpupool_id` without holding `cpupool_lock`, `sysctl_lock`, `domctl_lock`, or `sched_res_rculock`, and without `READ_ONCE()`. Concurrently, dom0 can move `d` from a custom cpupool `old_c` to another pool via `XEN_SYSCTL_CPUPOOL_OP_MOVEDOMAIN` (`sched_move_domain()` updates `d->cpupool = c` at `xen/common/sched/core.c:787`), remove all CPUs from `old_c` (`XEN_SYSCTL_CPUPOOL_OP_RMCPU`), and destroy `old_c` (`XEN_SYSCTL_CPUPOOL_OP_DESTROY`). `cpupool_destroy()` -> `cpupool_put()` (`cpupool.c:250-256,379,854`) frees `old_c` synchronously via `free_cpupool_struct()` -> `xfree(old_c)` without waiting for an RCU grace period (`call_rcu()`). If `cpupool_get_id()` is interrupted or delayed between loading `d->cpupool` and dereferencing `->cpupool_id`, it performs a use-after-free read of `old_c->cpupool_id` and returns the freed/reallocated 32-bit value to the stub domain.
- **Preconditions (and Qubes defaults):**
  - Attacker controls a PV64 stub domain (enabled by default in Qubes for HVM qubes such as `sys-net` and `sys-usb`).
  - `CONFIG_XSM` is off (Qubes default: `# CONFIG_XSM is not set`).
  - Non-default dom0 action required: the target HVM qube must have been placed in a non-zero custom cpupool, and dom0 must move the qube out, remove all CPUs from that custom cpupool, and destroy it concurrently while the stub domain calls `XEN_DOMCTL_getdomaininfo` (`cpupool0` is never destroyed; Qubes keeps all qubes in `cpupool0` by default).
- **Decisive observation (for verifier/lab):**
  - In a debug/KASAN or instrumented build where `cpupool_get_id()` pauses briefly after loading `c = d->cpupool`, moving `d` out of custom pool `old_c`, unassigning `old_c`'s CPUs, and destroying `old_c` frees `old_c` before `cpupool_get_id()` reads `c->cpupool_id`, producing a UAF read report (or poison value returned in `info->cpupool`).
- **Duplicate search:**
  - Newest upstream (`/srv/qubes-lab/repos/xen`, `HEAD` `58db743e3b`): identical unfixed code (`git blame`: `cbe977f5e0b`, 2019-11-07).
  - `xsa-history.tsv`: only `XSA-9` (`8e66050e3223`, 2012, `ERR_PTR` conversion); unrelated.
  - `r43`: identical code (`xen/common/sched/cpupool.c:977-980`).
  - Tracker (`/srv/qubes-lab/tracker`): no existing finding or PR for `cpupool_get_id`.
- **Variants checked (`xenidx.py`):**
  - `xenidx.py similar r44:xen/common/sched/cpupool.c:cpupool_get_id` and `query "cpupool pointer dereferenced without lock or RCU"`: checked `cpupool_do_sysctl()` `MOVEDOMAIN` (`cpupool.c:942-952`, dom0-only under `sysctl_lock`), `cpupool_domain_master_cpumask()` (`private.h:571`, called on paused domain or under scheduler lock), and `dom_scheduler()` (`core.c:162,182`, called under `sched_res_rculock`, though `cpupool_destroy()` also does not wait for `sched_res_rculock` — mitigated for `d`'s own vCPUs by `domain_pause(d)` in `sched_move_domain()`).
- **Ratings:**
  - `defect: low` — genuine missing lock / non-RCU free UAF read on a stubdom-reachable path, but the race window is a single load-to-dereference instruction spanning three sequential dom0 sysctls and yields at most a 4-byte read or crash.
  - `trigger under Qubes defaults: low` — Qubes runs all qubes in `cpupool0`, which is never destroyed; requires non-default custom cpupool teardown by dom0.
  - `confidence: high` — exact XSM dummy fallthrough, lock-free `XEN_DOMCTL_getdomaininfo` path, and synchronous `xfree()` in `cpupool_put()` are directly verified in source.

---

## LEAD X44-0294-02 | xen/common/sched/cpupool.c:1130 | [code-note] cpupool_dir_getsize() passes cpupool_dir instead of cpupool_pooldir to hypfs_dynid_entry_size(), causing OOB write past caller buffer in cpupool_dir_read()

- **Class:** `code-note` (not security — dom0 only via `do_hypfs_op`)
- **Path:**
  1. Dom0 calls `__HYPERVISOR_hypfs_op` with `cmd = XEN_HYPFS_OP_read` on path `"/cpupool"`.
  2. `do_hypfs_op()` (`xen/common/hypfs.c:687`) enforces `xsm_hypfs_op(XSM_PRIV)` (dom0 only).
  3. `hypfs_read()` (`xen/common/hypfs.c:531-555`) calls `size = entry->funcs->getsize(entry)` -> `cpupool_dir_getsize(&cpupool_dir.e)` (`cpupool.c:1123-1133`).
  4. `hypfs_read()` checks `if ( ulen < size + sizeof(e) ) goto out;` (`-ENOBUFS`) and then invokes `cpupool_dir_read(&cpupool_dir.e, uaddr)` (`cpupool.c:1099-1121`) without passing `ulen`.
  5. `cpupool_dir_read()` loops over `cpupool_list` calling `hypfs_read_dyndir_id_entry(&cpupool_pooldir, c->cpupool_id, ..., &uaddr)` (`xen/common/hypfs.c:372-403`).
- **What goes wrong:**
  ```c
  static HYPFS_DIR_INIT(cpupool_pooldir, "%u");
  ...
  static unsigned int cf_check cpupool_dir_getsize(
      const struct hypfs_entry *entry)
  {
      const struct cpupool *c;
      unsigned int size = 0;

      list_for_each_entry(c, &cpupool_list, list)
          size += hypfs_dynid_entry_size(entry, c->cpupool_id);

      return size;
  }
  ...
  static HYPFS_DIR_INIT_FUNC(cpupool_dir, "cpupool", &cpupool_dir_funcs);
  ```
  Unlike `cpupool_dir_read()` (`cpupool.c:1113`) and `cpupool_dir_findentry()` (`cpupool.c:1173`), which pass `&cpupool_pooldir` (whose `e.name` is `"%u"`), `cpupool_dir_getsize()` passes `entry` (`&cpupool_dir.e`, whose `name` is `"cpupool"`, length 7, with no `%u` format specifier) to `hypfs_dynid_entry_size()` (`xen/common/hypfs.c:465-469`: `DIRENTRY_SIZE(snprintf(NULL, 0, template->name, id))`).
  - `cpupool_dir_getsize()` therefore computes `DIRENTRY_SIZE(7) = 14 + ROUNDUP(8, 4) = 22` bytes per cpupool regardless of `c->cpupool_id`.
  - `cpupool_dir_read()` calls `hypfs_read_dyndir_id_entry(&cpupool_pooldir, c->cpupool_id, ...)`, which formats `"%u"` (`18` bytes for 1..3-digit IDs, `22` bytes for 4..7-digit IDs, and `26` bytes for 8..10-digit IDs `10000000`..`4294967294`).
  - Whenever total actual direntry bytes exceed `22 * N` (for example, `cpupool0` [18 B] plus two cpupools with 8..10-digit IDs [26 B each] = 70 B vs reported `3 * 22 = 66` B), `hypfs_read()` accepts a caller buffer of `ulen = sizeof(e) + 66 = 78` bytes (the exact size advertised on an `-ENOBUFS` probe, or allocated by `xenhypfs_read_raw()` on retry when `size + 12 > 4096`), and `hypfs_read_dyndir_id_entry()` writes past `uaddr + ulen` in caller memory via `copy_to_guest()` / `copy_to_guest_offset()` (`xen/common/hypfs.c:393-398`).
  - In addition, even when `xenhypfs_read_raw()` (`tools/libs/hypfs/core.c:250-253`) fits in its initial 4096-byte bounce buffer, it allocates `malloc(entry->content_len)` (`66` B) and truncates the 69-byte actual directory payload before the final entry's NUL terminator, causing `xenhypfs_readdir()` (`tools/libs/hypfs/core.c:395-404`) to read out of bounds on `strlen(entry->name)` and `curr += entry->off_next`.
- **Preconditions (and Qubes defaults):**
  - `CONFIG_HYPFS=y` is enabled in Qubes `xen/.config`.
  - Dom0-only (`xsm_hypfs_op(XSM_PRIV)` and `xsm_sysctl(XSM_PRIV)`).
  - Requires dom0 to create at least two cpupools with 8..10-digit IDs (`XEN_SYSCTL_CPUPOOL_OP_CREATE` accepts any `poolid < 0xffffffffU`) and read `/cpupool` via hypfs (`xenhypfs ls /cpupool` or `XEN_HYPFS_OP_read`). Qubes uses only `cpupool0` by default.
- **Decisive observation (for verifier/lab):**
  - After creating two cpupools with IDs `1000000000` and `1000000001`, probing `/cpupool` with `ulen = 12` returns `-ENOBUFS` with `e.content_len == 66`, and re-calling `XEN_HYPFS_OP_read` with `ulen = 78` returns `0` while overwriting bytes `78..80` past the end of the 78-byte buffer (and `xenhypfs ls /cpupool` under ASan hits heap-buffer-overflow in `xenhypfs_readdir()`).
- **Duplicate search:**
  - Newest upstream (`/srv/qubes-lab/repos/xen`, `HEAD` `58db743e3b`): unfixed (`git blame`: `31bbb4db79f`, 2021-01-22).
  - `xsa-history.tsv`: no match (`XSA-9` unrelated).
  - `r43`: identical code (`xen/common/sched/cpupool.c:1121`).
  - Tracker (`/srv/qubes-lab/tracker`): no existing finding.
- **Variants checked (`xenidx.py`):**
  - `xenidx.py similar r44:xen/common/sched/cpupool.c:cpupool_dir_getsize` and `query "hypfs dynamic directory getsize entry size calculation"`, plus grep for `hypfs_dynid_entry_size`: `cpupool_dir_getsize()` is the sole caller of `hypfs_dynid_entry_size()` in the entire Xen tree.
- **Ratings:**
  - `defect: medium` — clear deterministic OOB write past `ulen` into caller buffer by Xen plus heap OOB read in `libxenhypfs`; non-security `code-note` because only dom0 can invoke hypfs and create cpupools.
  - `trigger under Qubes defaults: low` — `CONFIG_HYPFS=y` is on, but only dom0 can reach it and Qubes does not create high-ID cpupools by default.
  - `confidence: high` — exact byte sizes verified across `xen/common/hypfs.c`, `xen/include/public/hypfs.h`, `xen/common/sched/cpupool.c`, and `tools/libs/hypfs/core.c`.

---

## LEAD X44-0294-03 | xen/common/sched/cpupool.c:906 | [code-note] XEN_SYSCTL_CPUPOOL_OP_ADDCPU skips cpumask_weight(cpus) == cpupool_get_granularity(c) check, causing OOB per_cpu access (v->processor = nr_cpu_ids) in sched_set_res()

- **Class:** `code-note` (not security — dom0 only via `do_sysctl`)
- **Path:**
  1. Dom0 calls `__HYPERVISOR_sysctl` -> `do_sysctl()` (`xen/common/sysctl.c:45,241`, gated by `xsm_sysctl(XSM_PRIV)`) -> `cpupool_do_sysctl()` (`cpupool.c:822`) with `op->op = XEN_SYSCTL_CPUPOOL_OP_ADDCPU`.
  2. Lines `887-910` look up `c`, check `cpu < nr_cpu_ids`, `cpu_online(cpu)`, `cpumask_subset(cpus, &cpupool_free_cpus)`, and `!cpumask_intersects(cpus, &cpupool_locked_cpus)`, then call `cpupool_assign_cpu_locked(c, cpu)` -> `schedule_cpu_add(cpumask_first(cpus), c)` (`xen/common/sched/core.c:3103-3225`).
  3. Any domain with `>= 2` vCPUs in cpupool `c` has a `sched_unit` of `c->sched_gran` vCPUs; scheduling or initializing that unit on the added resource invokes `sched_set_res(unit, res)` (`xen/common/sched/private.h:148-162`).
- **What goes wrong:**
  ```c
        cpus = sched_get_opt_cpumask(c->gran, cpu);
        if ( !cpumask_subset(cpus, &cpupool_free_cpus) ||
             cpumask_intersects(cpus, &cpupool_locked_cpus) )
            goto addcpu_out;
        ret = cpupool_assign_cpu_locked(c, cpu);
  ```
  Unlike `cpupool_cpu_add()` (`cpupool.c:717-718`), which explicitly checks `cpumask_weight(cpus) == cpupool_get_granularity(cpupool0)`, `XEN_SYSCTL_CPUPOOL_OP_ADDCPU` (both the `PAR_ANY` loop at `889-894` and the validation at `905-908`) never checks `cpumask_weight(cpus) == cpupool_get_granularity(c)`.
  - When `c` has `gran = SCHED_GRAN_core` (`c->sched_gran == 2`, or `SCHED_GRAN_socket`) and one sibling CPU of a free core is offlined (`cpu_down()` -> `remove_siblinginfo()` at `xen/arch/x86/smpboot.c:1289-1290` clears the offline CPU from its sibling's `cpu_sibling_mask`), `sched_get_opt_cpumask(c->gran, cpu)` returns a 1-CPU mask `{cpu}` that is a subset of `cpupool_free_cpus`.
  - `schedule_cpu_add(cpu, c)` (`core.c:3204`) sets `sr->granularity = cpupool_get_granularity(c) = 2` while `sr->cpus` has weight `1`.
  - When a 2-vCPU `sched_unit` is assigned to `sr`, `sched_set_res()` (`xen/common/sched/private.h:148-162`) iterates `for_each_sched_unit_vcpu(unit, v)`: for the second vCPU, `cpu = cpumask_next(cpu, res->cpus)` returns `nr_cpu_ids`. In debug builds `ASSERT(cpu < nr_cpu_ids)` panics; in release builds (Qubes `# CONFIG_DEBUG is not set`), `v->processor` is set to `nr_cpu_ids`, causing out-of-bounds `per_cpu(..., v->processor)` (`__per_cpu_offset[nr_cpu_ids]`) reads and writes throughout the scheduler.
- **Preconditions (and Qubes defaults):**
  - `CONFIG_HAS_SCHED_GRANULARITY=y`, `CONFIG_HYPFS=y`, `CONFIG_SYSCTL=y`, and `# CONFIG_DEBUG is not set` in Qubes `xen/.config`.
  - Dom0-only (`xsm_sysctl(XSM_PRIV)` and `xsm_platform_op(XSM_PRIV)`).
  - Non-default configuration: requires SMT on, a cpupool with `sched-gran=core` (or `socket`), offlining one sibling CPU, and adding the remaining sibling to that cpupool (Qubes defaults to `sched-gran=cpu` and `smt=off` on many systems).
- **Decisive observation (for verifier/lab):**
  - With a `sched-gran=core` cpupool (`c->sched_gran == 2`), offlining one SMT sibling of a free core and adding the online sibling via `xl cpupool-cpu-add` succeeds instead of returning `-ENODEV`, creating a `sched_resource` with `granularity=2` and 1-bit `cpus`; moving a 2-vCPU domain into that pool triggers `ASSERT(cpu < nr_cpu_ids)` in debug Xen or OOB `per_cpu` page fault in release Xen.
- **Duplicate search:**
  - Newest upstream (`/srv/qubes-lab/repos/xen`, `HEAD` `58db743e3b`): unfixed (`git blame`: `cb563d7665f`, 2019-10-02; `06e8d65d338` in 2023 added `!cpu_online(cpu)` right above it without adding the weight check).
  - `xsa-history.tsv`: no match.
  - `r43`: identical code (`xen/common/sched/cpupool.c:897-901`).
  - Tracker (`/srv/qubes-lab/tracker`): no existing finding.
- **Variants checked (`xenidx.py`):**
  - `xenidx.py similar r44:xen/common/sched/cpupool.c:cpupool_do_sysctl`: checked `cpupool_cpu_add()` (`718`, has the weight check) and `cpupool_init()` (`1325`, boot-only after `cpupool_gran_init()` verified uniform online sibling weights).
- **Ratings:**
  - `defect: medium` — deterministic hypervisor OOB `per_cpu` access in release builds when adding a partial core/socket; non-security `code-note` because only dom0 can trigger it.
  - `trigger under Qubes defaults: low` — Qubes defaults to `sched-gran=cpu` and a single `cpupool0` with no runtime CPU offlining.
  - `confidence: high` — exact contrast with `cpupool_cpu_add()` line 718, `remove_siblinginfo()`, and `sched_set_res()` line 155 verified in source.

---

## LEAD X44-0294-04 | xen/common/sched/cpupool.c:496 | [code-note] cpupool_unassign_cpu_finish() marks CPUs in cpupool_free_cpus before schedule_cpu_rm(), enabling live sched_resource UAF and double call_rcu() when ADDCPU repairs a failed RMCPU

- **Class:** `code-note` (not security — dom0 only via `do_sysctl`)
- **Path:**
  1. Dom0 calls `do_sysctl(XEN_SYSCTL_cpupool_op)` -> `cpupool_do_sysctl()` (`XEN_SYSCTL_CPUPOOL_OP_RMCPU`, `cpupool.c:920-933`) -> `cpupool_unassign_cpu()` (`605-639`) -> `cpupool_unassign_cpu_start()` (`524-572`) -> `continue_hypercall_on_cpu()` -> `cpupool_unassign_cpu_helper()` (`575-590`) -> `cpupool_unassign_cpu_finish()` (`479-522`).
  2. `cpu_disable_scheduler(cpu)` (`xen/common/sched/core.c:1222-1288`) returns `-EAGAIN` (a vCPU on `cpu` is currently active in the hypervisor and not migratable).
  3. Dom0 repairs the failed unassignment as documented at `cpupool.c:501-503` by calling `XEN_SYSCTL_CPUPOOL_OP_ADDCPU` -> `cpupool_assign_cpu_locked()` (`447-477`) -> `schedule_cpu_add(cpumask_first(cpus), c)` (`xen/common/sched/core.c:3103-3225`).
- **What goes wrong:**
  ```c
    rcu_read_lock(&domlist_read_lock);
    ret = cpu_disable_scheduler(cpu);
    rcu_read_unlock(&domlist_read_lock);

    rcu_read_lock(&sched_res_rculock);
    cpus = get_sched_res(cpu)->cpus;
    cpumask_or(&cpupool_free_cpus, &cpupool_free_cpus, cpus);

    /*
     * cpu_disable_scheduler() returning an error doesn't require resetting
     * cpupool_free_cpus' cpu bit. All error cases should be of temporary
     * nature and tools will retry the operation. Even if the number of
     * retries may be limited, the in-between state can easily be repaired
     * by adding the cpu to the cpupool again.
     */
    if ( !ret )
    {
        ret = schedule_cpu_rm(cpu, mem);
  ```
  When `cpu_disable_scheduler(cpu)` returns `-EAGAIN`, `cpupool_unassign_cpu_finish()` leaves all CPUs in `cpus` set in `cpupool_free_cpus` even though `schedule_cpu_rm()` **did not run**: `sr = get_sched_res(cpu)` is still owned by `c->sched` (not `&sched_idle_ops`), `sr->schedule_lock` is still Credit2's `&rqd->lock`, and for `gran > 1` every sibling `cpu_iter` in `cpus` still points to the same merged `sr` (`get_sched_res(cpu_iter) == sr`).
  When dom0 then invokes `XEN_SYSCTL_CPUPOOL_OP_ADDCPU` to repair:
  - For `cpupool_get_granularity(c) > 1` (`sched-gran=core|socket`), `schedule_cpu_add()` (`xen/common/sched/core.c:3179-3197`) iterates `for_each_cpu(cpu_iter, mask)`: for every sibling `cpu_iter != cpu`, `sr_old = get_sched_res(cpu_iter)` evaluates to **`sr` itself**, so it calls `kill_timer(&sr->s_timer)` and `call_rcu(&sr->rcu, sched_res_free)` (`core.c:3196`), **scheduling the active `struct sched_resource *sr` and its `sched_unit_idle` to be freed while `schedule_cpu_add()` continues writing to and scheduling on `sr` (hypervisor UAF)**. With `gran > 2` (e.g. `sched-gran=socket`), `call_rcu(&sr->rcu, ...)` enqueues the same `rcu_head` multiple times, corrupting the RCU callback list and causing a double-free.
  - Even for `gran == 1` (Qubes default `sched-gran=cpu`), `schedule_cpu_add()` acquires `old_lock = pcpu_schedule_lock_irqsave(cpu)` (`&rqd->lock`) and calls `csched2_switch_sched()`, which acquires `write_lock(&prv->lock)` while holding `&rqd->lock` (lock-order inversion deadlock against `prv->lock` -> `rqd->lock` in `csched2_dump`/`csched2_deinit_pdata`), leaks the previous `sr->sched_priv` and `idle_vcpu->sched_unit->priv`, and double-increments `rqd->nr_cpus` while `cpu` is already in `rqd->active` (`ASSERT` panic in debug builds).
  - Related non-UAF bugs in the same moving-CPU state machine: `cpupool_unassign_cpu_start()` (`532-562`) re-increments `c->refcnt` on every retry (`cpu == cpupool_moving_cpu`) and omits checking `c != cpupool_cpu_moving`; `cpupool_assign_cpu_locked()` (`454,463`) compares `cpupool_moving_cpu == cpu` instead of `cpumask_first(cpus)`.
- **Preconditions (and Qubes defaults):**
  - `CONFIG_SYSCTL=y`, `CONFIG_SCHED_CREDIT2_DEFAULT=y`, `CONFIG_HAS_SCHED_GRANULARITY=y`, `# CONFIG_DEBUG is not set` in Qubes `xen/.config`.
  - Dom0-only (`xsm_sysctl(XSM_PRIV)`).
  - Requires dom0 to issue `XEN_SYSCTL_CPUPOOL_OP_RMCPU` when `cpu_disable_scheduler()` transiently returns `-EAGAIN` and then call `XEN_SYSCTL_CPUPOOL_OP_ADDCPU`; Qubes does not perform runtime cpupool CPU reassignments by default.
- **Decisive observation (for verifier/lab):**
  - Injecting or hitting `-EAGAIN` from `cpu_disable_scheduler()` during `RMCPU` and subsequently calling `ADDCPU` on the same CPU hits `ASSERT(get_sched_res(cpu)->cpupool == NULL)` (`core.c:3119`) in debug builds, and in release builds triggers live `sr` UAF after one RCU grace period (`gran > 1`) or `csched2_switch_sched()` lock-order inversion and `rqd->nr_cpus` drift (`gran == 1`).
- **Duplicate search:**
  - Newest upstream (`/srv/qubes-lab/repos/xen`, `HEAD` `58db743e3b`): unfixed (`git blame`: `d62ead2eb23` 2016-03-09 and `cb563d7665f` 2019-10-02).
  - `xsa-history.tsv`: no match.
  - `r43`: identical code (`xen/common/sched/cpupool.c:491-510`).
  - Tracker (`/srv/qubes-lab/tracker`): no existing finding for `cpupool_unassign_cpu_finish`.
- **Variants checked (`xenidx.py`):**
  - `xenidx.py similar r44:xen/common/sched/cpupool.c:cpupool_unassign_cpu_finish`: checked `cpupool_cpu_remove()` (`740`, `BUG_ON(ret)` in `stop_machine`), `cpupool_cpu_remove_forced()` (`805`, `BUG_ON(ret)` with domains frozen), and `cpu_callback(CPU_DOWN_FAILED)` (same `schedule_cpu_add()`-on-unremoved-CPU pattern: Lead `X44-0294-05`).
- **Ratings:**
  - `defect: high` — clear hypervisor UAF and RCU callback list corruption (`gran > 1`), plus scheduler lock-order inversion deadlock and memory leak (`gran == 1`), on an explicitly documented recovery path; non-security `code-note` because dom0-only.
  - `trigger under Qubes defaults: low` — Qubes does not move CPUs between cpupools during normal operation.
  - `confidence: high` — every line of `cpupool_unassign_cpu_finish()`, `schedule_cpu_add()`, `sched_res_free()`, and `csched2_switch_sched()` verified directly in source.

---

## LEAD X44-0294-05 | xen/common/sched/cpupool.c:1040 | [code-note] cpu_callback(CPU_DOWN_FAILED) frees still-live scheduler pdata/udata via free_cpu_rm_data() and re-runs schedule_cpu_add() on an unremoved CPU (UAF and deadlock)

- **Class:** `code-note` (not security — dom0 only via `do_platform_op` CPU hotplug)
- **Path:**
  1. Dom0 triggers physical CPU offlining via `__HYPERVISOR_platform_op` (`XENPF_cpu_offline`, gated by `xsm_platform_op(XSM_PRIV)` at `xen/arch/x86/platform_hypercall.c:254`) -> `cpu_down(cpu)` (`xen/common/cpu.c:110-149`).
  2. `cpu_down()` invokes `CPU_DOWN_PREPARE` (`NOTIFY_REVERSE`, `xen/include/xen/cpu.h:58`). Because `cpupool.c`'s `cpu_nfb` is registered later (`__initcall(cpupool_init)`) than `core.c`'s `cpu_schedule_nfb` (`scheduler_init()`), `cpupool.c:cpu_callback(CPU_DOWN_PREPARE)` (`1052-1064`) runs first, calling `cpupool_cpu_remove_prologue(cpu)` and `mem = alloc_cpu_rm_data(cpu, true)` (recording live `sr->sched_priv` and `idle_vcpu[cpu]->sched_unit->priv` in `mem->ppriv_old`/`mem->vpriv_old`).
  3. A subsequent `CPU_DOWN_PREPARE` notifier fails — notably `cpu_schedule_callback()` (`xen/common/sched/core.c:2925-2929`) returning `-EADDRINUSE` from `cpu_disable_scheduler_check()` when any vCPU in `cpupool0` has `affinity_broken` set — or `stop_machine_run(take_cpu_down, ...)` fails (`xen/common/cpu.c:131`).
  4. `CPU_DYING` (`schedule_cpu_rm()`) never executes; `cpu_down()` jumps to `fail:` and runs `CPU_DOWN_FAILED` (`NOTIFY_FORWARD`), invoking `cpupool.c:cpu_callback(CPU_DOWN_FAILED)` (`1035-1044`).
- **What goes wrong:**
  ```c
    case CPU_DOWN_FAILED:
        if ( system_state <= SYS_STATE_active )
        {
            if ( mem )
            {
                free_cpu_rm_data(mem, cpu);
                mem = NULL;
            }
            rc = cpupool_cpu_add(cpu);
        }
        break;
  ```
  1. `free_cpu_rm_data(mem, cpu)` (`xen/common/sched/core.c:3300-3307`) unconditionally calls `sched_free_udata(mem->old_ops, mem->vpriv_old)` and `sched_free_pdata(mem->old_ops, mem->ppriv_old, cpu)` without `sched_deinit_pdata()`, **freeing the CPU's still-live `idle_vcpu[cpu]->sched_unit->priv` and `sr->sched_priv`** while `sr`, `idle_vcpu[cpu]`, and Credit2's `prv->initialized`/`rqd->active` continue referencing them (**hypervisor UAF**). For `gran > 1`, it also leaks the `sr->granularity - 1` unconsumed `mem->sr[]` structures allocated by `alloc_cpu_rm_data()`.
  2. Line `1043` then calls `cpupool_cpu_add(cpu)` (`698-726`) -> `cpupool_assign_cpu_locked(cpupool0, cpu)` -> `schedule_cpu_add(cpu, cpupool0)` on a CPU whose `sr->scheduler` is still `credit2` and `sr->schedule_lock` is still `&rqd->lock`, causing `&rqd->lock` -> `write_lock(&prv->lock)` lock-order inversion deadlock in `csched2_switch_sched()` and `rqd->nr_cpus` corruption (and for `gran > 1`, leaving sibling CPUs missing from `cpupool0->cpu_valid`).
- **Preconditions (and Qubes defaults):**
  - `CONFIG_SCHED_CREDIT2_DEFAULT=y`, `# CONFIG_DEBUG is not set` in Qubes `xen/.config`.
  - Dom0-only (`xsm_platform_op(XSM_PRIV)`).
  - Requires dom0 to offline a physical CPU while a domain vCPU in `cpupool0` has `affinity_broken` set (or while `stop_machine_run()` returns an error); Qubes does not offline CPUs during normal operation.
- **Decisive observation (for verifier/lab):**
  - Calling `xen-hptool cpu-offline <cpu>` while a domain vCPU in `cpupool0` has `affinity_broken` set causes `cpu_schedule_callback(CPU_DOWN_PREPARE)` to return `-EADDRINUSE` after `cpupool.c`'s `CPU_DOWN_PREPARE` succeeded; `CPU_DOWN_FAILED` then calls `free_cpu_rm_data()` on live `ppriv_old`/`vpriv_old` and invokes `schedule_cpu_add()` on an active Credit2 CPU (hitting Credit2 `ASSERT`s in debug builds or UAF/deadlock in release builds).
- **Duplicate search:**
  - Newest upstream (`/srv/qubes-lab/repos/xen`, `HEAD` `58db743e3b`): unfixed (`git blame`: `d8447368961`, 2022-09-05).
  - `xsa-history.tsv`: no match.
  - `r43`: identical code (`xen/common/sched/cpupool.c:1027-1037`).
  - Tracker (`/srv/qubes-lab/tracker`): previously noted on the `core.c:free_cpu_rm_data` side by `work/XF44-0023/FINDINGS.md:18-20` (dom0-only note, no upstream fix); this lead documents the `cpupool.c` caller and `NOTIFY_REVERSE` notifier ordering that reaches it plus the `cpupool_cpu_add()` -> `schedule_cpu_add()` lock-order inversion.
- **Variants checked (`xenidx.py`):**
  - `xenidx.py similar r44:xen/common/sched/cpupool.c:cpu_callback` and `query "CPU_DOWN_FAILED frees scheduler data or re-adds cpu"`: checked `cpu_schedule_callback()` (`core.c:2883-2943`, handles `CPU_UP_CANCELED` properly, does not handle `CPU_DOWN_FAILED`) and other `CPU_DOWN_PREPARE` notifiers (`iommu.c`, `cpufreq.c`, none allocate/free live scheduler data).
- **Ratings:**
  - `defect: high` — deterministic hypervisor UAF of live scheduler pdata/udata, `mem->sr[]` leak, and Credit2 lock-order inversion deadlock on a reachable `CPU_DOWN_FAILED` error path; non-security `code-note` because dom0-only.
  - `trigger under Qubes defaults: low` — Qubes does not offline physical CPUs under normal operation.
  - `confidence: high` — notifier registration order (`scheduler_init` before `__initcall(cpupool_init)`), `NOTIFY_REVERSE` traversal, `free_cpu_rm_data()`, and `csched2_switch_sched()` all verified directly in source.
