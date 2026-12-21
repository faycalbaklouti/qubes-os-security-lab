# Bug-Class Checklist: X44-0130 (`xen/common/compat/memory.c:1-746`, tree `r44`)

Scope note check (`scope.tsv`): `scope.tsv` assigns class `G`, which matches reachability because any HVM or PVH qube or driver domain reaches `compat_memory_op()` via `hvm_hypercall()` (`xen/arch/x86/hvm/hypercall.c:174-175`) -> `hvm_memory_op()` (`hypercall.c:35`) when invoking `vmcall`/`vmmcall` in 32-bit, 16-bit, or real mode (and via `hvm_do_multicall_call()` at `hypercall.c:213`). Two details in `scope.tsv`'s note do not apply to `xen/common/compat/memory.c` under Qubes defaults: (1) Qubes disables `CONFIG_PV32` (`xen/.config`) and runs HVM stub domains as PV64, so stub domains call native `do_memory_op()`, not `compat_memory_op()`, and `XENMEM_access_op` in `compat/memory.c` is not reached from PV64 stub domains (and `mem_access_memop()` also requires `d->vm_event_monitor`, off by default); (2) `compat/memory.c` translates `XENMEM_*` memory ops only, while compat MMU hypercalls live in `xen/arch/x86/x86_64/compat/mm.c`.

## a. Sizes, counts, and indices from a guest
- Checked `get_reserved_device_memory()` (`xen/common/compat/memory.c:27-54`): `grdm->used_entries` (`unsigned int`) is checked against `grdm->map.nr_entries` (`:37`) before copying, and 64-to-32-bit truncation of `start_pfn` and `nr_pages` is checked at `:43-44` (`-ERANGE`). Missing `if ( !nr ) return 1;` probe guard causes AMD IOMMU `func(0, 0, sbdf, ctxt)` calls (`xen/drivers/passthrough/amd/iommu_map.c:725,733`) to count and copy zero-length probe entries (`LEAD X44-0130-03`).
- Checked `XENMEM_increase_reservation`, `XENMEM_decrease_reservation`, `XENMEM_populate_physmap` (`:96-155`): `start_extent = cmd >> MEMOP_EXTENT_SHIFT` is at most 26 bits (`0x03ffffff`); `cmp.rsrv.nr_extents` is bounded by `UINT_MAX >> MEMOP_EXTENT_SHIFT` (`:103`); `end_extent = start_extent + (COMPAT_ARG_XLAT_SIZE - sizeof(*nat.rsrv)) / sizeof(*space)` (`+ 1020`) cannot overflow `unsigned int`; `end_extent` is clamped to `cmp.rsrv.nr_extents` (`:112-113`), and `start_extent >= nr_extents` runs 0 loop iterations and returns `start_extent` in `do_memory_op()` (`xen/common/memory.c:1571`).
- Checked `XENMEM_exchange` (`:157-243`): `in.extent_order` and `out.extent_order` are bounded `< BITS_PER_INT` (`:165-166`), so `ABS(order_delta) <= 31`; `(1U << ABS(order_delta)) + 1` reaches at most `0x80000001U` before promotion to `size_t` by `* sizeof(*space)` (`:188-190`); `((~0U >> extent_order) < nr_extents)` prevents left-shift overflow at `:174-178`. However, `:199` computes `end_extent += start_extent;` in 32-bit `unsigned int` without checking overflow when `start_extent` (`cmp.xchg.nr_exchanged`) is within the batch count of `UINT_MAX` (`LEAD X44-0130-06`).
- Checked `XENMEM_add_to_physmap_batch` (`:263-326`): `size` is `uint16_t` (0..65535); `limit = (8192 - 32) / (8 + 8) = 510`; `idxs` occupies `[32, 4112)` and `gpfns` occupies `[4112, 8192)` inside `COMPAT_ARG_XLAT_VIRT_BASE`; `end_extent = start_extent + limit` cannot overflow 32-bit unsigned int for 26-bit `start_extent`.
- Checked `XENMEM_acquire_resource` (`:410-476, 617-725`): `xlat_max_frames = (8192 - 32) / 8 = 1020`; `start_extent >= cmp.mar.nr_frames` checked at `:434`; `nat.mar->nr_frames` clamped to `min(nat.mar->nr_frames, xlat_max_frames)` at `:450`; backwards expansion loop (`:471-472`) fits inside `COMPAT_ARG_XLAT_SIZE`. Note that clamping `nat.mar->nr_frames` before calling `acquire_resource()` hides `cmp.mar.nr_frames > (UINT_MAX >> MEMOP_EXTENT_SHIFT)` from `xen/common/memory.c:1464`, though `acquire_resource()` requires `XSM_DM_PRIV` and caps frames to `resource_max_frames()`.
- Checked return clamping (`:739-745`): `rc` (`long`) is clamped to `[INT_MIN, INT_MAX]` before returning `int`.
- Leads produced: `LEAD X44-0130-03`, `LEAD X44-0130-06`.

