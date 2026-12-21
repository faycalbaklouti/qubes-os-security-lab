# Bug-Class Checklist: X44-0294 (`xen/common/sched/cpupool.c:1-1348`)

Applied items (a)–(l) of `XEN-FINDER.template.md` METHOD step 4 to the reclassified G-class function `cpupool_get_id()` (`986-989`) and across the entire file `xen/common/sched/cpupool.c:1-1348` to catch clear memory-safety defects (`code-note` leads).

- **a. Sizes, counts, and indices (overflow, truncation, signedness, off-by-one, missing bounds):**
  - **Lead `X44-0294-02` (`code-note`, `cpupool.c:1130`):** `cpupool_dir_getsize()` passes `entry` (`&cpupool_dir.e`, name `"cpupool"`, len 7 -> `DIRENTRY_SIZE(7) = 22` B) instead of `&cpupool_pooldir.e` (`"%u"`, up to `DIRENTRY_SIZE(10) = 26` B) to `hypfs_dynid_entry_size()`. `hypfs_read()` under-validates `ulen` and `cpupool_dir_read()` writes past caller `uaddr` for 8..10-digit pool IDs (`10000000`..`4294967294`), while `xenhypfs_read_raw()`/`xenhypfs_readdir()` truncates and reads heap OOB.
  - **Lead `X44-0294-03` (`code-note`, `cpupool.c:906`):** `XEN_SYSCTL_CPUPOOL_OP_ADDCPU` checks `cpu < nr_cpu_ids`, `cpu_online(cpu)`, `cpumask_subset(cpus, &cpupool_free_cpus)`, and `!cpumask_intersects(cpus, &cpupool_locked_cpus)`, but omits `cpumask_weight(cpus) == cpupool_get_granularity(c)` (present in `cpupool_cpu_add()` at line 718). Adding a half-offline core to a `gran > 1` cpupool creates `sr->granularity > cpumask_weight(sr->cpus)`, causing `sched_set_res()` (`private.h:148-162`) to assign `v->processor = nr_cpu_ids` (OOB `per_cpu` access in release builds).
  - Checked `cpupool_create()` (`285`): `n_cpupools >= 2 * nr_cpu_ids` caps pool count; wrap-around search at `316-320` is safe because `2 * nr_cpu_ids << CPUPOOLID_NONE - 1`, guaranteeing a free gap before list end.
  - Checked `cpupool_gran_write()` (`1221-1229`): checks `ulen > SCHED_GRAN_NAME_LEN`; when `ulen == 0`, `name + ulen - 1` forms a one-before-start pointer (minor C UB, never dereferenced, never equals `NULL` from `memchr(..., 0)` so returns `-EINVAL`).
  - Checked `cpupool_do_sysctl()` `XEN_SYSCTL_CPUPOOL_OP_RMCPU` (`928-930`): `cpumask_last(c->cpu_valid)` returns `nr_cpu_ids` when empty, caught by `cpu < nr_cpu_ids`.
  - Checked `cpupool_unassign_cpu()` (`620-623`): checks `(!c->cpupool_id && !cpu)` **before** `master_cpu = sched_get_resource_cpu(cpu)`. Under `sched-gran=core|socket`, passing a non-zero sibling of CPU 0 bypasses the check and removes CPU 0 from `cpupool0` (dom0-only invariant bug, not direct memory corruption; `continue_hypercall_on_cpu()` rejects `work_cpu == nr_cpu_ids`).
  - Checked `cpupool_get_id()` (`986-989`): returns `unsigned int` `cpupool_id` or `CPUPOOLID_NONE`; no arithmetic or index operations.

- **b. Guest-controlled array indices without `array_index_nospec()` / `evaluate_nospec()`:**
  - Checked `cpupool_get_id()` (`986-989`): no array indexing; dereferences `d->cpupool->cpupool_id`. In `do_domctl()` (`xen/common/domctl.c:380`), `xsm_getdomaininfo()` uses `evaluate_nospec(src->target == target)` (`dummy.h:92`).
  - Checked `sg_name[]` loops (`62`, `85`): bounded by `ARRAY_SIZE(sg_name)` (3 entries), dom0/boot only.

- **c. Guest memory double-fetch / copy helpers / `guest_handle_okay`:**
  - `cpupool_dir_read()` (`1113`): delegates to `hypfs_read_dyndir_id_entry()` which calls `copy_to_guest()`/`copy_to_guest_offset()` without `ulen`, relying on `hypfs_read()` checking `cpupool_dir_getsize()` (broken: Lead `X44-0294-02`).
  - `cpupool_gran_read()` (`1192`) and `cpupool_gran_write()` (`1224`): single `copy_to_guest` / `copy_from_guest` into stack buffer `name[8]` checked against `SCHED_GRAN_NAME_LEN`; dom0-only (`xsm_hypfs_op(XSM_PRIV)`).
  - `cpupool_do_sysctl()` (`867,973`): `cpumask_to_xenctl_bitmap()` handles guest bitmap copy; dom0-only (`xsm_sysctl(XSM_PRIV)`).
  - `cpupool_get_id()` (`986-989`): does not touch guest memory directly; caller `do_domctl()` copies `op` once from/to guest.

