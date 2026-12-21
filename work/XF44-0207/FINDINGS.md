# Findings — X44-0207

## LEAD X44-0207-01 | xen/include/xen/rwlock.h:415 | `_percpu_read_unlock` lacks a release barrier before clearing `this_cpu_ptr(per_cpudata)`

- **Path from attacker to line:**
  - Grant-table path: guest `HYPERVISOR_grant_table_op` -> `do_grant_table_op` (`xen/common/grant_table.c`) -> `gnttab_map_grant_ref` (`grant_table.c:1142,1379`), `gnttab_unmap_grant_ref` (`grant_table.c:1550,1674`), `gnttab_query_size` (`grant_table.c:2204`), or `gnttab_prepare_for_transfer` (`grant_table.c:2274`) -> `grant_read_unlock` (`grant_table.c:417`) -> `percpu_read_unlock` (`xen/include/xen/rwlock.h:442`) -> `_percpu_read_unlock` (`xen/include/xen/rwlock.h:415`).
  - P2M path: HVM/PVH guest EPT/NPT violation or `HYPERVISOR_memory_op` -> `p2m_get_page_from_gfn` (`xen/arch/x86/mm/p2m.c:402`) -> `p2m_read_unlock` (`xen/arch/x86/mm/mm-locks.h:334`) -> `mm_read_unlock` (`mm-locks.h:166`) -> `_percpu_read_unlock` (`xen/include/xen/rwlock.h:415`).

- **What the attacker controls and what goes wrong:**
  - A multi-vCPU guest runs a per-CPU read-locked hypercall on vCPU 0 concurrently with a write-locked hypercall on vCPU 1 (e.g., `GNTTABOP_setup_table`, `GNTTABOP_set_version`, or p2m modification taking `_percpu_write_lock` at `xen/common/rwlock.c:120`).
  - In `_percpu_read_unlock()` (`xen/include/xen/rwlock.h:410-418`), `smp_wmb()` is placed **after** `this_cpu_ptr(per_cpudata) = NULL` with no `arch_lock_release_barrier()` / `barrier()` before it (and in release builds `ASSERT` and `lock_exit` compile out):
    ```c
    if ( unlikely(this_cpu_ptr(per_cpudata) != percpu_rwlock ) )
    {
        read_unlock(&percpu_rwlock->rwlock);
        return;
    }
    this_cpu_ptr(per_cpudata) = NULL;
    smp_wmb();
    preempt_enable();
    ```
  - Because `this_cpu_ptr()` (`xen/include/xen/percpu.h:57`, `RELOC_HIDE` at `compiler.h:162`, `get_cpu_info` at `asm/current.h:91`) has no memory clobber and does not alias caller data (`gt->gt_version`, `gt->nr_grant_frames`, `p2m` state), the compiler can schedule critical-section reads after `this_cpu_ptr(per_cpudata) = NULL` (before `smp_wmb()`).
  - Consequences:
    - `[shown]` No compiler or memory release barrier precedes `this_cpu_ptr(per_cpudata) = NULL`, unlike `_read_unlock()` (`rwlock.h:139`) and `_write_unlock()` (`rwlock.h:247`) fixed in XSA-314; `smp_wmb()` after the store is redundant with `preempt_enable()`'s `barrier()` on x86 and does not order prior loads before the unlock store.
    - `[inferred]` If GCC schedules a critical-section load past `this_cpu_ptr(per_cpudata) = NULL`, a concurrent writer polling `per_cpu_ptr(per_cpudata, cpu) != percpu_rwlock` (`xen/common/rwlock.c:157`) can enter its write critical section and modify or tear down shared grant-table or p2m structures while the reader is still reading them, causing torn/stale reads or use-after-free/crash in Xen.

- **Preconditions under Qubes defaults:**
  - Any multi-vCPU HVM/PVH qube, PV stub domain, or driver domain under default Qubes x86_64 configuration (`CONFIG_DEBUG` unset, XSM off).
  - Not established by source review alone: whether GCC 14.3.1 in the shipped Fedora 41 release build actually reorders a critical-section load across line 415 in a specific guest-reachable caller (`grant_table.o`, `p2m.o`).

- **Decisive observation for a lab test:**
  - Disassemble the release-build `grant_table.o` and `p2m.o` functions that inline `_percpu_read_unlock()` (e.g., `gnttab_prepare_for_transfer`, `gnttab_query_size`, `gnttab_map_grant_ref`, `__get_gfn_type_access`) and inspect whether any load from `struct grant_table` or `struct p2m_domain` is scheduled after the store zeroing the per-CPU `grant_rwlock`/`p2m_percpu_rwlock` pointer and before the subsequent compiler barrier.

