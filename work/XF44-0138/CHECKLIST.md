# Chunk X44-0138 Bug-Class Checklist

Scope covered: `xen/arch/x86/hvm/dm.c:1-705` (10 functions) and `xen/arch/x86/hvm/ioreq.c:1-336` (21 functions) in tree `r44`.

## Check of `scope.tsv` reachability note

`scope.tsv` lists both files with: `ioreq servers and dm_op: the stub domain of an HVM qube drives them for its target (XSM_DM_PRIV); emulation requests carry guest-controlled data`.

Comparison against the `r44` code:
- In `xen/arch/x86/hvm/dm.c`, `compat_dm_op` (`dm.c:657-695`, as well as `do_dm_op` in `xen/common/dm.c:22-48`) is entered by any 32-bit HVM caller (or 64-bit caller for `do_dm_op`) before `dm_op()` enforces `rcu_lock_remote_domain_by_id(op_args->domid, &d)`, `is_hvm_domain(d)`, and `xsm_dm_op(XSM_DM_PRIV, d)` at `dm.c:355-365`. Under Qubes' `# CONFIG_XSM is not set` dummy policy (`xen/include/xsm/dummy.h:93-100`) and `# CONFIG_PV32 is not set`, only `dom0` or the PV64 stub domain whose `current->domain->target == d` reaches `dm.c:367-629` and the static helpers in `dm.c` (and the PV64 stub domain uses `do_dm_op`, not `compat_dm_op`).
- In `xen/arch/x86/hvm/ioreq.c`, not only the stub domain reaches the file: an HVM qube directly triggers `arch_ioreq_complete_mmio` (`ioreq.c:28`), `arch_vcpu_ioreq_completion` (`ioreq.c:34`), `arch_ioreq_server_get_type_addr` (`ioreq.c:265`), and `hvm_access_cf8` (`ioreq.c:311`) via its own MMIO and PIO traps. In addition, a PVH qube (Qubes' default for AppVMs, which satisfies `is_hvm_domain(d)` in Xen) has port `0xcf8` registered by `arch_ioreq_domain_init` (`ioreq.c:325`), so a PVH qube directly triggers `hvm_access_cf8` on 32-bit writes to port `0xcf8` and `arch_ioreq_server_destroy_all` (`ioreq.c:260`) on teardown. Conversely, `arch_ioreq_domain_init` (`ioreq.c:323`) is only called during domain creation (`boot` or `XEN_DOMCTL_createdomain` under `XSM_PRIV`).

## Bug-class passes

### a. Sizes, counts and indices from a guest: overflow, truncation, signedness, off-by-one, missing upper bound
- Checked `_raw_copy_from_guest_buf_offset` (`xen/arch/x86/hvm/dm.c:22-41`): `buf_idx >= args->nr_bufs` check at line 30; unsigned wraparound check `(offset_bytes + dst_bytes) < offset_bytes` and upper bound `(offset_bytes + dst_bytes) > buf_bytes` at lines 35-36.
- Checked `track_dirty_vram` (`xen/arch/x86/hvm/dm.c:47-66`): `nr_frames > (GB(1) >> PAGE_SHIFT)` at line 51; `DIV_ROUND_UP(nr_frames, BITS_PER_BYTE) > buf->size` at line 60; absence of wraparound or `domain_get_maximum_gpfn(d)` check on `first_pfn + nr_frames` before `hap_track_dirty_vram` (`xen/arch/x86/mm/hap/hap.c:88,110,127,148`) and `p2m_log_dirty_range` (`xen/arch/x86/mm/p2m.c:2211`).
- Checked `set_pci_intx_level` (`xen/arch/x86/hvm/dm.c:68-88`) and `set_isa_irq_level` (`dm.c:90-109`): `domain`, `bus`, `device <= 0x1f`, `intx <= 3`, `isa_irq < NR_ISA_IRQS`, and `level` in `{0, 1}`.
- Checked `modified_memory` (`xen/arch/x86/hvm/dm.c:111-204`): `buf[1].size / sizeof(extent) < *rem_extents` at lines 127-129; `(*rem_extents - 1) * sizeof(extent)` byte offset at line 139; `end_pfn <= extent.first_pfn || end_pfn > domain_get_maximum_gpfn(d)` at lines 145-149 (note `end_pfn` is exclusive, so `end_pfn > max_gpfn` conservatively rejects `max_gpfn` itself); `*pfns_done >= extent.nr` at line 151.
- Checked `set_mem_type` (`xen/arch/x86/hvm/dm.c:218-300`): `last_pfn = data->first_pfn + data->nr - 1` with `(data->first_pfn > last_pfn) || (last_pfn > domain_get_maximum_gpfn(d))` at lines 221, 235-237 (rejects `data->nr == 0` as well as wraparound); `data->mem_type >= ARRAY_SIZE(memtype)` and `HVMMEM_unused` check at lines 239-241.
- Checked `inject_event` (`xen/arch/x86/hvm/dm.c:302-323`): `data->vcpuid >= d->max_vcpus` at line 307; unvalidated `data->type`, `data->vector`, `data->insn_len`, and `data->error_code` at lines 315-320.
- Checked `dm_op` (`xen/arch/x86/hvm/dm.c:325-634`): `op_args->buf[0].size < offset` (`dm.c:370`), `op.op >= ARRAY_SIZE(op_size)` (`dm.c:376`, with `op.op == 0` and `op.op == 19` having `op_size == 0` and reaching `-EOPNOTSUPP` at `xen/common/ioreq.c:1436`), `op_args->buf[0].size < offset + op_size[op.op]` (`dm.c:384`), `XEN_DMOP_track_dirty_vram` `nr_bufs < 2` (`dm.c:456`), `XEN_DMOP_modified_memory` `nr_bufs != 2` (`dm.c:497`), and `XEN_DMOP_relocate_memory` narrowing 32-bit `uint32_t data->size` into 16-bit `uint16_t xatp.size` (`dm.c:564`).
- Checked `compat_dm_op` (`xen/arch/x86/hvm/dm.c:657-695`): `!nr_bufs` and `nr_bufs > ARRAY_SIZE(args.buf)` at lines 664-668.
- Checked `hvm_alloc_legacy_ioreq_gfn`, `hvm_alloc_ioreq_gfn`, `hvm_free_legacy_ioreq_gfn`, and `hvm_free_ioreq_gfn` (`xen/arch/x86/hvm/ioreq.c:58-122`): bit indices against `sizeof(...)*8` (`64` bits) and write-once `HVM_PARAM_IOREQ_SERVER_PFN` initialization in `tools/libs/guest/xg_dom_x86.c:707` and `xen/arch/x86/hvm/hvm.c:4198-4203`.
- Checked `arch_ioreq_server_get_type_addr` (`xen/arch/x86/hvm/ioreq.c:265-309`) and `hvm_access_cf8` (`ioreq.c:311-321`): `(p->addr & ~3) == 0xcfc` check at `ioreq.c:276` without checking `(p->addr & 3) + p->size <= 4` or `p->size` alignment against `reg`; `bytes == 4` check with `hvm_portio_accept` `[0xcf8, 0xcfc)` range at `ioreq.c:316` and `intercept.c:74`.
- Leads produced: `X44-0138-01`, `X44-0138-05`, `X44-0138-07`, `X44-0138-11`.

### b. Guest-controlled array indices without `array_index_nospec()` or `evaluate_nospec()`
- Checked `_raw_copy_from_guest_buf_offset` (`xen/arch/x86/hvm/dm.c:30-39`): `buf_idx` is constant `1` (`EXTENTS_BUFFER`), and `args->nr_bufs` is clamped with `array_index_nospec` in `do_dm_op` (`xen/common/dm.c:36`) and `compat_dm_op` (`dm.c:671`).
- Checked `set_mem_type` (`xen/arch/x86/hvm/dm.c:243`): uses `array_access_nospec(memtype, data->mem_type)`.
- Checked `inject_event` (`xen/arch/x86/hvm/dm.c:307`): indexes `d->vcpu[data->vcpuid]` directly with guest-controlled `data->vcpuid` instead of `domain_vcpu(d, data->vcpuid)` (`xen/include/xen/sched.h:1091-1097`) or `array_index_nospec`.
- Checked `dm_op` (`xen/arch/x86/hvm/dm.c:382`): uses `op.op = array_index_nospec(op.op, ARRAY_SIZE(op_size))`.
- Checked `compat_dm_op` (`xen/arch/x86/hvm/dm.c:671`): uses `args.nr_bufs = array_index_nospec(nr_bufs, ARRAY_SIZE(args.buf) + 1)`.
- Checked `xen/arch/x86/hvm/ioreq.c:58-122`: `params[i]` is indexed only by `i` in `HVM_PARAM_IOREQ_PFN..HVM_PARAM_BUFIOREQ_PFN` (`5..6`).
- Leads produced: `X44-0138-04`.

### c. Guest memory read twice (double fetch), unchecked handles, `copy_from_guest` / `copy_to_guest`
- Checked `_raw_copy_from_guest_buf_offset` (`xen/arch/x86/hvm/dm.c:39-40`) and `modified_memory` (`dm.c:138-140`): copies each `xen_dm_op_modified_memory_extent` once per batch/extent into stack local `extent` via `copy_from_guest_offset` before validating `extent.pad`, `extent.first_pfn`, and `extent.nr`.
- Checked `track_dirty_vram` (`xen/arch/x86/hvm/dm.c:63-65`): passes `buf->h` to `hap_track_dirty_vram` / `shadow_track_dirty_vram`, which use `copy_to_guest`.
- Checked `dm_op` (`xen/arch/x86/hvm/dm.c:373-389, 625-628`): copies `[0, offset)` (`op.op` and `op.pad`) once at line 373, then copies disjoint `[offset, offset + op_size[op.op])` (`op.u`) once at lines 387-388 into local `struct xen_dm_op op`, and writes back via `copy_to_guest_offset` at lines 626-627; no `__copy_*` calls on unchecked handles.
- Checked `compat_dm_op` (`xen/arch/x86/hvm/dm.c:677`): copies each `compat_dm_op_buf` once into stack `cmp` via `copy_from_guest_offset`.
- Checked `arch_ioreq_server_get_type_addr` (`xen/arch/x86/hvm/ioreq.c:270`): reads shared `d->arch.hvm.pci_cf8` once into local `cf8`.
- Leads produced: `none`.

### d. Locking: missing lock, wrong order, lock dropped while state reused, RCU, teardown races, use after free
- Checked `track_dirty_vram` (`xen/arch/x86/hvm/dm.c:54-65`): reads `d->is_dying` without holding `paging_lock(d)` before `hap_track_dirty_vram` calls `vzalloc(size)` (`hap.c:68`) and then acquires `paging_lock(d)` (`hap.c:72`) to allocate `d->arch.hvm.dirty_vram.hap`, racing concurrent `domain_kill` -> `hap_teardown` (`hap.c:624-641`).
- Checked `set_mem_type` (`xen/arch/x86/hvm/dm.c:253-276`): `p2m_get_ioreq_server(d, &flags)` acquires and drops `p2m->ioreq.lock` (`xen/arch/x86/mm/p2m.c:230-235`) before the loop calls `p2m_change_type_one(d, pfn, ot, p2m_ioreq_server)` under `gfn_lock` at `dm.c:275`, racing concurrent `p2m_set_ioreq_server(d, 0, s)` unmap on multi-vCPU emulators.
- Checked `inject_event` (`xen/arch/x86/hvm/dm.c:310-321`): uses `cmpxchg(&v->arch.hvm.inject_event.vector, HVM_EVENT_VECTOR_UNSET, HVM_EVENT_VECTOR_UPDATING)` and `smp_wmb()` before publishing `data->vector`, matching `smp_rmb()` in `hvm_do_resume` (`xen/arch/x86/hvm/hvm.c:540-548`).
- Checked `dm_op` (`xen/arch/x86/hvm/dm.c:355, 631`): holds RCU domain lock across the entire operation.
- Checked `xen/arch/x86/hvm/ioreq.c:58-263`: `d->ioreq_server.lock` and `s->lock` ordering against `p2m_lock` (`arch_ioreq_server_map_mem_type_completed` runs after `d->ioreq_server.lock` is released at `xen/common/ioreq.c:981-984`), and lifecycle ordering between `arch_ioreq_server_enable` (`ioreq.c:226`), `hvm_map_ioreq_gfn` (`ioreq.c:138`), `XENMEM_decrease_reservation`, and `hvm_add_ioreq_gfn` (`ioreq.c:187`).
- Leads produced: `X44-0138-02`, `X44-0138-03`, `X44-0138-08`.

### e. Reference counts: `get_page`/`put_page`, `get_domain`/`put_domain`, RCU domain locks, P2M entry counts
- Checked `modified_memory` (`xen/arch/x86/hvm/dm.c:175-185`): `get_page_from_gfn(d, pfn, NULL, P2M_UNSHARE)` paired with `put_page(page)`.
- Checked `set_mem_type` (`xen/arch/x86/hvm/dm.c:262-278`): `get_gfn_unshare(d, pfn, &ot)` paired with `put_gfn(d, pfn)` on both line 265 and line 277.
- Checked `dm_op` (`xen/arch/x86/hvm/dm.c:355-631`): `rcu_lock_remote_domain_by_id` paired with `rcu_unlock_domain(d)` at `out:`.
- Checked `hvm_map_ioreq_gfn`, `hvm_unmap_ioreq_gfn`, `hvm_remove_ioreq_gfn`, and `hvm_add_ioreq_gfn` (`xen/arch/x86/hvm/ioreq.c:124-203`): `prepare_ring_for_helper` / `destroy_ring_for_helper` (`xen/common/memory.c:2055-2066, 2124-2155`), and `hvm_add_ioreq_gfn` calling `p2m_add_page` without checking `(iorp->page->count_info & PGC_allocated)` after `XENMEM_decrease_reservation` cleared `PGC_allocated`.
- Checked `arch_ioreq_server_destroy` (`xen/arch/x86/hvm/ioreq.c:239-242`): clears `p2m->ioreq.server` while leaving `p2m->ioreq.entry_count` non-zero.
- Leads produced: `X44-0138-08`, `X44-0138-09`.

### f. Error paths that leave state half-updated
- Checked `modified_memory` (`xen/arch/x86/hvm/dm.c:132-201, 503-505`): `const_op = !rc` writes back remaining `nr_extents` (`index + 1` of failing extent) and `opaque` on non-zero `rc`, matching `xen/include/public/hvm/dm_op.h:242-245`.
- Checked `dm_op` `XEN_DMOP_relocate_memory` (`xen/arch/x86/hvm/dm.c:559-592`): updates `xatp.idx`, `xatp.gpfn`, and `data->size` across multi-batch continuations (`dm.c:577-590`).
- Checked `hvm_map_ioreq_gfn` (`xen/arch/x86/hvm/ioreq.c:165-170`) and `arch_ioreq_server_map_pages` (`ioreq.c:209-216`): rollback via `hvm_unmap_ioreq_gfn` on failure.
- Checked `arch_ioreq_server_disable` (`xen/arch/x86/hvm/ioreq.c:232-236`): ignores `hvm_add_ioreq_gfn` return code (target domain `d` is crashed by `p2m_add_page` on special P2M conflict or later `p2m_remove_page` mismatch).
- Checked `arch_ioreq_server_destroy` (`xen/arch/x86/hvm/ioreq.c:239-242`): nulls `p2m->ioreq.server` without marking `p2m_ioreq_server` entries for `recalc` or resetting them to `p2m_ram_rw`.
- Leads produced: `X44-0138-07`, `X44-0138-09`.

### g. Hypercall continuations and preemption
- Checked `track_dirty_vram` (`xen/arch/x86/hvm/dm.c:51, 63-65`): permits `nr_frames` up to `262144` (`GB(1) >> PAGE_SHIFT`), which `hap_track_dirty_vram` passes to `p2m_log_dirty_range` (`xen/arch/x86/mm/p2m.c:2209-2215`) to iterate `262144` `p2m_change_type_one` calls under `p2m_lock(p2m)` without any preemption check.
- Checked `modified_memory` (`xen/arch/x86/hvm/dm.c:118-200`): checks `hypercall_preempt_check()` every `0x100` PFNs and monotonically decreases `(*rem_extents, extent.nr - *pfns_done)`.
- Checked `set_mem_type` (`xen/arch/x86/hvm/dm.c:257-297`): checks `hypercall_preempt_check()` every `256` PFNs and advances `data->first_pfn` while decrementing `data->nr`.
- Checked `dm_op` `XEN_DMOP_map_mem_type_to_ioreq_server` (`xen/arch/x86/hvm/dm.c:397-445`): uses guest-writable `data->opaque` as `first_gfn` and skips `ioreq_server_map_mem_type` whenever `first_gfn != 0` (`dm.c:409-413`), then processes 256 GFNs per iteration up to `p2m->max_mapped_pfn`.
- Checked `dm_op` `XEN_DMOP_relocate_memory` (`xen/arch/x86/hvm/dm.c:559-592`): 16-bit truncation of `data->size` (`0x10000 -> 0` silent early exit) and double-addition of `rc` to `xatp.idx` / `xatp.gpfn` at lines 580-581 when `xenmem_add_to_physmap` returns `0` after processing a 65535-GFN sub-batch.
- Checked `do_dm_op` (`xen/common/dm.c:43-45`) and `compat_dm_op` (`xen/arch/x86/hvm/dm.c:690-692`): `hypercall_create_continuation(__HYPERVISOR_dm_op, "iih", domid, nr_bufs, bufs)`.
- Leads produced: `X44-0138-01`, `X44-0138-06`, `X44-0138-07`.

### h. Checks that exist only as `ASSERT()`, and guest-reachable `BUG()`, `BUG_ON()`, `domain_crash()` or `panic()` paths
- Checked `inject_event` (`xen/arch/x86/hvm/dm.c:302-323`): stores unvalidated `type`, `vector`, `error_code`, and `insn_len`, reaching `ASSERT(event->error_code != X86_EVENT_NO_EC)` and `ASSERT(event->error_code == X86_EVENT_NO_EC)` in `hvm_inject_event` (`xen/arch/x86/hvm/hvm.c:1776,1778`), `ASSERT(error_code == (uint16_t)error_code)` in `__vmx_inject_exception` (`xen/arch/x86/hvm/vmx/vmx.c:2012`) and `svm_inject_event` (`xen/arch/x86/hvm/svm/svm.c:1352`), and `ASSERT(_event.type == X86_ET_HW_EXC)` in `vmx_inject_event` (`vmx.c:2108`) and `svm_inject_event` (`svm.c:1272`), as well as `vmx_vmentry_failure` -> `vmcs_dump_vcpu` + `domain_crash` in release builds (`vmcs.c:1836-1850`).
- Checked `arch_vcpu_ioreq_completion` (`xen/arch/x86/hvm/ioreq.c:50`): `ASSERT_UNREACHABLE()` only on hypervisor-internal `vio->completion` enum.
- Checked `hvm_free_ioreq_gfn` (`xen/arch/x86/hvm/ioreq.c:115, 119`): `ASSERT(!gfn_eq(gfn, INVALID_GFN))` and `ASSERT(i < sizeof(d->arch.hvm.ioreq_gfn.mask) * 8)` on hypervisor-allocated `iorp->gfn`.
- Checked `hvm_remove_ioreq_gfn` (`xen/arch/x86/hvm/ioreq.c:182-183`): `domain_crash(d)` crashes only target HVM domain `d`.
- Checked `arch_ioreq_server_map_mem_type` (`xen/arch/x86/hvm/ioreq.c:245-250`): allows `p2m->ioreq.server` to point to an ioreq server whose `s->ioreq.va` is `NULL`, reaching `ASSERT(p != NULL)` in `get_ioreq` (`xen/common/ioreq.c:101`) in debug builds and a Ring-0 NULL pointer dereference at `p->state` (`xen/common/ioreq.c:1277`) in release builds.
- Leads produced: `X44-0138-05`, `X44-0138-10`.

### i. Data copied to a guest that wasn't fully initialised (padding, partial structures)
- Checked `dm_op` (`xen/arch/x86/hvm/dm.c:373, 387-388, 625-628`): before dispatching any subop, line 387 copies `op_size[op.op]` bytes from guest `op_args->buf[0].h` into `op.u`; when `!const_op`, line 626 copies the same `op_size[op.op]` bytes from `op.u` back to `op_args->buf[0].h`, so any internal padding bytes in `op.u` sub-structures hold the caller's own input bytes rather than uninitialised Xen stack bytes.
- Checked `track_dirty_vram` -> `hap_track_dirty_vram` (`xen/arch/x86/mm/hap/hap.c:68, 133`): `dirty_bitmap` is zero-allocated via `vzalloc(size)` before `copy_to_guest`.
- Leads produced: `none`.

### j. 32-bit compat translation; differences between PV, HVM and PVH paths; state of other vCPUs
- Checked `CHECK_dm_op_*` macros (`xen/arch/x86/hvm/dm.c:636-655`) and `compat_dm_op` (`dm.c:657-695`): `XLAT_dm_op_buf` translates `compat_dm_op_buf` (`uint32_t h`, `uint32_t size`) into `xen_dm_op_buf`, and all `xen_dm_op` union members use fixed-width `uint64_aligned_t` layouts verified at compile time.
- Checked HVM vs PVH handling: `dm_op` checks `is_hvm_domain(d)` (`dm.c:360`), which in Xen holds for both HVM and PVH domains, but under Qubes defaults PVH domains have no stub domain (`src->target` is unset), so only `dom0` has `XSM_DM_PRIV` over a PVH domain; in `ioreq.c`, `arch_ioreq_domain_init` (`ioreq.c:325`) registers `hvm_access_cf8` on port `0xcf8` for both HVM and PVH domains.
- Checked cross-vCPU state: `inject_event` (`dm.c:310-320`) uses `cmpxchg` + `smp_wmb()` on `v->arch.hvm.inject_event.vector`; `hvm_access_cf8` (`ioreq.c:317`) and `arch_ioreq_server_get_type_addr` (`ioreq.c:270`) access 32-bit `d->arch.hvm.pci_cf8` with a single load in `arch_ioreq_server_get_type_addr`.
- Leads produced: `none`.

### k. XSM: privileged operations reached by a stub domain or driver domain without the right `xsm_*` check
- Checked `dm_op` (`xen/arch/x86/hvm/dm.c:355-365`): calls `rcu_lock_remote_domain_by_id(op_args->domid, &d)` (blocking `d == current->domain`), `is_hvm_domain(d)`, and `xsm_dm_op(XSM_DM_PRIV, d)`. Under Qubes' `# CONFIG_XSM is not set` (`xen/include/xsm/dummy.h:93-100`), `XSM_DM_PRIV` permits only `is_control_domain(src)` (`dom0`) or `src->target == d` (the HVM domain's paired stub domain; a driver domain such as `sys-net` or `sys-usb` has `target == NULL` and is rejected with `-EPERM`).
- Checked per-server ownership checks in `dm_op` callees: `ioreq_server_map_mem_type` (`xen/common/ioreq.c:975`), `ioreq_server_destroy` (`xen/common/ioreq.c:716`), `ioreq_server_get_info` (`xen/common/ioreq.c:761`), and `ioreq_server_set_state` (`xen/common/ioreq.c:1004`) check `s->emulator == current->domain`, except `XEN_DMOP_map_mem_type_to_ioreq_server` at `dm.c:409-413` bypasses `ioreq_server_map_mem_type` when caller-supplied `data->opaque != 0`.
- Leads produced: `X44-0138-06`.