## b. Guest-controlled array indices and nospec
- Checked every array indexing site in `xen/common/compat/memory.c`:
  - `:124-134` (`*space++`), `:210-216` (`*space++`), `:294-304` (`idxs[i]`, `gpfns[i]`), `:471-472` (`xen_frame_list[x] = compat_frame_list[x]`), `:512-518` (`nat.rsrv->extent_start.p[start_extent]`), `:567-578` (`nat.xchg->out.extent_start.p[start_extent]`), `:664-675` (`compat_frame_list[i] = xen_frame_list[i]`).
  - All indices are sequential loop counters bounded by `COMPAT_ARG_XLAT_SIZE` capacity (<=1020) rather than direct guest-supplied table lookup indices into hypervisor metadata arrays. No guest-indexed kernel pointer/table lookup exists in this file.
- Leads produced: none.

## c. Double fetch, unchecked handles, and guest memory accessors
- Checked `copy_from_guest`, `__copy_to_guest`, `__copy_field_to_guest`, `__copy_from_compat_offset`, `__copy_to_compat_offset`, and `compat_handle_okay` across every case:
  - `get_reserved_device_memory()` (`:46`): uses `__copy_to_compat_offset` after `compat_handle_okay(grdm.map.buffer, grdm.map.nr_entries)` at `:390` and `grdm->used_entries < grdm->map.nr_entries` at `:37`. For HVM/PVH, `paging_mode_external()` short-circuits `compat_handle_okay`, and `__raw_copy_to_guest` invokes `copy_to_user_hvm` -> `hvm_copy_to_guest_linear` which validates guest paging on every write.
  - `XENMEM_increase_reservation` / `decrease_reservation` / `populate_physmap` (`:99-108, 127, 517`): checks `copy_from_guest(&cmp.rsrv, arg, 1)` and `compat_handle_okay(cmp.rsrv.extent_start, cmp.rsrv.nr_extents)`. On split loop iterations (`do ... while (split > 0)`), `:99` re-fetches `cmp.rsrv` from guest memory and re-applies all checks (`:103-113`), bounding `end_extent` and preventing OOB if a concurrent vCPU mutates `arg`.
  - `XENMEM_exchange` (`:161-185, 213, 572, 581`): checks `copy_from_guest(&cmp.xchg, arg, 1)` and `compat_handle_okay` on both `.in.extent_start` and `.out.extent_start`; re-fetches and re-validates on loop iterations; `__copy_field_to_guest` at `:581` follows validated `copy_from_guest` at `:161`.
  - `XENMEM_add_to_physmap` (`:256`), `XENMEM_add_to_physmap_batch` (`:279-285, 299-300`), `XENMEM_remove_from_physmap` (`:330`), `XENMEM_access_op` (`:339`), `XENMEM_get_vnumainfo` (`:363, 489, 613`), `XENMEM_reserved_device_memory_map` (`:389-391, 403`), `XENMEM_acquire_resource` (`:414, 460-465, 625, 677`): every `__copy_*` to `arg` is preceded by `copy_from_guest` on `arg`; every `__copy_{from,to}_compat_offset` is preceded by `compat_handle_okay` (or uses `copy_to_user_hvm` / `copy_from_user_hvm` for HVM/PVH).
  - Checked `is_compat_arg_xlat_range()` (`xen/arch/x86/include/asm/x86_64/uaccess.h:19-24`) and `copy_{to,from}_user_hvm()` (`xen/arch/x86/hvm/hvm.c:3453-3494`): a 32-bit compat handle plus 32-bit offset (`<= 0x8ffffffff`) cannot reach `COMPAT_ARG_XLAT_VIRT_BASE` (`0x00000200_80000000UL` for vCPU 0).
  - Verified that `nat.rsrv->extent_start` in `XENMEM_increase_reservation` (`:119-136`) is left uninitialized in `COMPAT_ARG_XLAT_VIRT_BASE`, then read back at `:514-518` when `increase_reservation()` skips writing it for translated guests (`LEAD X44-0130-01`).
