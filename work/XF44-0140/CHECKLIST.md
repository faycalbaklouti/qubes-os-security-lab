# Bug-Class Checklist: X44-0140 (`xen/common/ioreq.c:1-1452`, tree `r44`)

## Scope and `scope.tsv` Verification

`scope.tsv` classifies `xen/common/ioreq.c` as class `G` with note:
`ioreq servers and dm_op: the stub domain of an HVM qube drives them for its target (XSM_DM_PRIV); emulation requests carry guest-controlled data`.

Code check against Qubes OS defaults (x86_64, `CONFIG_IOREQ_SERVER=y`, `CONFIG_HVM=y`, `CONFIG_PV=y`, `# CONFIG_PV32 is not set`, `# CONFIG_SHADOW_PAGING is not set`, `# CONFIG_XSM is not set`, `# CONFIG_DEBUG is not set`, PV64 Linux stubdomains for HVM qubes including `sys-net` and `sys-usb`, PVH AppVMs without stubdomains):
- Class `G` is accurate.
- Two corrections/additions to the `scope.tsv` note:
  1. Missing entry point: stubdomains reach `xen/common/ioreq.c` not only through `HYPERVISOR_dm_op` (`ioreq_server_dm_op` at `ioreq.c:1339` and `ioreq_server_map_mem_type` at `ioreq.c:954` via `xen/arch/x86/hvm/dm.c:410,621`), but also through `HYPERVISOR_memory_op(XENMEM_acquire_resource)` -> `acquire_resource()` -> `acquire_ioreq_server()` -> `ioreq_server_get_frame()` (`xen/common/memory.c:1335,1437`, `ioreq.c:791`), which also uses `XSM_DM_PRIV` (`xsm_domain_resource_map`) and passes `arch_acquire_resource_check(currd)` because `is_pv_domain(currd)` is true for PV64 stubdomains.
  2. Two of the 42 compiled functions (`built=yes`, non-static) are `unreachable` on Qubes x86_64: `domain_has_ioreq_server()` (`111-120`, only called in `xen/arch/arm/*` and `xen/arch/riscv/*`) and `is_ioreq_server_page()` (`326-346`, only called in `xen/arch/x86/mm/shadow/common.c:1516,1522` while `CONFIG_SHADOW_PAGING` is disabled).
  3. PVH qubes have no stubdomain and zero ioreq servers, so `FOR_EACH_IOREQ_SERVER` is empty for them; HVM qubes and their PV64 stubdomains (including HVM driver domains `sys-net` and `sys-usb`) exercise all active paths.

---

## Bug-Class Audit (`a` through `l`)

