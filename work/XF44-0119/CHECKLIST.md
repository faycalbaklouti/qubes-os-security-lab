# Bug-Class Checklist — Chunk X44-0119 (r44)

Files covered:
- `xen/arch/x86/mm/mem_access.c:1-480` (10 functions)
- `xen/arch/x86/mm/mm-locks.h:1-397` (29 functions)
- `xen/arch/x86/mm/nested.c:1-62` (3 functions)
- `xen/arch/x86/mm/p2m-basic.c:1-236` (9 functions)

Note on `scope.tsv` reachability discrepancies checked against r44 code:
- `scope.tsv` states `XENMEM_access_op only from the stub domain on its target; altp2m, PoD and nested p2m are off unless configured`.
- Checked in code: (1) `mem_access_memop()` (`xen/common/mem_access.c:42-50`) invokes `p2m_mem_access_sanity_check(d)` (`mem_access.c:468`) before `xsm_mem_access(XSM_DM_PRIV, d)`, so any unprivileged guest reaches `p2m_mem_access_sanity_check()` on any live remote domid; conversely, even a stub domain is stopped at `vm_event_check_ring(d->vm_event_monitor)` (`common/mem_access.c:55`, `-ENODEV`) unless dom0 enables `vm_event_monitor` (`XSM_PRIV`). (2) `p2m_mem_access_check()` (`mem_access.c:132`) is reachable under Qubes defaults on Intel VT-d hardware by an HVM/PVH driver domain via an instruction fetch on an RMRR identity-mapped page (`intel_iommu_assign_device` maps RMRRs with `p2m_access_rw` -> EPT `x=0` -> `hvm_hap_nested_page_fault` calls `p2m_mem_access_check`). (3) `mm_lock_pod` (`mm-locks.h:353`) is reachable by any HVM/PVH guest via `XENMEM_decrease_reservation` -> `p2m_pod_decrease_reservation` -> `decrease_reservation` (`p2m-pod.c:518`) even when PoD is off, because `pod_lock(p2m)` is acquired before checking `p2m->pod.entry_count == 0`.

## a. Sizes, counts, and indices from a guest
- Checked `p2m_set_mem_access()` (`mem_access.c:305-359`): `uint32_t nr, start, mask` loop (`gfn_l = gfn_x(gfn) + start; nr > start; ++gfn_l`) and `nr > ++start` continuation check. Verified upstream overflow/bound checks in `mem_access_memop()` (`common/mem_access.c:63-66`) and fixed `nr=1, start=0` in `do_altp2m_op()` (`hvm.c:4802`). Verified `++start` cannot wrap past `nr`.
- Checked `p2m_set_mem_access_multi()` (`mem_access.c:361-422`): `while (start < nr)` and `nr > ++start`. Verified `common/mem_access.c:34` truncates `unsigned long start_iter` to `uint32_t start`, bounded by `start < nr` and `!(start & mask)`.
- Checked `altp2m_idx` validation via `altp2m_is_eptp_valid(d, altp2m_idx)` (`idx < d->nr_altp2m`) at `mem_access.c:318,374,437`.
- Checked `_p2m_get_mem_access()` (`mem_access.c:55,66-69`): `(unsigned int)a >= ARRAY_SIZE(memaccess)` guard before `memaccess[a]`, and checked all writers of `p2m->default_access` (`p2m-basic.c:34`, `mem_access.c:331`, `altp2m.c:389`) to confirm values remain within `0..10`.
- Checked `p2m_mem_access_check()` (`mem_access.c:226`): page-offset mask `gpa & ((1 << PAGE_SHIFT) - 1)`.
- Checked `mm-locks.h`: compile-time lock order constants `8..64 <= MM_LOCK_ORDER_MAX (64)`; `p2m->defer_flush` is `unsigned int`; `mm_rwlock_t.recurse_count` is `int`.
- Checked `nested.c:31,53` (`MAX_NESTEDP2M` constant loop) and `p2m-basic.c:182` (`!(++i % 1024)` unsigned preemption counter).
- Leads produced: none.

## b. Guest-controlled array indices without `array_index_nospec()` / `evaluate_nospec()`
- Checked all array indexing in `mem_access.c`: `d->arch.altp2m_p2m[array_index_nospec(altp2m_idx, d->nr_altp2m)]` at `mem_access.c:321,377,440`, plus `altp2m_is_eptp_valid()` (`asm/altp2m.h:27`) using `array_index_nospec(idx, MAX_EPTP)`. Checked `_p2m_get_mem_access()` (`mem_access.c:55,69`) indexing `memaccess[]` by internal `p2m_access_t` (and verified `xenmem_access_to_p2m_access()` in `p2m.c:2244` uses `array_index_nospec` on guest `xaccess`).
- Checked `mm-locks.h`: no guest-indexed arrays; verified `block_lock_speculation()` at `mm-locks.h:141,344`.
- Checked `nested.c` and `p2m-basic.c`: no guest-indexed arrays.
- Leads produced: none.