- Leads produced: `LEAD X44-0130-01`.

## d. Locking, RCU, teardown races, and use-after-free
- `xen/common/compat/memory.c` acquires no locks directly and holds no domain/page pointers across calls; `COMPAT_ARG_XLAT_VIRT_BASE` is per-vCPU (`ARG_XLAT_START(current)`), allocated in `hvm_vcpu_initialise()` (`xen/arch/x86/hvm/hvm.c:1643`) and freed in `hvm_vcpu_destroy()`.
- Traced callee locking for `XENMEM_reserved_device_memory_map` (`:397`): `iommu_get_reserved_device_memory()` -> `amd_iommu_get_reserved_device_memory()` (`xen/drivers/passthrough/amd/iommu_map.c:702-723`) acquires and releases global `pcidevs_lock()` inside a loop over all `ivrs_bdf_entries` (up to 65,536) without preemption (`LEAD X44-0130-04`, amplified by `LEAD X44-0130-03`).
- Traced callee locking for `compat_memory_op()` `:193`: bare `printk()` acquires global `console_lock` with local IRQs disabled (`xen/drivers/char/console.c:1013-1014`) on every guest call without rate limiting (`LEAD X44-0130-02`).
- Leads produced: `LEAD X44-0130-02`, `LEAD X44-0130-03`, `LEAD X44-0130-04`.

## e. Reference counts
- `xen/common/compat/memory.c` does not directly call `get_page`/`put_page`, `get_domain`/`put_domain`, `rcu_lock_domain*`, or grant-table mapping refcounts; all reference counting occurs inside `do_memory_op()` and `compat_arch_memory_op()`.
- Checked whether early returns or error paths in `compat_memory_op()` leak any resources acquired prior to `do_memory_op()`: all allocations use stack unions (`cmp`, `grdm`) and the per-vCPU `COMPAT_ARG_XLAT_VIRT_BASE` scratch area, so early returns (`:100, 104, 108, 162, 167, 179, 185, 195, 214, 257, 280, 285, 301, 331, 340, 364, 387, 391, 394, 406, 415, 435, 465, 478, 591, 629, 690`) leak no heap memory or references.
- Leads produced: none.