### a. Sizes, counts, and indices from a guest
- Checked `get_ioreq_server()` (`73-80`): `id` (`ioservid_t`, `uint16_t` `0..65535`) is bounds-checked via `if ( id >= MAX_NR_IOREQ_SERVERS ) return NULL;` (`MAX_NR_IOREQ_SERVERS = 8`). In `acquire_ioreq_server()` (`xen/common/memory.c:1328`), `id != (unsigned int)ioservid` prevents 32-to-16-bit truncation.
- Checked `ioreq_server_create()` (`643-655`): `bufioreq_handling` comes from `uint8_t data->handle_bufioreq` (`0..255`), so zero-extension to `int` is never negative; `bufioreq_handling > HVM_IOREQSRV_BUFIOREQ_ATOMIC` (2) rejects invalid values (`653`).
- Checked `ioreq_server_map_io_range()` (`842-892`) and `ioreq_server_unmap_io_range()` (`894-944`): `start > end` returns `-EINVAL` (`850, 902`); `type` (`uint32_t`) is validated by `switch` to `0..2` (`< NR_IO_RANGE_TYPES = 3`); `rangeset_limit(s->range[i], MAX_NR_IO_RANGES)` (`528`) bounds allocations to 256 ranges per type per server. Checked `end == ~0ULL` boundary in `rangeset_add_range()` / `rangeset_remove_range()` (`xen/common/rangeset.c:115-250`): no wraparound or corruption occurs when `rangeset_overlaps_range()` / `rangeset_contains_range()` gate them.
- Checked `ioreq_server_map_mem_type()` (`954-965`): rejects `type != HVMMEM_ioreq_server` and `flags & ~XEN_DMOP_IOREQ_MEM_ACCESS_WRITE`.
- Checked `ioreq_server_get_frame()` (`791-835`): `idx` validated via `switch` to `0` (guarded by `HANDLE_BUFIOREQ(s)`) and `1`, else `-EINVAL`.
- Checked `get_ioreq()` (`96-104`): `v->vcpu_id < d->max_vcpus <= HVM_MAX_VCPUS` (128, `xen/arch/x86/domain.c:608`). `128 * sizeof(ioreq_t) = 128 * 32 = 4096 = PAGE_SIZE`, so indexing `p->vcpu_ioreq[v->vcpu_id]` stays within one 4 KiB page whenever `p != NULL`.
- Checked `ioreq_server_select()` (`1100-1154`): PIO `addr` is 16-bit and `size` is 1/2/4 (`start + p->size - 1` cannot overflow); MMIO `p->count` is page-clamped in `hvmemul_do_io()` (`xen/arch/x86/hvm/emulate.c:283-293`), `p->size` is 1/2/4/8, and x86 GPA width <= 52 bits, so `ioreq_mmio_first_byte(p) <= ioreq_mmio_last_byte(p)` holds without underflow or overflow.
- Checked `ioreq_send_buffered()` (`1156-1247`): rejects `p->addr > 0xfffffUL`, `p->data_is_ptr`, `p->count != 1`, and `p->size` outside `{1, 2, 4, 8}` (`1185-1206`). Ring indexing uses unsigned `uint32_t` modulo `IOREQ_BUFFER_SLOT_NUM` (511) at `1218, 1223`, always within `[0, 510]`.
- Checked `ioreq_server_dm_op()` (`1339-1442`): all `pad` fields (`1353, 1388, 1402, 1416, 1429`) and `data->flags & ~XEN_DMOP_no_gfns` (`1370`) are checked.
- Result: No architectural integer overflow, truncation, signedness, or bounds-check bug found.

### b. Guest-controlled array indices without `array_index_nospec()` or `evaluate_nospec()`
- Checked every array dereference in `xen/common/ioreq.c`:
  - `get_ioreq_server()` (`76-79`): `d->ioreq_server.server[id]` is indexed with stubdom-controlled `uint16_t id` after `if ( id >= MAX_NR_IOREQ_SERVERS )` **without** `array_index_nospec(id, MAX_NR_IOREQ_SERVERS)`. Every caller immediately dereferences `s->emulator` (`716, 761, 808, 862, 914, 975, 1004`).
  - `ioreq_server_map_io_range()` (`865-876`) and `ioreq_server_unmap_io_range()` (`917-928`): `switch ( type )` indexes `s->range[type]` with stubdom-controlled `uint32_t type` **without** `array_index_nospec(type, NR_IO_RANGE_TYPES)` before dereferencing `r->lock` inside `rangeset_overlaps_range()` / `rangeset_contains_range()`.
  - By comparison, `xen/arch/x86/hvm/dm.c:382,671` applies `array_index_nospec()` to guest-controlled fields of the exact same `HYPERVISOR_dm_op` hypercall.
- Result: **Finding -> LEAD X44-0140-05** (duplicate of tracker `UARCH-01`).

### c. Guest memory read twice (double fetch) and guest handles
- `xen/common/ioreq.c` does not directly invoke `copy_from_guest` / `copy_to_guest`; caller `dm_op()` (`xen/arch/x86/hvm/dm.c:373,387,626`) and `acquire_resource()` (`xen/common/memory.c:1414,1497,1505`) copy into kernel stack structs safely.
- Shared stubdom-writable pages:
  - `wait_for_io()` (`154-209`): reads `p->state` once per iteration with `smp_rmb()` (`157, 160, 187-188`). Line `180-181` writes `p->state = STATE_IOREQ_NONE` before reading `data = p->data`; a racing emulator can only alter the I/O response returned to its own target HVM.
  - `ioreq_send()` (`1277-1293`): reads `p->state` and `p->vp_eport` from shared page before writing `*p = *proto_p`; concurrent emulator mutation only affects its own target HVM.
  - `ioreq_send_buffered()` (`1210-1241`): re-reads `pg->ptrs.write_pointer` and `pg->ptrs.read_pointer` across lines `1210, 1218, 1223, 1228, 1233, 1235`. Because all slot accesses use unsigned `uint32_t % 511` and the canonicalization loop is capped at `qw++ < 511`, concurrent stubdom writes cannot go out of bounds or loop forever.