- **d. Locking, RCU, teardown races, and use-after-free:**
  - **Lead `X44-0294-01` (G-class, `cpupool.c:988`):** `cpupool_get_id(d)` is reached by stub domains via `do_domctl(XEN_DOMCTL_getdomaininfo)` holding only `rcu_read_lock(&domlist_read_lock)` — no `cpupool_lock`, no `domctl_lock`, no `sysctl_lock`, and `d` is not paused. `cpupool_destroy()` -> `cpupool_put()` frees `struct cpupool` synchronously via `xfree()` without `call_rcu()`. Concurrent dom0 `MOVEDOMAIN` + `RMCPU` + `DESTROY` on a custom cpupool creates a narrow UAF read race on `d->cpupool->cpupool_id`.
  - **Lead `X44-0294-04` (`code-note`, `cpupool.c:496`):** `cpupool_unassign_cpu_finish()` adds `cpus` to `cpupool_free_cpus` before `schedule_cpu_rm()`. If `cpu_disable_scheduler()` returns `-EAGAIN`, `schedule_cpu_rm()` does not run, so repairing via `ADDCPU` runs `schedule_cpu_add()` on an active, unsplit `struct sched_resource`, causing live `sched_resource` UAF and repeated `call_rcu(&sr->rcu, sched_res_free)` (`gran > 1`) or Credit2 `&rqd->lock` -> `write_lock(&prv->lock)` lock-order inversion deadlock (`gran == 1`).
  - **Lead `X44-0294-05` (`code-note`, `cpupool.c:1040`):** `cpu_callback(CPU_DOWN_FAILED)` calls `free_cpu_rm_data(mem, cpu)` freeing live `ppriv_old`/`vpriv_old` without `sched_deinit_pdata()` (hypervisor UAF) and leaks `mem->sr[]`, then calls `cpupool_cpu_add()` -> `schedule_cpu_add()` on an unremoved CPU (Credit2 lock-order inversion deadlock).
  - Checked `cpupool_unassign_cpu_helper()` (`580`): `do_sysctl()` releases `sysctl_lock` as soon as `continue_hypercall_on_cpu()` returns `0` before the tasklet runs; line 580 dereferences `cpupool_cpu_moving->cpupool_id` unlocked in `debugtrace_printk`, which could NULL-deref under concurrent dom0 ops **only if `CONFIG_DEBUG_TRACE=y`** (off in Qubes).
  - Checked `cpupool_destroy()` (`379-381`): `debugtrace_printk` reads `c->cpupool_id` after `cpupool_put(c)`, safe because sole caller `cpupool_do_sysctl` (`849,854`) holds an additional reference until after `cpupool_destroy()` returns.
  - Checked `cpupool_do_sysctl()` `MOVEDOMAIN` (`942-952`): reads `d->cpupool` before acquiring `cpupool_lock`, while `domain_kill` -> `cpupool_move_domain` holds `domctl_lock` rather than `sysctl_lock`; `d->cpupool` stays non-NULL until post-RCU `complete_domain_destroy`, and `cpupool_move_domain_locked` re-checks `d->cpupool == c` under `cpupool_lock`.
  - Checked `cpupool_dir_enter()`/`cpupool_dir_exit()` (`1135-1155`): acquires/releases `cpupool_lock` nested inside `hypfs_lock`; `node_exit_all()` guarantees unlock on all error paths in `do_hypfs_op()`.

- **e. Reference counts (leaks and underflows on all paths):**
  - Checked `cpupool_unassign_cpu_start()` (`532-562`): when `cpu == cpupool_moving_cpu` (retry after `-EAGAIN`), line 561 executes `atomic_inc(&c->refcnt)` again, permanently leaking a `struct cpupool` reference on every retry; additionally, line 532 omits `c != cpupool_cpu_moving`, so passing another pool `c2` for `cpupool_moving_cpu` overwrites `cpupool_cpu_moving` without putting the old pool (dom0-only refcount leak, no UAF).
  - Checked `cpupool_assign_cpu_locked()` (`454,463`): compares `cpupool_moving_cpu == cpu` instead of `cpumask_first(cpus)`; for `gran > 1`, passing a non-master sibling skips `cpupool_put(cpupool_cpu_moving)` and leaves `cpupool_moving_cpu` set (dom0-only leak).
  - Checked `cpupool_create()` (`276`), `cpupool_create_pool()` (`1302`), `cpupool_destroy()` (`379`), `cpupool_do_sysctl()` (`842,854,868,931`), and `cpupool_put()` (`250-256`): refcount starts at 2 (caller + destroy) and balances on all normal and error paths.