- **Duplicate search:**
  - Upstream `QubesOS/xen` `dev-qubes` HEAD (`119f9b8f47`): `git log -L 395,436:xen/include/xen/rwlock.h` shows `_percpu_read_unlock` unchanged since `6b09ca19d9` (still unfixed).
  - `xsa-history.tsv`: `XSA-314` (`6890a04072e6`) fixed missing `arch_lock_release_barrier()` in `_read_unlock()` and `_write_unlock()` in the same file, missing `_percpu_read_unlock()`.
  - Tracker grep (`/srv/qubes-lab/tracker`): no existing advisory, issue, or PR covers `_percpu_read_unlock` (only an unrelated `XV-004` raw query row).

- **Comparison with `r43`:**
  - `r43` `xen/include/xen/rwlock.h` is byte-for-byte identical to `r44`.

- **Variants checked:**
  - `xenidx.py similar r44:xen/include/xen/rwlock.h:_percpu_read_unlock`: `_read_unlock` (`rwlock.h:139`) and `_write_unlock` (`rwlock.h:247`) already call `arch_lock_release_barrier()`; `_percpu_write_unlock` (`rwlock.h:424`) shares the same missing release barrier (`LEAD X44-0207-02`); `mm_read_unlock` (`mm-locks.h:164`) delegates directly to `_percpu_read_unlock`.
  - `xenidx.py query "lock unlock missing memory barrier before clearing lock flag or per-cpu pointer"`: checked `l3t_unlock` (`xen/arch/x86/mm.c:2119`) and `page_unlock` (`xen/arch/x86/mm.c:2066`), both use full-barrier `cmpxchg`; `mm_unlock` (`mm-locks.h:198`) delegates to `rspin_unlock` (`spinlock.c:369`, which calls `arch_lock_release_barrier()`); `p2m_unlock`/`mm_write_unlock` delegate to `_percpu_write_unlock`.

- **Optional features/modes/parameters:**
  - Grant tables (`opt_gnttab_max_version = 1`, `xen/common/grant_table.c:186`) and EPT/p2m are enabled by default for all Qubes AppVMs, stubdoms, and driver domains (`libxl_create.c:471-475`); guests cannot disable them.
  - `CONFIG_DEBUG` is unset in Qubes `xen/.config` (cannot be changed by guest).

- **Ratings:**
  - `defect: high` — Clear missing release barrier (and misplaced `smp_wmb()`) in a core hypervisor lock primitive, directly matching the XSA-314 defect class missed in the same file.
  - `trigger under Qubes defaults: low` — On x86_64 (TSO hardware), triggering requires GCC 14.3.1 to actually reorder a critical-section load past `this_cpu_ptr(per_cpudata) = NULL` in an inlined caller plus winning a tight cross-vCPU race; unverified in compiled object code.

---

## LEAD X44-0207-02 | xen/include/xen/rwlock.h:431 | `_percpu_write_unlock` clears `writer_activating` before any release barrier

- **Path from attacker to line:**
  - Grant-table path: guest `HYPERVISOR_grant_table_op` -> `do_grant_table_op` (`xen/common/grant_table.c`) -> `gnttab_set_version` (`grant_table.c:3370`), `gnttab_setup_table` (`grant_table.c:2158`), `gnttab_map_grant_ref` (`grant_table.c:1313`), `gnttab_unmap_grant_ref` (`grant_table.c:1592`), or `gnttab_swap_grant_ref` (`grant_table.c:3561`) -> `grant_write_unlock` (`grant_table.c:427`) -> `percpu_write_unlock` (`xen/include/xen/rwlock.h:450`) -> `_percpu_write_unlock` (`xen/include/xen/rwlock.h:431`).
  - P2M path: HVM/PVH guest `HYPERVISOR_memory_op` -> `p2m_unlock` (`xen/arch/x86/mm/mm-locks.h:323`) -> `mm_write_unlock` (`mm-locks.h:152`) -> `_percpu_write_unlock` (`xen/include/xen/rwlock.h:431`).