- Internal pointer double-fetch:
  - Because `ioreq_server_get_info()` (`764-769`) does not pause `d` or reject `s->enabled == true`, a concurrent rollback in `hvm_unmap_ioreq_gfn()` sets `s->ioreq.va = NULL` while running target vCPUs read `s->ioreq.va` unlocked (even with upstream commit `fefe9682f9`, `ioreq_send()` reads `s->ioreq.va` to check non-NULL and `get_ioreq()` re-reads `s->ioreq.va` a second time).
- Result: **Finding -> LEAD X44-0140-02**.

### d. Locking, lock ordering, RCU, races with vCPU/domain teardown, UAF
- Checked `ioreq_server_get_info()` (`744-789`) and `ioreq_server_get_frame()` (`791-840`): both acquire `d->ioreq_server.lock` but do **not** check `s->enabled` and do **not** call `domain_pause(d)` before calling `arch_ioreq_server_map_pages(s)` (`766`) or `ioreq_server_alloc_pages(s)` (`811`). Running target vCPUs in `ioreq_send()`, `vcpu_ioreq_handle_completion()` -> `wait_for_io()`, and `ioreq_send_buffered()` read `s->ioreq.va` and `s->bufioreq.va` without holding `d->ioreq_server.lock` or `s->lock`.
  - In `ioreq_server_get_info()` with `s->enabled == true`, `handle_bufioreq != 0`, and 1 free GFN remaining: `hvm_map_ioreq_gfn(s, false)` publishes `s->ioreq.va`, `hvm_map_ioreq_gfn(s, true)` fails `-ENOMEM`, and `hvm_unmap_ioreq_gfn(s, false)` calls `destroy_ring_for_helper()` (`unmap_domain_page_global`, `put_page_and_type`, `s->ioreq.va = NULL`) live under running target vCPUs -> Ring 0 NULL deref in `wait_for_io()` / `ioreq_send()`, and write-after-put UAF.
  - In `ioreq_server_alloc_mfn()` (`294-299`): `iorp->va` is published at line `294` before `clear_page(iorp->va)` at line `299` while target vCPUs may be running.
  - Furthermore, enabling before `get_info()` skips `hvm_remove_ioreq_gfn()`, leaving the GFN in the target's P2M (`#11325` UAF when combined with `XENMEM_decrease_reservation` + `destroy`).
- Checked `ioreq_server_alloc_pages()` (`467-480`) + `ioreq_server_free_mfn()` (`309-324`): frees a guest RAM page back to Xen while still mapped R/W in the target HVM's EPT/P2M and IOMMU (and if `s->enabled == true`, also unmaps/clears `s->ioreq.va` without `domain_pause(d)`).
- Checked lock ordering of `domain_pause(d)` vs `rspin_lock(&d->ioreq_server.lock)`: `ioreq_server_create()` (`660-661`) pauses `d` before taking `d->ioreq_server.lock`, whereas `ioreq_server_destroy()` (`707, 719`) and `ioreq_server_set_state()` (`995, 1007`) pause `d` while holding `d->ioreq_server.lock`. Verified no AB-BA deadlock under Qubes defaults because `rcu_lock_remote_domain_by_id()` guarantees `d != current->domain`, `CONFIG_SHADOW_PAGING` is off (so `is_ioreq_server_page()` is never called), no target vCPU ever acquires `d->ioreq_server.lock`, `rspin_lock` leaves IRQs enabled for `flush_area_mask` IPIs, and `domain_pause()` does not block on concurrent `domain_pause()`.
- Checked lockless reads in `get_pending_vcpu()` (`122-147`), `ioreq_server_select()` (`1100-1154`), `ioreq_send()` (`1268-1308`), `ioreq_broadcast()` (`1313-1330`): server array slots, `s->enabled`, and `s->ioreq_vcpu_list` are only mutated while `d` is paused or dying, and `rangeset` uses its internal `rwlock_t`.
- Checked `ioreq_server_map_mem_type()` (`981-984`): calls `arch_ioreq_server_map_mem_type_completed(d, s, flags)` after releasing `d->ioreq_server.lock`. On x86 (`xen/arch/x86/hvm/ioreq.c:252-258`), `s` is not dereferenced, so no UAF occurs.
- Checked `ioreq_server_destroy_all()` (`1071-1098`): frees `s` without calling `arch_ioreq_server_destroy(s)` (`p2m_set_ioreq_server(d, 0, s)`), leaving a dangling pointer in `p2m->ioreq.server` on a dying domain. Verified all readers (`emulate.c:359` cannot run on paused dying `d`; `dm.c:253` only tests NULLness and `allow_p2m_type_change` rejects `p2m_invalid` after `p2m_teardown`; `p2m.c:191,200` only compares pointer values). No UAF dereference.
- Checked `ioreq_server_create()` on a dying domain: `dm_op()` uses `rcu_lock_remote_domain_by_id()` (not `live`), and `ioreq_server_create()` does not check `d->is_dying`, but for any domain with >=1 vCPU `ioreq_server_add_vcpu()` -> `alloc_unbound_xen_event_channel()` -> `get_free_port()` (`xen/common/event_channel.c:255`) rejects `d->is_dying` with `-EINVAL`.
- Result: **Findings -> LEAD X44-0140-01 and LEAD X44-0140-02**.