## c. Guest memory double fetch and guest handle handling
- Checked all guest memory accesses in the chunk: `copy_from_guest_offset(&gfn_l, pfn_list, start, 1)` and `copy_from_guest_offset(&access, access_list, start, 1)` in `p2m_set_mem_access_multi()` (`mem_access.c:391-392`). Both use range-checked `copy_from_guest_offset` (not `__copy_*`) into local variables read once before validation and use; no double fetch.
- Checked interaction between `copy_from_guest_offset()` and held locks in `p2m_set_mem_access_multi()` (`mem_access.c:381-396`): calling `copy_from_guest_offset()` for a non-control HVM/PVH caller (`C != d`) while holding `p2m_lock(ap2m)` (order 40) triggers `p2m_read_lock(C->hostp2m)` (order 16) -> `_check_lock_level()` `BUG()`.
- Leads produced: `X44-0119-02`.

## d. Locking, lock order, RCU, teardown races, and use-after-free
- Checked the full `mm-locks.h` hierarchy: `nestedp2m (8) < p2m (16) < per_page_sharing (24) < altp2mlist (32) < altp2m (40) < pod (48) < page_alloc (56) < paging (64)` and the `is_control_domain(d)` bias `+64` in `_lock_level()` (`mm-locks.h:50-55`).
- Checked `_mm_read_lock()` (`mm-locks.h:155-162`) and its sole caller `p2m_get_page_from_gfn()` (`p2m.c:394-402`): guarded by `!p2m_locked_by_me(p2m)`, avoiding write-then-read self-deadlock, and performs no lock-acquiring slow paths under the read lock.
- Checked `_mm_lock()` (`mm-locks.h:77-91`) recursive branch: line 90 unconditionally sets `mm_lock_level`, but the only `mm_lock_recursive` user is `paging_lock_recursive` at level 64 (already the maximum level for unprivileged domains).
- Checked `p2m_lock()` / `p2m_unlock()` (`mm-locks.h:314-329`) and `p2m_unlock_and_tlb_flush()` (`p2m.c:284-293`): `defer_flush` is mutated strictly under the write lock and TLB flush runs after the outermost write lock drops.
- Checked `p2m_mem_access_check()` (`mem_access.c:154-171,187-198`): recursive `gfn_lock`/`gfn_unlock` pairs are balanced on all return paths (including `domain_crash` at line 182), while outer `hvm_hap_nested_page_fault` holds `get_gfn_type_access` lock.
- Checked `p2m_set_mem_access_multi()` (`mem_access.c:381-396`): acquires `p2m_lock(p2m)` (16) and `p2m_lock(ap2m)` (40) across `copy_from_guest_offset()`, violating lock order against `C->hostp2m` (16) for non-control HVM/PVH callers targeting another domain (`BUG()`).
- Checked `p2m_init()` (`p2m-basic.c:131-136`) vs `p2m_init_nestedp2m()` (`nested.c:42`) and `p2m_teardown_nestedp2m()` (`nested.c:58`): `p2m_teardown_hostp2m(d)` frees `hostp2m` at line 134 before `p2m_teardown_nestedp2m(d)` at line 135 calls `list_del(&p2m->np2m_list)` on entries linked into `hostp2m->np2m_list` (heap UAF write). Verified `p2m_final_teardown()` (`p2m-basic.c:206-210`) uses the reverse, safe order.
- Checked `p2m_set_mem_access` / `p2m_set_mem_access_multi` / `p2m_get_mem_access` access to `d->arch.altp2m_p2m[altp2m_idx]` without `altp2m_list_lock`: `altp2m_p2m` array entries remain allocated until `p2m_final_teardown()`, and `p2m_destroy_altp2m_by_id()` pauses target vCPUs via `domain_pause_except_self()`.
- Leads produced: `X44-0119-01`, `X44-0119-02`.

## e. Reference counts
- Checked all four files for `get_page`/`put_page`, `get_domain`/`put_domain`, `rcu_lock_domain_by_id`/`rcu_unlock_domain`, and grant map refcounts: none are directly manipulated in this chunk.
- Verified callers `mem_access_memop()` (`common/mem_access.c:42-119`), `do_altp2m_op()` (`hvm.c:4600-4910`), and `acquire_resource()` (`common/memory.c:1433-1455`) release RCU domain locks on all error paths.
- Checked allocation/free pairing in `p2m_init_one` (`p2m-basic.c:51-70`), `p2m_free_one` (`p2m-basic.c:72-79`), `p2m_init_hostp2m` (`p2m-basic.c:81-97`), `p2m_init_nestedp2m` (`nested.c:25-46`), and `p2m_teardown` (`p2m-basic.c:148-194`): balanced except for the teardown-order UAF in `p2m_init`.
- Leads produced: `X44-0119-01`.