- **f. Error paths leaving state half-updated:**
  - `cpupool_unassign_cpu_finish()` (`496`): sets `cpupool_free_cpus` when `cpu_disable_scheduler()` fails -> Lead `X44-0294-04`.
  - `cpu_callback(CPU_DOWN_FAILED)` (`1035-1044`): wrong rollback -> Lead `X44-0294-05`.
  - `cpupool_cpu_remove_prologue()` (`767-784`): sets `cpu` in `cpupool_locked_cpus` before checking `cpupool0->cpu_valid`/`cpupool_free_cpus` and calling `cpupool_unassign_cpu_start()`. When it returns `-ENODEV` or `-EBUSY` (or when `alloc_cpu_rm_data()` fails `-ENOMEM` at line 1060), `CPU_DOWN_FAILED` skips the failing notifier (`notifier.c:76-82`), leaving `cpu` permanently stuck in `cpupool_locked_cpus` (dom0-only state leak, not memory safety).
  - `cpupool_gran_write()` (`1238`): checks `cpumask_empty(cpupool->cpu_valid)` but not `cpupool == cpupool_cpu_moving`, allowing granularity change on a pool with an in-flight failed `RMCPU` (dom0-only).

- **g. Hypercall continuations and preemption:**
  - `cpupool_unassign_cpu()` (`638`) uses `continue_hypercall_on_cpu(work_cpu, cpupool_unassign_cpu_helper, c)`. Dom0-only (`xsm_sysctl(XSM_PRIV)`). `do_sysctl()` drops `sysctl_lock` on return from `continue_hypercall_on_cpu()`, allowing concurrent dom0 sysctls before the tasklet runs (noted under item d). No guest-controlled continuation counters.

- **h. `ASSERT()`-only checks, `BUG()`, `BUG_ON()`, `domain_crash()`, `panic()`:**
  - `BUG_ON` sites in `cpupool.c`: `741` (`cpupool_cpu_remove`, `CPU_DYING`), `804,806` (`cpupool_cpu_remove_forced`, `CPU_RESUME_FAILED`), `1301` (`cpupool_create_pool`, `__init`). None are guest-reachable.
  - `ASSERT` sites in `cpupool.c`: `154`, `213`, `311`, `736`, `777`, `1059`, `1069`, `1076`, `1185`, `1203`, `1234`, `1330`. Note that `sched_set_res()` (`private.h:155`) relies on `ASSERT(cpu < nr_cpu_ids)` which vanishes in Qubes release builds, turning Lead `X44-0294-03` into silent OOB `per_cpu` corruption.

- **i. Uninitialised data copied to guest:**
  - `cpupool_get_id()` (`986-989`): returns a single `unsigned int` assigned to `info->cpupool` inside `getdomaininfo()`, which `memset(info, 0, sizeof(*info))`s at `xen/common/domctl.c:60`. No uninitialized padding.
  - `cpupool_dir_read()` / `cpupool_gran_read()` / `cpupool_do_sysctl()`: dom0-only; `hypfs_read_dyndir_id_entry` initializes all `direntry` fields including `e.pad = 0` (`hypfs.c:387-392`), though `copy_to_guest_offset` skips alignment padding bytes between entries (harmless in caller's own buffer).

- **j. 32-bit compat translation / PV vs HVM vs PVH / other vCPU state:**
  - `cpupool_do_sysctl` and `do_hypfs_op` are dom0-only (64-bit dom0 on Qubes). `do_domctl(XEN_DOMCTL_getdomaininfo)` has no compat variant in Qubes (`PV32` disabled; stubdoms are PV64 Linux). No PV/HVM/PVH divergence in `cpupool_get_id()`.

- **k. XSM checks (stub domain / driver domain reach):**
  - **Found class mismatch:** `xsm_getdomaininfo(XSM_XS_PRIV, d)` (`xen/common/domctl.c:380`, `xen/include/xsm/dummy.h:137-141`) falls through to `XSM_DM_PRIV` (`dummy.h:91-94`), allowing a PV64 stub domain to invoke `getdomaininfo(d)` -> `cpupool_get_id(d)` on its target HVM domain `d`. Reclassified `cpupool_get_id` from `D0` to `G`.
  - Confirmed `xsm_sysctl(XSM_PRIV)`, `xsm_hypfs_op(XSM_PRIV)`, `xsm_platform_op(XSM_PRIV)`, and `xsm_domctl(XSM_PRIV)` (for `createdomain`, `destroydomain`, `max_vcpus`) all require `is_control_domain(src)` (dom0 only) under Qubes defaults (`# CONFIG_XSM is not set`).

- **l. Chunk XSA history:**
  - `xsa-history.tsv` lists only `XSA-9` (`8e66050e3223`, 2012): converted `cpupool_create()` / `domain_create()` error returns from `NULL` to `ERR_PTR()`. Checked all `ERR_PTR`/`IS_ERR`/`PTR_ERR` paths in `cpupool.c` (`274,328,354,837,1142,1166,1171,1301`): every caller handles `IS_ERR()` properly.