- **What the attacker controls and what goes wrong:**
  - A multi-vCPU guest triggers a write-locked grant-table or p2m operation on vCPU 0 concurrently with a fast-path read-locked operation on vCPU 1.
  - Fast-path readers in `_percpu_read_lock()` (`xen/include/xen/rwlock.h:370-373`) synchronize solely on `percpu_rwlock->writer_activating` and never touch `percpu_rwlock->rwlock`:
    ```c
    this_cpu_ptr(per_cpudata) = percpu_rwlock;
    smp_mb();
    if ( unlikely(percpu_rwlock->writer_activating) )
    ```
  - In `_percpu_write_unlock()` (`xen/include/xen/rwlock.h:424-436`), `percpu_rwlock->writer_activating = 0` runs before `write_unlock(&percpu_rwlock->rwlock)` with no preceding `arch_lock_release_barrier()` / `barrier()`:
    ```c
    ASSERT(percpu_rwlock->writer_activating);
    percpu_rwlock->writer_activating = 0;

    lock_exit(&percpu_rwlock->rwlock.lock.debug);

    write_unlock(&percpu_rwlock->rwlock);
    ```
  - For example, in `gnttab_set_version()` (`xen/common/grant_table.c:3367-3370`), `gt->gt_version = op.version;` directly precedes `grant_write_unlock(gt);`, and in `mm_write_unlock()` (`mm-locks.h:147-152`), `l->locker = -1;` directly precedes `percpu_write_unlock()`. Because `arch_lock_release_barrier()` only executes later inside `write_unlock()` (`rwlock.h:247`), the compiler can reorder non-aliasing critical-section writes past `percpu_rwlock->writer_activating = 0` into the gap before `write_unlock()`.
  - Consequences:
    - `[shown]` `percpu_rwlock->writer_activating = 0` admits fast-path readers without any preceding compiler or memory release barrier, unlike `_write_unlock()` (`rwlock.h:247`) fixed in XSA-314.
    - `[inferred]` If GCC schedules a write-critical-section store (e.g., `gt->gt_version = op.version` or `l->locker = -1` / grant table metadata updates) after `writer_activating = 0`, a concurrent fast-path reader observing `writer_activating == 0` enters the critical section while protected state is only partially updated (for example observing inconsistent `gt->gt_version` vs `gt->status` / `gt->shared_raw` when v2 is enabled, or inconsistent `mm_rwlock_t.locker`).

- **Preconditions under Qubes defaults:**
  - Any multi-vCPU HVM/PVH qube, PV stub domain, or driver domain under default Qubes x86_64 configuration (`CONFIG_DEBUG` unset, XSM off). Note `opt_gnttab_max_version` defaults to `1` (`grant_table.c:186`), so the v2-to-v1 `gnttab_unpopulate_status_frames` sub-case requires `gnttab=max-ver:2`, whereas v1 grant operations (`gnttab_setup_table`, `gnttab_set_version` 0->1/1->1, `gnttab_map_grant_ref`, `gnttab_swap_grant_ref`) and p2m (`mm_write_unlock`) are active by default.
  - Not established by source review alone: whether GCC 14.3.1 in the shipped release build actually reorders critical-section stores past `writer_activating = 0` in `grant_table.o` or `p2m*.o`.

- **Decisive observation for a lab test:**
  - Disassemble release-build `grant_table.o` (`gnttab_set_version`, `gnttab_swap_grant_ref`, `gnttab_setup_table`) and `p2m*.o` (`mm_write_unlock` call sites) and check whether any store to protected fields (`gt->gt_version`, `status_entry`, `l->locker`, or p2m structures) is emitted after the byte store clearing `writer_activating` and before the `lock andl` in `_write_unlock()`.

- **Duplicate search:**
  - Upstream `QubesOS/xen` `dev-qubes` HEAD (`119f9b8f47`): `git log -L 395,436:xen/include/xen/rwlock.h` confirms `_percpu_write_unlock` is unchanged and unfixed.
  - `xsa-history.tsv`: `XSA-314` (`6890a04072e6`) fixed `_read_unlock()` and `_write_unlock()` in `rwlock.h` but missed `_percpu_write_unlock()`.
  - Tracker grep (`/srv/qubes-lab/tracker`): no existing advisory, issue, or PR covers `_percpu_write_unlock` or `writer_activating`.

- **Comparison with `r43`:**
  - `r43` `xen/include/xen/rwlock.h` is byte-for-byte identical to `r44`.

- **Variants checked:**
  - `xenidx.py similar r44:xen/include/xen/rwlock.h:_percpu_write_unlock`: `_percpu_read_unlock` (`rwlock.h:395`) shares the same missing release barrier (`LEAD X44-0207-01`); `_write_unlock` (`rwlock.h:247`) has `arch_lock_release_barrier()`; `grant_write_unlock` (`grant_table.c:425`) and `mm_write_unlock` (`mm-locks.h:145`) delegate directly to `_percpu_write_unlock`.
  - `xenidx.py query "lock unlock missing memory barrier before clearing lock flag or per-cpu pointer"`: `page_unlock` and `l3t_unlock` (`xen/arch/x86/mm.c`) use `cmpxchg`; `mm_unlock` (`mm-locks.h:198`) uses `rspin_unlock` (which calls `arch_lock_release_barrier()`).

- **Optional features/modes/parameters:**
  - Grant tables (`opt_gnttab_max_version = 1`, `xen/common/grant_table.c:186`, `libxl_create.c:471-475`) and p2m are enabled by default; `gnttab=max-ver:2` is non-default (Xen cmdline, guest cannot change).
  - `CONFIG_DEBUG` is unset in Qubes `xen/.config` (guest cannot change).

- **Ratings:**
  - `defect: high` — Clear missing release barrier before the store (`writer_activating = 0`) that releases the lock to fast-path readers, directly matching XSA-314.
  - `trigger under Qubes defaults: low` — On x86_64 (TSO hardware), triggering requires GCC 14.3.1 to reorder a critical-section store past `writer_activating = 0` in an inlined caller plus winning a tight cross-vCPU race; unverified in compiled object code.