## f. Error paths leaving state half-updated
- Checked `p2m_init()` (`p2m-basic.c:124-136`): `p2m_init_nestedp2m` failure cleanly calls `p2m_teardown_hostp2m`; `p2m_init_altp2m` failure calls `p2m_teardown_hostp2m` before `p2m_teardown_nestedp2m` (UAF write). Also verified `arch_domain_create()` (`arch/x86/domain.c:877-879,948-949`) skips `paging_final_teardown()` when `p2m_init()` fails, avoiding a NULL deref in `p2m_teardown_altp2m()`.
- Checked `p2m_set_mem_access()` (`mem_access.c:325-333`): when `altp2m_idx != 0`, `xenmem_access_to_p2m_access(p2m, access, &a)` resolves `XENMEM_access_default` against `hostp2m` instead of `ap2m`, and `gfn == INVALID_GFN` overwrites `hostp2m->default_access` instead of `ap2m->default_access` (leaving `ap2m->default_access` unchanged while mutating `hostp2m`, asymmetric with `p2m_get_mem_access:440`). Same `hostp2m` resolution in `p2m_set_mem_access_multi()` (`mem_access.c:398`).
- Checked `p2m_teardown()` (`p2m-basic.c:166-190`): verified all insertions into `p2m->pages` (`p2m.c:466,1425`, `p2m-basic.c:190`) keep `root_pg` at the list head so preemption after 1024 pages cannot re-insert an already-linked `root_pg`.
- Leads produced: `X44-0119-01`, `X44-0119-03`.

## g. Hypercall continuations and preemption
- Checked `p2m_set_mem_access()` (`mem_access.c:347-351`) and `p2m_set_mem_access_multi()` (`mem_access.c:410-414`): both bound iterations per preemption check using `mask` (`0xff` for `XENMEM_access_op`, `0x3f` for `HVMOP_altp2m_set_mem_access_multi`), advance `start` monotonically, and return `start` (`> 0`) only when `nr > start` and `!(start & mask)`.
- Checked `p2m_teardown()` (`p2m-basic.c:182-186`): checks `general_preempt_check()` every 1024 freed pages when `preempted != NULL` (`hap_teardown`); `hap_final_teardown` and `paging_final_teardown` pass `NULL` after non-root pages have already been drained.
- Leads produced: none.

## h. `ASSERT()`, `BUG()`, `BUG_ON()`, `domain_crash()`, and `panic()`
- Checked `mem_access.c:160,166,169,196` (`ASSERT`): on the default-reachable Intel VT-d RMRR `insn_fetch` path, the RMRR entry is already 4K so `ept_set_entry` needs no page-table allocation and returns `0`; `rx2rw`/`n2rwx` require dom0 vm_event/altp2m.
- Checked `mem_access.c:182` (`domain_crash`): guarded by `p2m->access_required` (dom0 `XEN_DOMCTL_set_access_required` only).
- Checked `mem_access.c:449` (`ASSERT(atomic_read(&d->pause_count))`): caller `do_domctl` pauses `d` before calling.
- Checked `mm-locks.h:52` (`ASSERT(l <= MM_LOCK_ORDER_MAX)`): compile-time constants <= 64.
- Checked `mm-locks.h:68` (`BUG()` in `_check_lock_level`): reachable from `mem_access.c:391` (`X44-0119-02`).
- Checked `mm-locks.h:89` (`panic()` in `_mm_lock`): fires on non-recursive re-entry; checked all lock sites in the chunk and direct callers for self-re-entry.
- Checked `mm-locks.h:213` (`BUG_ON(*recurse_count == 0)`): only passed non-NULL by `page_sharing_mm_unlock` (`!CONFIG_MEM_SHARING`).
- Checked `p2m-basic.c:163` (`ASSERT(atomic_read(&d->shr_pages) == 0)`): under `#ifdef CONFIG_MEM_SHARING` (not built).
- Leads produced: `X44-0119-02`.

## i. Uninitialised data copied to a guest
- Checked all four files: no `copy_to_guest` calls exist directly in this chunk. `_p2m_get_mem_access()` initializes `*access` before returning 0 (`mem_access.c:55,69`), and `p2m_mem_access_check()` zero-allocates `vm_event_request_t` via `xzalloc()` (`mem_access.c:219`).
- Leads produced: none.