### e. Reference counts
- Checked `ioreq_server_free_mfn()` (`309-324`) called from `ioreq_server_alloc_pages()` (`477`): executes `put_page_alloc_ref(page); put_page_and_type(page);` on a guest RAM page mapped via `prepare_ring_for_helper()` (`count_info == PGC_allocated | 2`, `type_info == PGT_writable_page | 1`), stripping `_PGC_allocated` and dropping `count_info` to 0 -> frees the physical page while mapped R/W in target EPT/IOMMU.
- Checked `ioreq_server_init()` (`576-619`): calls `get_knownalive_domain(currd)` at `586`, then returns directly at `598` if `ioreq_server_alloc_rangesets()` fails, leaking the domain reference on `s->emulator` (fixed in upstream `dev-qubes` commit `383aa8f617`).
- Checked `ioreq_server_alloc_mfn()` (`279-306`): `fail:` (`302-306`) properly balances `alloc_domheap_page` + `get_page_and_type` with `put_page_alloc_ref` + `put_page_and_type`. Line `284-292` (`!get_page_and_type`) returns `-ENODATA` leaving `page` on `d->extra_page_list` (unreachable by stubdom/guest on fresh `MEMF_no_refcount` page).
- Checked `ioreq_server_deinit()` (`621-641`): properly balances `get_knownalive_domain` with `put_domain(s->emulator)` (`640`), and unmaps GFN pages before calling `ioreq_server_free_pages`.
- Result: **Findings -> LEAD X44-0140-01 and LEAD X44-0140-04**.

### f. Error paths that leave state half-updated
- Checked `ioreq_server_alloc_pages()` (`467-480`): on `-EPERM` from `ioreq_server_alloc_mfn(s, false)`, line `477` calls `ioreq_server_free_mfn(s, false)`, clearing `s->ioreq.page` and `s->ioreq.va` to `NULL` while leaving `s->ioreq.gfn != INVALID_GFN`. Subsequent `XEN_DMOP_set_ioreq_server_state(enabled=1)` invokes `hvm_remove_ioreq_gfn()` (`xen/arch/x86/hvm/ioreq.c:182-184`), which passes `page_to_mfn(NULL)` and executes `clear_page(NULL)` -> immediate Xen Ring 0 crash.
- Checked `ioreq_server_init()` (`596-598`): leaks `s->emulator` ref on rangeset allocation error.
- Checked `ioreq_server_add_vcpu()` (`402-410`), `ioreq_server_alloc_rangesets()` (`533-536`), `ioreq_server_create()` (`680-699`), `ioreq_server_add_vcpu_all()` (`1042-1055`): all unwind cleanly.
- Checked `ioreq_send()` (`1277-1289`): returns `IOREQ_STATUS_UNHANDLED` after `vcpu_start_shutdown_deferral(curr)` (`1262`) without calling `vcpu_end_shutdown_deferral(curr)`; safe because `vcpu_ioreq_handle_completion()` (`227`) unconditionally ends deferral on the next `hvm_do_resume()`, and `vcpu_destroy()` also ends it.
- Result: **Findings -> LEAD X44-0140-01 and LEAD X44-0140-04**.