## f. Error paths leaving state half-updated
- Checked `get_reserved_device_memory()` (`:46-48`) called from `amd_iommu_get_reserved_device_memory()` (`xen/drivers/passthrough/amd/iommu_map.c:725,733`): when `nr == 0` and `__copy_to_compat_offset` fails returning `-EFAULT`, `if ( func(0, 0, sbdf.sbdf, ctxt) )` treats `-EFAULT` as truthy instead of aborting with error (`LEAD X44-0130-03`).
- Checked `XENMEM_increase_reservation` / `XENMEM_populate_physmap` copy-out fault when `split < 0` (`:517-532`): on `__copy_to_compat_offset` failure after preemption, `:531` overwrites `rc` with `(start_extent << MEMOP_EXTENT_SHIFT) | op` rather than updating the continuation's `cmd` argument (`LEAD X44-0130-07`).
- Checked `XENMEM_exchange` copy-out fault (`:572-592`): writes `nr_exchanged` back to guest at `:580-584` and calls `domain_crash(current->domain)` if `split < 0` (`:588-590`) because a continuation cannot be cancelled cleanly.
- Checked `XENMEM_exchange` split batch transition (`:733`): after batch 1 commits `nr_exchanged` extents to the guest, `:733` sets non-zero `start_extent` bits in `cmd`, causing batch 2 to fail with `-EINVAL` at `xen/common/memory.c:1635` with the exchange half-completed (`LEAD X44-0130-05`).
- Checked `XENMEM_get_vnumainfo` (`:484-491`): on `-ENOBUFS`, copies back `nr_vnodes`, `nr_vcpus`, `nr_vmemranges` to `arg` as required by the ABI.
- Checked `XENMEM_access_op` (`:606`): on `XENMEM_access_op_get_access`, `nat.mao->access` is never copied back to guest `arg` (`LEAD X44-0130-08`).
- Leads produced: `LEAD X44-0130-03`, `LEAD X44-0130-05`, `LEAD X44-0130-07`, `LEAD X44-0130-08`.

## g. Hypercall continuations and preemption
- Checked `hypercall_xlat_continuation(&cmd, 2, 0x02, nat.hnd, arg)` (`:496-501`) and `xen/arch/x86/hypercall.c:115-217`: verified that `vmx_vmexit_handler()` (`xen/arch/x86/hvm/vmx/vmx.c:4191`) and `svm_vmexit_handler()` (`xen/arch/x86/hvm/svm/svm.c:2516`) invoke `hvm_sanitize_regs_fields()` on non-64-bit exits (XSA-454), clearing upper 32 bits of `regs->rbx`/`regs->rcx` before `hvm_hypercall()`, so a non-preempted guest cannot spoof `regs->rcx == COMPAT_ARG_XLAT_VIRT_BASE`.
- Checked `do { ... } while ( split > 0 );` loop preemption (`:733-737`): checks `hypercall_preempt_check()` between xlat batches and creates a continuation via `hypercall_create_continuation(__HYPERVISOR_memory_op, "ih", cmd, arg)`.
- Checked `XENMEM_exchange` continuation/split interaction (`:733` -> `:187` -> `xen/common/memory.c:1635`): `:733` encodes `start_extent << MEMOP_EXTENT_SHIFT` into `cmd`, which `XENMEM_exchange` never clears, causing `do_memory_op()` to reject batch 2 with `-EINVAL` (`LEAD X44-0130-05`).
- Checked `XENMEM_increase_reservation` / `XENMEM_populate_physmap` continuation copy-out error (`:525-531`): overwrites `rc` (returned as `regs->eax` hypercall number on re-execution) instead of `regs->ebx` / `mcs->compat_call.args[0]` (`LEAD X44-0130-07`).
- Checked `XENMEM_acquire_resource` two-level chunking (`:428-475, 617-725`): `cmd &= MEMOP_CMD_MASK` (`:444`) hides outer `start_extent` from `acquire_resource()`; on inner preemption (`split < 0`), `done = cmd >> MEMOP_EXTENT_SHIFT` is added to `start_extent` (`:694`) and `hypercall_create_continuation` overwrites the continuation `cmd` (`:713-715`).
- Checked `XENMEM_reserved_device_memory_map` (`:382-407`): invokes `iommu_get_reserved_device_memory()` with no preemption check; on AMD IOMMU (`amd_iommu_get_reserved_device_memory()`), iterates up to `ivrs_bdf_entries` (up to 65,536) without preemption (`LEAD X44-0130-04`, compounded by `LEAD X44-0130-03`).
- Leads produced: `LEAD X44-0130-03`, `LEAD X44-0130-04`, `LEAD X44-0130-05`, `LEAD X44-0130-07`.