## j. 32-bit compat translation; PV vs HVM vs PVH; other vCPUs
- Checked `CONFIG_COMPAT=y` (32-bit HVM guests; `CONFIG_PV32` is off) in `compat_memory_op(XENMEM_access_op)` (`xen/common/compat/memory.c:338-352,606`) and `compat_altp2m_op()` (`xen/arch/x86/hvm/hvm.c:4954-5024`): guest array handles `pfn_list` and `access_list` are converted with `guest_from_compat_handle` and still read from guest memory under `p2m_lock(ap2m)` in `p2m_set_mem_access_multi()`, so `X44-0119-02` applies to both 64-bit and 32-bit compat HVM callers.
- Checked PV vs HVM/PVH differences: PV domains return early in `p2m_initialise` (`p2m-basic.c:37-38`), `p2m_init` (`p2m-basic.c:116`), and `arch_acquire_resource_check` (`p2m-basic.c:224`). Because Qubes stub domains are PV64 (`!is_hvm_domain`), their `copy_from_guest_offset` does not acquire a caller p2m lock.
- Checked cross-vCPU synchronization: `arch_p2m_set_access_required` requires `d` paused; `p2m_teardown` runs during domain teardown; `p2m_destroy_altp2m_by_id` pauses other vCPUs before resetting an altp2m view.
- Leads produced: `X44-0119-02` (applies to compat and native HVM/PVH callers).

## k. XSM checks for stub domains and driver domains
- Checked `xsm_mem_access(XSM_DM_PRIV, d)` (`xen/common/mem_access.c:50`): stubdom passes for its target, then fails `-ENODEV` at `vm_event_check_ring(d->vm_event_monitor)` unless dom0 enabled the ring (`XEN_DOMCTL_vm_event_op`, `XSM_PRIV`). Noted `p2m_mem_access_sanity_check(d)` (`mem_access.c:468`) is called at `common/mem_access.c:47` before `xsm_mem_access()`, allowing any guest to observe `-EINVAL` (PV/non-VMX) vs `-EPERM` (Intel VMX HVM/PVH) on live remote domids (same pre-XSM ordering pattern as `dm_op` in `xen/arch/x86/hvm/dm.c:355-361`, outside this chunk).
- Checked `xsm_hvm_altp2mhvm_op()` (`xen/include/xsm/dummy.h:562-580`): `XEN_ALTP2M_external` and `XEN_ALTP2M_limited` grant `XSM_DM_PRIV` (stubdom) access to `HVMOP_altp2m_set_mem_access{,_multi}` (`X44-0119-02`, `X44-0119-03`), while `XEN_ALTP2M_mixed` grants `XSM_TARGET`. Enabling `HVM_PARAM_ALTP2M` itself requires `XSM_PRIV` (`xsm_hvm_param_altp2mhvm` or `XEN_DOMCTL_createdomain`).
- Checked `xsm_domain_resource_map(XSM_DM_PRIV, d)` (`common/memory.c:1437`): `arch_acquire_resource_check(currd)` runs on `current->domain` before XSM.
- Checked `xsm_domctl(XSM_PRIV, d, op)` (`common/domctl.c:550`): gates `XEN_DOMCTL_set_access_required` (`arch_p2m_set_access_required`), `XEN_DOMCTL_vm_event_op` (enable/disable/resume), and domain creation/destruction (`p2m_init`, `p2m_teardown`, `p2m_final_teardown`).
- Leads produced: none directly from missing XSM checks (noted pre-XSM `p2m_mem_access_sanity_check` ordering in `common/mem_access.c:47` outside chunk).

## l. Chunk's own XSA history
- `xen/arch/x86/mm/mm-locks.h` — **XSA-453** (`03cf7ca23e0e`, `197ecd838a`): ensured lock wrappers are `always_inline`, added `block_lock_speculation()` to `_mm_write_lock()`'s recursive branch (`mm-locks.h:141`), and introduced `gfn_lock_if()` (`mm-locks.h:338-345`). Verified all lock wrappers in `mm-locks.h` are `always_inline` and have no unprotected bypass branches (`_mm_lock` always calls `rspin_lock`, `_mm_read_lock` always calls `percpu_read_lock`). Noted `mem_access.c:336-337,382-383` have `if (ap2m) p2m_lock(ap2m);` after unconditional `p2m_lock(p2m)` (conditional lock without else-barrier, reachable only when non-default altp2m is active).
- `xen/arch/x86/mm/p2m-basic.c` — **XSA-410** (`1df52a270225`): added `remove_root` handling to `p2m_teardown()` (`p2m-basic.c:148-194`) and `arch_acquire_resource_check()` (`p2m-basic.c:213-227`) to prevent foreign-mapping reference leaks with altp2m or nestedhvm. Verified `p2m_teardown()` preserves `root_pg` at list head across 1024-page preemption and `arch_acquire_resource_check()` blocks both altp2m and nestedhvm. Also checked `p2m_init()` teardown in the same file and found the teardown-order UAF (`X44-0119-01`).
- Leads produced: `X44-0119-01` (same teardown area of `p2m-basic.c`).