### g. Hypercall continuations and preemption
- Checked all loops in `xen/common/ioreq.c`:
  - `FOR_EACH_IOREQ_SERVER`: max 8 iterations (`MAX_NR_IOREQ_SERVERS`).
  - `s->ioreq_vcpu_list` traversals (`133, 420, 447, 552, 1268`) and `for_each_vcpu` (`43, 602`): max 128 iterations (`HVM_MAX_VCPUS`).
  - `ioreq_server_alloc_rangesets` / `free_rangesets`: 3 iterations (`NR_IO_RANGE_TYPES`); rangesets capped at 256 ranges (`528`).
  - `ioreq_send_buffered` canonicalize loop (`1231-1241`): bounded by `qw++ < IOREQ_BUFFER_SLOT_NUM` (511).
  - `wait_for_io` loop (`166-200`): yields CPU via `wait_on_xen_event_channel` -> `raise_softirq(SCHEDULE_SOFTIRQ); do_softirq();`.
- Preemptible callers (`dm.c:419-442` for `XEN_DMOP_map_mem_type_to_ioreq_server` and `memory.c:1530-1538` for `XENMEM_acquire_resource`) handle continuations cleanly.
- Result: Clean.

### h. `ASSERT()`-only checks (absent in release builds), `BUG()`, `BUG_ON()`, `domain_crash()`, `panic()`
- Checked every `ASSERT()` in `xen/common/ioreq.c` (`# CONFIG_DEBUG is not set` in Qubes `xen/.config`):
  - `get_ioreq()` (`101`): `ASSERT(p != NULL)` is the **only** guard against `s->ioreq.va == NULL`! Compiled out in Qubes release builds, causing immediate Ring 0 NULL dereference in `ioreq_send()` (`1277`) and `wait_for_io()` (`157`).
  - `set_ioreq_server` (`64-65`), `get_ioreq` (`100`), `ioreq_server_update_evtchn` (`351`), `ioreq_server_deinit` (`623`), `ioreq_server_get_frame` (`797`), `ioreq_send` (`1257`): invariants enforced by callers.
- Checked `domain_crash()`:
  - `wait_for_io()` (`173, 195`): crashes target HVM on invalid emulator state (stubdom already controls target HVM).
  - `ioreq_server_alloc_mfn()` (`290`): crashes emulator on impossible `get_page_and_type` failure on fresh page.
- Checked `BUG_ON()` in callees: `put_page_alloc_ref()` (`xen/include/xen/mm.h:657`) has `BUG_ON(count <= 1)`, which is NOT tripped by `LEAD X44-0140-01` (because `count_info` is `PGC_allocated | 2`), allowing silent physical-page UAF instead of a clean halt.
- Result: **Findings -> LEAD X44-0140-03 and LEAD X44-0140-02**.

### i. Uninitialized data copied to a guest
- Checked `ioreq_server_dm_op()` (`1339-1442`) and caller `dm_op()` (`dm.c:387, 626`): `dm_op()` copies the exact `op_size[op.op]` bytes from guest memory into `op.u` before dispatch and copies the same range back only when `!const_op`. `xen_dm_op_create_ioreq_server` and `xen_dm_op_get_ioreq_server_info` have no uncopied padding holes; untouched output fields when `BUFIOREQ_OFF` echo the guest's own input bytes.
- Checked `ioreq_send_buffered()` (`1161-1164`): designated initializer zero-initializes `buf_ioreq_t bp` (including `.pad`).
- Checked `ioreq_send()` (`1293`): `*p = *proto_p`; all callers (`ioreq_signal_mapcache_invalidate`, `hvmemul_do_io`, `send_timeoffset_req`, `stdvga_mem_write`) zero-initialize `ioreq_t` via designated initializers (no `_pad0`/`_pad1` stack leak).
- Checked `ioreq_server_alloc_mfn()` (`279, 299`): `alloc_domheap_page` scrubs without `MEMF_no_scrub` and calls `clear_page(iorp->va)` (though `iorp->va` is published before `clear_page` completes; tracked in `LEAD X44-0140-02`).
- Result: Clean (no kernel stack/heap information leak).