## h. ASSERT(), BUG(), BUG_ON(), domain_crash(), and panic() paths
- Audited every `BUG_ON`, `ASSERT`, `domain_crash`, and `printk` in `xen/common/compat/memory.c`:
  - `:193` `printk(...)`: un-ratelimited host-level `XENLOG_DEFAULT` (`2 < XENLOG_LOWER_THRESHOLD = 3`) log message reachable by any unprivileged 32-bit HVM/PVH guest (`LEAD X44-0130-02`).
  - `:498` `BUG_ON(rc != __HYPERVISOR_memory_op)` and `:499` `BUG_ON((cmd & MEMOP_CMD_MASK) != op)`: guarded by `hypercall_xlat_continuation()` returning non-zero; with XSA-454 `hvm_sanitize_regs_fields()` zeroing upper 32 bits of GPRs on non-64-bit VM exits, `regs->rcx == nat.hnd` only holds when `do_memory_op()` actually created a continuation.
  - `:516` `BUG_ON(pfn != nat.rsrv->extent_start.p[start_extent])`: reachable in release builds (`BUG_ON` is unconditional) by any unprivileged 32-bit HVM/PVH guest on `XENMEM_increase_reservation` because `space` is left uninitialized at `:122` and untouched by `increase_reservation()` for translated domains (`LEAD X44-0130-01`, XSA-550 unpatched in `r44`/`r43`).
  - `:550` `BUG_ON(split >= 0 && rc)`: `memory_exchange()` returns `0`, `< 0` (broken at `:482`), or `__HYPERVISOR_memory_op` via `hypercall_create_continuation()` (which sets `split = -1`).
  - `:551` `BUG_ON(end_extent < nat.xchg->nr_exchanged)`: `nat.xchg->in.nr_extents == end_extent` and `memory_exchange()` bounds `nr_exchanged <= in.nr_extents` (returning `-EINVAL` at `memory.c:687` if wrapped `end_extent < start_extent`).
  - `:558` `BUG_ON(end_extent & ((1U << order_delta) - 1))`: preserved by `:172`, `:177`, `:198`, and `memory_exchange()` chunking (`i << in_chunk_order`).
  - `:571` `BUG_ON(pfn != nat.xchg->out.extent_start.p[start_extent])`: `.out` slots are initialized from 32-bit `compat_pfn_t` at `:210-216` and untouched by `memory_exchange()` when `paging_mode_translate(d)` is true.
  - `:590, 688, 722, 728` `domain_crash(current->domain)`: crashes only the calling guest domain on unrecoverable copy-out fault during continuation or unreachable switch default.
  - `:624, 636, 642, 646, 721` `ASSERT`/`ASSERT_UNREACHABLE`: compiled out in Qubes release builds (`# CONFIG_DEBUG is not set`); `:721` is immediately followed by `domain_crash(current->domain)`.
- Leads produced: `LEAD X44-0130-01`, `LEAD X44-0130-02`.

## i. Uninitialized data copied to a guest
- Checked `get_reserved_device_memory()` (`:39-48`): `struct compat_reserved_device_memory rdm` has two `uint32_t` fields (`start_pfn`, `nr_pages`), zero padding, both explicitly initialized.
- Checked `XENMEM_reserved_device_memory_map` (`:389, 402-404`) and `XENMEM_get_vnumainfo` (`:363, 486-490, 610-614`): `grdm.map` and `cmp.vnuma` are initialized via `copy_from_guest()` from the guest's own buffer before updating specific fields and copying back, so no uninitialized hypervisor stack bytes are leaked.
- Checked `XENMEM_increase_reservation` (`:122, 514-518`): `nat.rsrv->extent_start.p[start_extent]` reads stale values left in the per-vCPU `COMPAT_ARG_XLAT_VIRT_BASE` pages (zeroed at vCPU creation via `clear_domain_page()` in `create_perdomain_mapping()` at `xen/arch/x86/mm.c:6376`, then populated by prior compat hypercalls of the same vCPU). Any 64-bit value with non-zero upper 32 bits triggers `BUG_ON` at `:516`; any 32-bit stale value is copied to the guest (`LEAD X44-0130-01`).
- Checked `XENMEM_acquire_resource` (`:625-628`, `:664-680`): copies only `nat.mar->nr_frames` (`uint32_t`) or initialized `compat_frame_list[0..done-1]`.
- Leads produced: `LEAD X44-0130-01`.