### l. The chunk's own XSA history (`xsa-history.tsv`)
- Checked `XSA-506` (`aef948a300da` on `xen/arch/x86/hvm/dm.c` and `xen/common/dm.c`, missing `nr_bufs` checks before reading `buf[0]` / `buf[1]`): `do_dm_op` (`xen/common/dm.c:29`) and `compat_dm_op` (`dm.c:664`) reject `nr_bufs == 0`; `XEN_DMOP_track_dirty_vram` (`dm.c:456`) checks `op_args->nr_bufs < 2`; `XEN_DMOP_modified_memory` (`dm.c:497`) checks `op_args->nr_bufs != 2`; `_raw_copy_from_guest_buf_offset` (`dm.c:30`) checks `buf_idx >= args->nr_bufs`; no other subop in `dm.c` or `ioreq_server_dm_op` reads `buf[1]`.
- Checked `XSA-222` (`a0cce6048d01` on `xen/arch/x86/hvm/ioreq.c`, unchecked `p2m_remove_page` return): `hvm_remove_ioreq_gfn` (`ioreq.c:182-183`) checks `p2m_remove_page` and crashes `d` on error; checked the symmetric `hvm_add_ioreq_gfn` (`ioreq.c:187-203`) and `arch_ioreq_server_disable` (`ioreq.c:232-236`), where `hvm_add_ioreq_gfn` re-inserts `iorp->page` without verifying prior P2M removal or `PGC_allocated`.
- Checked `XSA-238` (`d59e55b018cf` on `xen/arch/x86/hvm/ioreq.c`, invalid IO range bounds): range registration moved to `xen/common/ioreq.c`; checked range decoding in `arch_ioreq_server_get_type_addr` (`ioreq.c:275-286`), finding missing PIO size/window bounds on `0xcfc..0xcff`.
- Checked `XSA-262` (`92938e5d1496` on `xen/arch/x86/hvm/ioreq.c`, double read of shared `p->state`): `wait_for_io` moved to `xen/common/ioreq.c`; verified `d->arch.hvm.pci_cf8` is read once into local `cf8` in `arch_ioreq_server_get_type_addr` (`ioreq.c:270`).
- Checked `XSA-276` (`f6b6ae78679b` on `xen/arch/x86/hvm/ioreq.c`, ioreq page refcount vs `XENMEM_decrease_reservation`): `XSA-276` fixed `XENMEM_acquire_resource` pages (`ioreq_server_alloc_mfn`), while the legacy/guest-GFN path (`hvm_map_ioreq_gfn` / `hvm_add_ioreq_gfn` in `ioreq.c:138-203`) still allows `XENMEM_decrease_reservation` on an enabled server followed by P2M re-insertion of the unallocated frame on disable/destroy.
- Leads produced: `X44-0138-08`, `X44-0138-11`.