### j. 32-bit compat translation; PV/HVM/PVH differences; other vCPUs
- Checked `xen/arch/x86/hvm/dm.c:638-642, 651, 657-695`: compile-time `CHECK_dm_op_*` macros confirm identical struct layouts for all ioreq DMOPs across 32-bit compat and 64-bit native; `compat_dm_op()` translates `dm_op_buf` handles and calls `dm_op()`.
- Checked `ioreq_server_dm_op()` (`1375, 1377`): casts `&data->ioreq_gfn` and `&data->bufioreq_gfn` (`uint64_aligned_t *`) to `(unsigned long *)` — identical 8-byte width on x86_64.
- Checked PV/HVM/PVH differences: PV64 stubdomains pass `arch_acquire_resource_check()` (`is_pv_domain`) and `xsm_dm_op` / `xsm_domain_resource_map` (`XSM_DM_PRIV`) targeting their HVM qube; PVH qubes have no stubdomain; PV32 is disabled in Qubes.
- Checked cross-vCPU synchronization: `ioreq_server_create`, `destroy`, and `set_state` synchronize all target vCPUs via `domain_pause(d)`, whereas `ioreq_server_get_info` and `ioreq_server_get_frame` omit `domain_pause(d)` (`LEAD X44-0140-02`).
- Result: Cross-vCPU sync defect tracked in **LEAD X44-0140-02**; compat and PV/HVM/PVH handling otherwise clean.

### k. XSM checks
- Under Qubes defaults (`# CONFIG_XSM is not set`), `xen/include/xsm/dummy.h` governs.
- `dm_op()` (`dm.c:363`) checks `xsm_dm_op(XSM_DM_PRIV, d)` and `acquire_resource()` (`memory.c:1437`) checks `xsm_domain_resource_map(XSM_DM_PRIV, d)`. Both permit only `current->domain->target == d` (the paired stubdomain) or dom0 (`is_control_domain`).
- Every server-specific operation in `xen/common/ioreq.c` (`716, 761, 808, 862, 914, 975, 1004`) additionally checks `s->emulator != current->domain`, preventing cross-emulator interference.
- Result: Clean (no missing XSM check).

### l. Chunk XSA history (`XSA-222`, `XSA-238`, `XSA-262`, `XSA-276`)
`xen/common/ioreq.c` was split from `xen/arch/x86/hvm/ioreq.c` in Xen 4.15; `xsa-history.tsv` records four XSAs on `xen/arch/x86/hvm/ioreq.c`:
- **XSA-222 (`a0cce6048d01`)**: Checked `p2m_remove_page()` return value in `hvm_remove_ioreq_gfn()` (`xen/arch/x86/hvm/ioreq.c:182`). Incomplete across the lifecycle: because `ioreq_server_enable()` allows enabling while `gfn == INVALID_GFN`, `hvm_remove_ioreq_gfn()` returns early and never removes a GFN mapped later by `ioreq_server_get_info()` (`LEAD X44-0140-02`, `#11325`).
- **XSA-238 (`d59e55b018cf`)**: Added `if ( start > end ) return -EINVAL;` in `ioreq_server_map_io_range()` (`850`) and `ioreq_server_unmap_io_range()` (`902`). Fix is complete at both sites.
- **XSA-262 (`92938e5d1496`)**: Eliminated double-read of `p->state` and disallowed backward state transitions in `wait_for_io()` (`154-209`). Fix is complete at `wait_for_io()`. Same class (unlocked re-read of mutable pointer) recurs for `s->ioreq.va` across `ioreq_send()` / `get_ioreq()` vs unlocked rollback in `ioreq_server_get_info()` (`LEAD X44-0140-02`).
- **XSA-276 (`f6b6ae78679b`)**: Added `get_page_and_type()` in `ioreq_server_alloc_mfn()` and `put_page_alloc_ref()` + `put_page_and_type()` in `ioreq_server_free_mfn()` (`322-323`). **Incomplete / introduced severe regression**: `ioreq_server_free_mfn()` did not check `gfn_eq(iorp->gfn, INVALID_GFN)`, while `ioreq_server_alloc_pages()` (`476-477`) unconditionally calls `ioreq_server_free_mfn(s, false)` on any error — including `-EPERM` when `s->ioreq` holds a guest-GFN page mapped by `ioreq_server_get_info()` (`LEAD X44-0140-01`).