## j. 32-bit compat translation, PV/HVM/PVH differences, and other vCPUs
- Verified all `XLAT_*` macros in `xen/include/xlat.lst:133-145` and `CHECK_TYPE(domid)` / `CHECK_vmemrange` (`:13-19`): `domid_t` (`uint16_t`), `xen_vmemrange_t` (checked identical), `int` error arrays, and `uint64_t`/`uint8_t` handles in `XENMEM_access_op` match native layout; `xen_pfn_t`/`xen_ulong_t` handles are marshaled through `COMPAT_ARG_XLAT_VIRT_BASE`.
- Checked PV vs HVM/PVH differences:
  - In `XENMEM_increase_reservation`, `compat_memory_op()` assumed PV non-translated semantics where `increase_reservation()` populates `a->extent_list`, breaking translated HVM/PVH domains (`LEAD X44-0130-01`).
  - In `XENMEM_exchange`, `compat_handle_okay()` returns true for HVM/PVH (`paging_mode_external`), allowing `nr_extents = UINT_MAX` to reach the 32-bit `end_extent += start_extent` overflow at `:199` (`LEAD X44-0130-06`).
  - In `XENMEM_access_op`, `compat_memory_op()` translates input `cmp.mao` -> `nat.mao` in `COMPAT_ARG_XLAT_VIRT_BASE` but omits copying `nat.mao->access` back to guest `arg` for `XENMEM_access_op_get_access` (`LEAD X44-0130-08`).
  - In `get_reserved_device_memory()`, `compat/memory.c:27-54` diverged from native `xen/common/memory.c:1227-1254` by missing `if ( !nr ) return 1;` (`LEAD X44-0130-03`).
- Checked concurrent vCPUs mutating guest memory (`arg`, `extent_start`, `idxs`, `gpfns`) across loop iterations: each `do ... while (split > 0)` iteration copies the compat struct into stack-local `cmp` and re-validates bounds before translating into `COMPAT_ARG_XLAT_VIRT_BASE`.
- Leads produced: `LEAD X44-0130-01`, `LEAD X44-0130-03`, `LEAD X44-0130-05`, `LEAD X44-0130-06`, `LEAD X44-0130-07`, `LEAD X44-0130-08`.

## k. XSM checks
- Checked every subop handled by `compat_memory_op()` against `xen/common/memory.c` and `xen/include/xsm/dummy.h` (with `# CONFIG_XSM is not set` in Qubes):
  - `XENMEM_increase_reservation`, `decrease_reservation`, `populate_physmap`: `xsm_memory_adjust_reservation(XSM_TARGET, curr_d, d)` (`memory.c:1592`).
  - `XENMEM_exchange`: `xsm_memory_exchange(XSM_TARGET, d)` (`memory.c:751`); however, `:193` `printk()` runs BEFORE `do_memory_op()` / `xsm_memory_exchange()` (`LEAD X44-0130-02`).
  - `XENMEM_current_reservation`, `maximum_reservation`, `maximum_gpfn`: `xsm_memory_stat_reservation(XSM_TARGET, curr_d, d)` (`memory.c:1664`).
  - `XENMEM_maximum_ram_page`: no XSM check (returns `max_page`, public ABI).
  - `XENMEM_add_to_physmap`, `add_to_physmap_batch`: `xatp_permission_check(d, space)` -> `xsm_add_to_physmap(XSM_TARGET, current->domain, d)` (`memory.c:1270`).
  - `XENMEM_remove_from_physmap`: `xsm_remove_from_physmap(XSM_TARGET, curr_d, d)` (`memory.c:1787`).
  - `XENMEM_access_op`: `xsm_mem_access(XSM_DM_PRIV, d)` (`mem_access.c:50`).
  - `XENMEM_get_vnumainfo`: `xsm_get_vnumainfo(XSM_TARGET, d)` (`memory.c:1871`).
  - `XENMEM_acquire_resource`: `xsm_domain_resource_map(XSM_DM_PRIV, d)` (`memory.c:1437`).
  - `XENMEM_reserved_device_memory_map` (`compat/memory.c:382-407`, `memory.c:1995-2020`): **NO XSM or privilege check** despite being a tools-only interface (`#if defined(__XEN__) || defined(__XEN_TOOLS__)` in `public/memory.h:585-614`) (`LEAD X44-0130-04`).
  - `default` -> `compat_arch_memory_op()`: checked `xen/arch/x86/x86_64/compat/mm.c:12-175` (defers to `arch_memory_op` or guards PV32 ops with `!opt_pv32`).
- Leads produced: `LEAD X44-0130-02`, `LEAD X44-0130-04`.

## l. Chunk's own XSA history (`xsa-history.tsv`)
- `xsa-history.tsv` lists four XSAs for `xen/common/compat/memory.c`:
  - **XSA-29 (`d28573565f35`, CVE-2012-5513):** added `compat_handle_okay()` checks to `XENMEM_exchange` (`:181-185`). Verified `compat_handle_okay()` is present before every `__copy_{from,to}_compat_offset` in `compat/memory.c` (`:107, 181, 183, 282-284, 390, 460`).
  - **XSA-111 (`0ad715304b04`, CVE-2014-8866) + XSA-454 (`6a98383b08`, `9926e692c4`, CVE-2023-46842):** limited `hypercall_xlat_continuation()` to actual arguments (`nr = 2` at `:496`), replaced `BUG_ON` in `hypercall_xlat_continuation()` with `domain_crash`, and added `hvm_sanitize_regs_fields()` in `vmx_vmexit_handler()` (`vmx.c:4191`) and `svm_vmexit_handler()` (`svm.c:2516`) to zero upper 32 bits of GPRs on non-64-bit VM exits. Verified that this prevents non-preempted HVM/PVH callers from spoofing `regs->rcx == COMPAT_ARG_XLAT_VIRT_BASE` to trigger `:498`.
  - **XSA-276 (`7c7f7e8fba01`):** removed `XENMEM_rsrc_acq_caller_owned` flag in `XENMEM_acquire_resource`. Verified `compat/memory.c:410-476, 617-725` no longer references that flag and passes `cmp.mar.pad` through `XLAT_mem_acquire_resource()` to `acquire_resource()` (`memory.c:1417` checks `pad == 0`).
  - **XSA-550 (`5bbc5247c3fb`, CVE-2026-142567):** upstream fix for `XENMEM_increase_reservation` stale xlat buffer hitting `BUG_ON` at `:516` (`compat/memory: Skip copy-out for translated guests in XENMEM_increase_reservation`). Verified **NOT YET APPLIED** in `r44` (`4.22.0-1`), `r43` (`4.19.6-9`), or `/srv/qubes-lab/repos/xen` (`119f9b8f47`); also reviewed upstream `xsa550.patch` (`!translated` guard) and confirmed that once applied, `populate_physmap` and `exchange` initialize all `.extent_start` slots from 32-bit `compat_pfn_t`, so the same stale-xlat `BUG_ON` pattern does not remain in those sibling ops (`LEAD X44-0130-01`).
- Leads produced: `LEAD X44-0130-01`.
