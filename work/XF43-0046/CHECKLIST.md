# Bug-Class Audit Checklist: X43-0046 (`xen/common/memory.c:1-1394`, tree `r43`)

Chunk `X43-0046` covers lines 1-1394 of `xen/common/memory.c` (20 functions, all `built=yes` in Qubes OS 4.3 `r43`, Xen 4.19.6 + `release4.3` rel 9 with Qubes patches 507 and 511).

Note on `scope.tsv` reachability for `xen/common/memory.c`:
- Class `G` matches the code.
- Inaccuracies in the `scope.tsv` reachability note:
  1. "PoD ... are off unless configured" does not match the code: PoD is compiled in whenever `CONFIG_HVM=y`, and `populate_physmap()` (`xen/common/memory.c:171-172, 209-219`) checks only `d == curr_d`, allowing any PV64 stub domain targeting a non-passthrough HVM qube to invoke `guest_physmap_mark_populate_on_demand()` up to `MAX_ORDER` (18) even when PoD was never configured (`X43-0046-02`).
  2. `XENMEM_reserved_device_memory_map` (`do_memory_op` at `xen/common/memory.c:1838-1863`, callback `get_reserved_device_memory()` at `1079-1106`, and `compat_memory_op` at `xen/common/compat/memory.c:382-407`) has no XSM or privilege check, so every unprivileged qube reaches it despite its `__XEN_TOOLS__` header guard (`X43-0046-03`).
  3. `xen/common/memory.c` implements `XENMEM_*` memory ops, not MMU hypercalls (`do_mmu_update`/`do_mmuext_op` are in `xen/arch/x86/mm.c`).
  4. With `CONFIG_COMPAT=y`, any 64-bit HVM or PVH qube can issue 32-bit compat hypercalls via `hvm_hypercall()` (`xen/arch/x86/hvm/hypercall.c:164-172`) -> `compat_memory_op()` -> `do_memory_op()`, reaching `increase_reservation()` (`X43-0046-01`).

---

## a. Sizes, counts, and indices from a guest (overflow, truncation, signedness, off-by-one, missing upper bound)
- `parse_max_order()` (`66-80`): boot-time `__init` parser for `memop-max-order`; stores `simple_strtoul()` results into `unsigned int` globals clamped by `max_order()` to `MAX_ORDER` (18).
- `max_order()` (`83-99`): computes per-domain order cap (`9` domU, `12` passthrough domU via `cache_flush_permitted(d)`, `18` control domain) and clamps with `min(order, MAX_ORDER + 0U)`.
- `increase_reservation()` (`111-156`), `populate_physmap()` (`158-313`), `decrease_reservation()` (`458-527`): `do_memory_op()` (`1414-1418`) bounds `nr_extents <= UINT_MAX >> MEMOP_EXTENT_SHIFT` (`0x3ffffff`) and `start_extent < nr_extents` (ensuring `nr_extents >= 1` before `a->nr_extents - 1`). In `populate_physmap()` (`171-172`), `MEMF_populate_on_demand` raises the order cap from `max_order(curr_d)` (9) to `MAX_ORDER` (18 = 262,144 pages) for any caller with `d != curr_d`, including a stub domain (`X43-0046-02`). In `decrease_reservation()` (`508`), `pod_done` from `p2m_pod_decrease_reservation()` is bounded in `[0, 1UL << extent_order]`, so `j + pod_done` does not overflow.
- `propagate_node()` (`529-552`): checks `XENMEMF_get_node(xmf) < MAX_NUMNODES` for hwdom/ctldom and rejects untrusted `XENMEMF_exact_node_request`.
- `memory_exchange()` (`554-849`): lines `571-594` check `max(in.extent_order, out.extent_order) <= max_order(curr_d)`, `nr_exchanged <= in.nr_extents`, shift overflow `(~0UL >> order) < nr_extents`, and equality of total pages `in.nr_extents << in.extent_order == out.nr_extents << out.extent_order`. Missing check: `exch.nr_exchanged` is not checked for alignment to `1UL << in_chunk_order`, causing `guest_handle_subrange_okay()` (`596`) to validate from `exch.nr_exchanged` while the loop (`655, 673-674`) starts at `(exch.nr_exchanged >> in_chunk_order) << in_chunk_order` (`X43-0046-05`).
- `xenmem_add_to_physmap()` (`851-950`): checks `gpfn != INVALID_GFN` (`865`), `size >= start` (`875`), and wrap-around `gpfn + size < gpfn || idx + size < idx` (`878-879`) with `BUILD_BUG_ON(INVALID_GFN_RAW + 1)` (`886`); `pages[16]` batching caps `done <= 16` (`917`).
- `xenmem_add_to_physmap_batch()` (`952-1020`): `do_memory_op()` (`1584`) checks `start_extent == (uint16_t)start_extent`; lines `969-973` check `size < extent` and `size == extent` before `size - 1`.
- `construct_memop_from_reservation()` (`1022-1071`): rejects `address_bits <= PAGE_SHIFT` (`1037`), bounds `vnode < d->vnuma->nr_vnodes` (`1051`).
- `get_reserved_device_memory()` (`1079-1106`): checks `grdm->used_entries < grdm->map.nr_entries` (`1092`).
- `ioreq_server_max_frames()` (`1125-1136`), `resource_max_frames()` (`1145-1162`): `d->max_vcpus <= 128` on x86, no overflow in `1 + DIV_ROUND_UP(d->max_vcpus * sizeof(struct ioreq), PAGE_SIZE)`.
- `acquire_ioreq_server()` (`1164-1197`): checks `id == (unsigned int)(ioservid_t)id` (`1178`) to prevent 16-bit truncation.
- `acquire_vmtrace_buf()` (`1199-1220`): checks `(frame + nr_frames) > (d->vmtrace_size >> PAGE_SHIFT)` (`1211`), relying on caller's 32-bit overflow check (`1275-1276`).
- `acquire_resource()` (`1248-1394`): rejects `(xmar.frame >> 32) || ((xmar.frame + xmar.nr_frames) >> 32)` (`1275-1276`), `start_extent >= xmar.nr_frames || xmar.nr_frames > (UINT_MAX >> MEMOP_EXTENT_SHIFT)` (`1309-1310`), and clamps each iteration to `todo = MIN(ARRAY_SIZE(mfn_list), xmar.nr_frames)` (`1324`).
- Leads produced: `X43-0046-02`, `X43-0046-05`.

## b. Guest-controlled array indices without `array_index_nospec()` or `evaluate_nospec()`
- Checked every `[` indexing expression in `xen/common/memory.c:1-1394`:
  - `populate_physmap()` (`288`): `&page[j]` where `j < (1U << a->extent_order)` on a contiguous allocation of `2^order` pages; bounded by loop condition over `max_order`.
  - `xenmem_add_to_physmap()` (`898, 945`): `pages[16]` indexed by `0..done-1` with `done <= 16` enforced at `917`.
  - `construct_memop_from_reservation()` (`1050-1057`): `vnode = XENMEMF_get_node(r->mem_flags)` is a guest-controlled byte (`0..255`), bounds-checked with `if ( vnode >= d->vnuma->nr_vnodes )` (`1051`), and then directly indexes `d->vnuma->vnode_to_pnode[vnode]` (`1057`) without `array_index_nospec(vnode, d->vnuma->nr_vnodes)`. Xen applies `array_index_nospec()` on similar guest-controlled indices in `grant_table.c`, `event_channel.c`, `argo.c`, and `sched.h:domain_vcpu()`, and Qubes builds with `CONFIG_SPECULATIVE_HARDEN_ARRAY=y`. Furthermore, `construct_memop_from_reservation()` runs in `do_memory_op()` (`1425`) before `xsm_memory_adjust_reservation()` (`1438`) (`X43-0046-07`).
  - `acquire_ioreq_server()` (`1189`): `mfn_list[i]` where `i < nr_frames <= 32` (`todo`).
  - `acquire_vmtrace_buf()` (`1203, 1217`): uses `domain_vcpu(d, id)` which wraps `d->vcpu[]` with `array_index_nospec(vcpu_id, d->max_vcpus)` (`xen/include/xen/sched.h:1048`); `mfn_list[i]` bounded by `nr_frames <= 32`.
  - `acquire_resource()` (`1356-1357`): `gfn_list[i]` and `mfn_list[i]` bounded by `done <= todo <= 32`.
- Leads produced: `X43-0046-07`.

## c. Guest memory double fetch, unchecked handles, `copy_from_guest` / `copy_to_guest` / `__copy_*`, `guest_handle_okay`
- Audited every guest copy and handle validation in lines 1-1394:
  - `__copy_mfn_to_guest_offset()` (`103-109`): wraps `__copy_to_guest_offset`; callers `increase_reservation()` (`118`), `populate_physmap()` (`167`), and `memory_exchange()` (`608, 621`) pre-check `guest_handle_subrange_okay()`.
  - `increase_reservation()` (`117-120, 149`), `populate_physmap()` (`167-169, 206, 300`), `decrease_reservation()` (`463-466, 478`): all validate `[nr_done, nr_extents - 1]` with `guest_handle_subrange_okay()` before `__copy_*_offset`.
  - `memory_exchange()` (`568, 596-628, 664, 673, 791, 803, 815, 846`): copies `exch` once with `copy_from_guest()` (`568`) validating `arg` before `__copy_field_to_guest(arg, ...)`; validates `exch.out.extent_start` from the shifted chunk index matching loop access (`608, 621`). However, line `596` validates `exch.in.extent_start` from `exch.nr_exchanged`, whereas lines `655, 673-674` read via `__copy_from_guest_offset()` from `(exch.nr_exchanged >> in_chunk_order) << in_chunk_order`, reading up to 511 `xen_pfn_t` entries below the checked range for an unaligned `exch.nr_exchanged` (`X43-0046-05`).
  - `xenmem_add_to_physmap_batch()` (`975-978, 999-1012`): validates all three handles (`idxs`, `gpfns`, `errs`) over `[extent, size - 1]` before `__copy_*_offset`.
  - `get_reserved_device_memory()` (`1098-1100`): caller `do_memory_op()` (`1846`) validates `guest_handle_okay(grdm.map.buffer, grdm.map.nr_entries)` and line `1092` bounds `used_entries < nr_entries`.
  - `acquire_resource()` (`1260, 1299, 1343, 1351`): copies `xmar` once with `copy_from_guest()` (`1260`), uses checked `copy_to_guest()` (`1343`) and `copy_from_guest()` (`1351`) on `xmar.frame_list` after `guest_handle_add_offset()`, and `__copy_field_to_guest(arg, ...)` (`1299`) on validated `arg`. No double fetch of `xmar` fields.
- Leads produced: `X43-0046-05`.

## d. Locking, RCU, teardown races, and use-after-free
- `populate_physmap()` (`175-194`): checks `!d->creation_finished` without lock, sets `MEMF_no_tlbflush | MEMF_no_icache_flush`, and flushes before exit (`306-310`). In `r43`, `stash_allocation()` is not present (unlike `r44`).
- `guest_remove_page()` (`315-456`): holds `get_gfn_query()` (p2m lock) across `get_page()`, `guest_physmap_remove_page()`, and `put_page_alloc_ref()`, then calls `put_gfn()` (`440`) before final `put_page()` (`449`) per patch 507 (XSA-535). Temporarily clears `this_cpu(iommu_dont_flush_iotlb)` around `guest_physmap_remove_page()` (`416-424`) so IOTLB flushes before page free.
- `memory_exchange()` (`636-848`): takes `rcu_lock_domain_by_any_id()` (`636`) and unlocks on every exit (`646, 663, 817, 838`). On `out_chunk_list` `assign_page()` failure (`762-789`), locks `d->page_alloc_lock` to adjust `tot_pages`; on `fail:` (`830-835`), `assign_pages()` failure under concurrent domain death does not adjust `tot_pages` (`X43-0046-06`).
- `xenmem_add_to_physmap()` (`895-946`): disables per-CPU IOTLB flush only around the loop, re-enables it at `931`, calls `iommu_iotlb_flush_all()` unconditionally at `939` (patch 511 / XSA-537), and puts held `pages[]` refs at `944-945` afterwards.
- `construct_memop_from_reservation()` (`1047-1065`): takes `read_lock(&d->vnuma_rwlock)` and unlocks on both error (`1053`) and normal (`1065`) returns.
- `acquire_resource()` (`1248-1394`) and `_acquire_resource()` helpers (`1164-1246`):
  - `rcu_lock_remote_domain_by_id()` (`1279`) is paired with `rcu_unlock_domain(d)` at `out:` (`1391`) on all paths.
  - `_acquire_resource()` calls `acquire_ioreq_server()` -> `ioreq_server_get_frame()` (drops `d->ioreq_server.lock` without `get_page()`), `gnttab_acquire_resource()` (drops `grant_write_unlock(gt)` without `get_page()`), and `acquire_vmtrace_buf()` (reads `v->vmtrace.pg` twice at `1210, 1214` without lock or `get_page()`). Between `_acquire_resource()` (`1326`) and `set_foreign_p2m_entry()` (`1356`), a concurrent `XEN_DMOP_destroy_ioreq_server` or `GNTTABOP_set_version(1)` (or `vmtrace_free_buffer` during teardown) can free the page back to the global Xen heap where another domain can allocate it; x86 `set_foreign_p2m_entry()` ignores `d` (`fd`) and `p2m_entry_modify()` takes a ref on whichever domain now owns the MFN (`X43-0046-04`).
- Leads produced: `X43-0046-04`, `X43-0046-06`.

## e. Reference counts (`get_page`/`put_page`, `get_domain`/`put_domain`, RCU, grant map counts)
- `populate_physmap()` (`237-244`): `is_domain_direct_mapped(d)` balances `get_page()`/`put_page()` in loop (not enabled on x86). Normal path assigns pages via `alloc_domheap_pages()`.
- `guest_remove_page()` (`315-456`): `page` initialized to `NULL` (`317`, patch 507); `get_page()` at `399` guarantees count >= 2 before `put_page_alloc_ref()` (`436`), and `if ( page ) put_page(page)` at `448-449` drops the reference after `put_gfn()` on both success and `guest_physmap_remove_page()` failure; early exits before `obtain_page` either return before `get_page` (`333, 374, 408`) or jump to `out_put_gfn` with `page == NULL` (`361, 389`).
- `memory_exchange()` (`554-849`): `steal_page(d, page, MEMF_no_refcount)` (`707`) clears `page->owner = NULL` without decrementing `d->tot_pages`. On `fail:` (`830-835`), if `assign_pages(page, 1, d, MEMF_no_refcount)` fails because `d->is_dying` is true, `free_domheap_page(page)` sees `page_get_owner(page) == NULL` and skips `domain_adjust_tot_pages(d, -1)` and `put_domain(d)`, permanently leaking `d->tot_pages` and the domain's page-ownership reference (`X43-0046-06`).
- `xenmem_add_to_physmap()` (`851-950`): transfers page refs from `xenmem_add_to_physmap_one()` into `pages[0..done-1]` only on `!rc` (`p2m.c:2117`), and releases exactly `done` refs at `944-945` after IOTLB flush.
- `acquire_resource()` (`1248-1394`): lacks page reference holding across `_acquire_resource()` -> `set_foreign_p2m_entry()` (`X43-0046-04`); RCU domain lock balanced across all returns.
- Leads produced: `X43-0046-04`, `X43-0046-06`.

## f. Error paths that leave state half-updated
- `increase_reservation()` (`149-150`): if `__copy_mfn_to_guest_offset()` faults on PV, the allocated page stays assigned to `d` (counted in `tot_pages`, freed on teardown) while `nr_done = i`; no hypervisor leak.
- `populate_physmap()` (`295-301`): if `guest_physmap_add_page()` fails, allocated pages stay assigned to `d` (within `max_pages`) and `need_tlbflush`/`MEMF_no_icache_flush` are still handled at `out:` (`305-310`).
- `guest_remove_page()` (`421-455`): if `guest_physmap_remove_page()` returns non-zero, `put_page_alloc_ref()` is skipped, `put_gfn()` and `put_page()` run, and `-ENOENT` is mapped to `-EINVAL`.
- `memory_exchange()` (`824-848`): `fail:` frees `out_chunk_list`, tries to reassign `in_chunk_list`, and on dying domain frees stolen pages without decrementing `d->tot_pages` (`X43-0046-06`). Also on unaligned `exch.nr_exchanged`, failure writes back `i << in_chunk_order` (`843`), which is smaller than the input `exch.nr_exchanged` (`X43-0046-05`).
- `xenmem_add_to_physmap()` (`902-947`): on partial error, breaks out, restores `iommu_dont_flush_iotlb = 0`, flushes IOTLB unconditionally, and drops all `done` held page refs.
- `acquire_resource()` (`1354-1365`): on `set_foreign_p2m_entry()` failure after `i > 0`, returns `-EIO` signaling partial mapping state (documented ABI behavior).
- Leads produced: `X43-0046-05`, `X43-0046-06`.

## g. Hypercall continuations and preemption
- `increase_reservation()` (`127-131`), `populate_physmap()` (`200-204`), `decrease_reservation()` (`472-476`): preempt between extents after at least 1 extent of progress (`i != a->nr_done`).
  - Exception in `populate_physmap()` (`171-172, 209-219`): for `MEMF_populate_on_demand`, `extent_order` is allowed up to `MAX_ORDER` (18 = 262,144 pages) for any `d != curr_d` (including a PV64 stub domain targeting its HVM qube), and `guest_physmap_mark_populate_on_demand()` (`p2m-pod.c:1399-1414`) performs no preemption inside its loop (262,144 iterations of `mark_populate_on_demand(order=0)` for an odd `gpfn`) (`X43-0046-02`).
- `memory_exchange()` (`659-668`): preempts between chunks (`i != (exch.nr_exchanged >> in_chunk_order)`), updates `exch.nr_exchanged = i << in_chunk_order`, unlocks RCU domain, copies field out, and creates continuation.
- `xenmem_add_to_physmap()` (`916-922`): preempts every <= 16 iterations (`ARRAY_SIZE(pages)`) when IOMMU is enabled or on `hypercall_preempt_check()`, encoding `start + done` (`<= 65535`).
- `xenmem_add_to_physmap_batch()` (`1015-1016`): preempts per element (`extent <= 65535`).
- `get_reserved_device_memory()` (`1079-1106`): invoked from `do_memory_op()` (`1853`) -> `iommu_get_reserved_device_memory()` without any preemption support; on AMD IOMMU hosts `amd_iommu_get_reserved_device_memory()` (`amd/iommu_map.c:716-736`) runs up to `ivrs_bdf_entries` (up to 65,536) unpreemptible iterations taking `pcidevs_lock()` per non-IOMMU BDF, reachable by any unprivileged qube due to missing XSM check (`X43-0046-03`).
- `acquire_resource()` (`1318-1386`): processes at most 32 frames per batch (`mfn_list[32]`), checks `hypercall_preempt_check()` or partial `done < todo`, and encodes `start_extent << MEMOP_EXTENT_SHIFT` (bounded by `nr_frames <= UINT_MAX >> 6`).
- Leads produced: `X43-0046-02`, `X43-0046-03`.

## h. `ASSERT()`-only checks (gone in release builds) and guest-reachable `BUG()`, `BUG_ON()`, `domain_crash()`, `panic()`
- Checked every `ASSERT`/`ASSERT_UNREACHABLE`/`BUG_ON`/`domain_crash` in `xen/common/memory.c:1-1394` (`CONFIG_DEBUG` is not set in Qubes `r43`):
  - `guest_remove_page:344` (`ASSERT(mfn_valid(mfn))`): behind `p2m_is_paging`, off (`CONFIG_MEM_PAGING` disabled).
  - `guest_remove_page:393` (`ASSERT(!p2m_is_shared(p2mt))`): behind `p2m_is_shared`, off (`CONFIG_MEM_SHARING` disabled).
  - `memory_exchange:753` (`BUG_ON(SHARED_M2P(gfn_x(gfn)))`): `steal_page()` rejects `paging_mode_external(d)`, so only PV reaches line 753 where `mfn_to_gfn` returns `_gfn(mfn)`.
  - `memory_exchange:755` (`domain_crash(d)`): only reached if `guest_physmap_remove_page` fails on PV (returns 0 unconditionally on `!paging_mode_translate(d)`).
  - `memory_exchange:808` (`BUG_ON(!(d->is_dying) && (j != (1UL << out_chunk_order)))`): loop at `760` processes all `1UL << out_chunk_order` pushed pages unless `assign_page` fails and jumps to `dying:`.
  - `memory_exchange:833` (`BUG_ON(!d->is_dying)`): `assign_pages(..., MEMF_no_refcount)` on non-`PGC_extra` pages only returns non-zero when `d->is_dying` (`page_alloc.c:2353`).
  - `xenmem_add_to_physmap:861`, `xenmem_add_to_physmap_batch:965`, `_acquire_resource:1243`, `acquire_resource:1335`: all `ASSERT_UNREACHABLE()` followed by explicit error returns (`-EACCES`, `-EOPNOTSUPP`, `-EINVAL`).
- Interaction with `compat_memory_op` (`xen/common/compat/memory.c:516`): `increase_reservation()` (`144`) does not populate `a->extent_list` for translated guests (`paging_mode_translate(d)`), causing `compat_memory_op()` to hit `BUG_ON(pfn != nat.rsrv->extent_start.p[start_extent])` (compiled in release builds!) on uninitialized `COMPAT_ARG_XLAT` memory -> host crash from any HVM or PVH qube (`X43-0046-01`).
- Leads produced: `X43-0046-01`.

## i. Data copied to a guest that wasn't fully initialised (padding, partial structures)
- `__copy_mfn_to_guest_offset()` (`106-108`): copies initialized scalar `xen_pfn_t mfn_`.
- `memory_exchange()` (`664, 815, 846`): copies single scalar field `nr_exchanged` via `__copy_field_to_guest()`.
- `xenmem_add_to_physmap_batch()` (`1011`): copies initialized `int rc`.
- `get_reserved_device_memory()` (`1094-1099`): `struct xen_reserved_device_memory rdm = { .start_pfn = start, .nr_pages = nr };` (two 8-byte fields, no padding, both initialized).
- `acquire_resource()` (`1299, 1343`): copies scalar `nr_frames` or initialized `mfn_list[0..done-1]`.
- `increase_reservation()` (`144`) + `compat_memory_op()` (`compat/memory.c:122, 509-518`): for translated (HVM/PVH) guests, `increase_reservation()` does not write to `a->extent_list` (`COMPAT_ARG_XLAT_VIRT_BASE + 32`), and `compat_memory_op()` never initialized it, so `compat_memory_op()` copies stale per-vCPU `COMPAT_ARG_XLAT` bytes back to the guest if upper 32 bits are zero, or panics on `BUG_ON` if upper 32 bits are non-zero (`X43-0046-01`).
- Leads produced: `X43-0046-01`.

## j. 32-bit compat translation; PV, HVM, and PVH differences; state of other vCPUs
- Audited `xen/common/compat/memory.c` for every chunk function it invokes (`increase_reservation`, `populate_physmap`, `decrease_reservation`, `memory_exchange`, `xenmem_add_to_physmap`, `xenmem_add_to_physmap_batch`, `get_reserved_device_memory`, `acquire_resource`):
  - `increase_reservation()` (`144`) vs `compat_memory_op()` (`compat/memory.c:122, 509-518`): HVM/PVH guests (`paging_mode_translate(d) == true`) issuing 32-bit compat hypercalls trigger uninitialized xlat read and `BUG_ON` host crash (`X43-0046-01`, XSA-550 missing in `r43`).
  - `populate_physmap()` (`298`) vs `compat_memory_op()` (`compat/memory.c:122-135, 509-518`): `compat_memory_op()` initializes `*space` from zero-extended 32-bit `compat_pfn_t`, so `BUG_ON` does not fire for HVM/PVH.
  - `memory_exchange()` (`554-849`): PV-only (`steal_page()` rejects `paging_mode_external(d)`). Native path lacks the `nr_exchanged` alignment check that `compat_memory_op()` (`compat/memory.c:172`) enforces (`X43-0046-05`).
  - `acquire_resource()` (`1341-1362`): PV64 callers copy raw MFNs to guest (`1343`, later validated by `do_mmu_update`); translated (PVH/HVM) callers map MFNs directly via `set_foreign_p2m_entry()` (`1356`) without owner check, exposing the concurrent-free TOCTOU race (`X43-0046-04`).
  - Concurrent vCPUs: checked concurrent `XEN_DMOP_destroy_ioreq_server` / `GNTTABOP_set_version(1)` racing `acquire_resource()` (`X43-0046-04`), and concurrent `domain_kill()` racing `memory_exchange()` (`X43-0046-06`).
- Leads produced: `X43-0046-01`, `X43-0046-04`, `X43-0046-05`, `X43-0046-06`.

## k. XSM: privileged operations reachable by a stub domain or driver domain without the right `xsm_*` check
- `populate_physmap()` (`171-172, 209-219`): `do_memory_op()` (`1438`) checks `xsm_memory_adjust_reservation(XSM_TARGET, curr_d, d)` which permits a stub domain targeting its HVM qube (`curr_d->target == d`), and `populate_physmap()` only blocks `d == curr_d` (`212`) without requiring control-domain privilege for `MEMF_populate_on_demand` or enforcing `max_order(curr_d)` (`X43-0046-02`).
- `get_reserved_device_memory()` (`1079-1106`) via `do_memory_op()` (`1838-1863`) and `compat_memory_op()` (`compat/memory.c:382-407`): completely missing XSM/privilege check on toolstack-only `XENMEM_reserved_device_memory_map`, reachable by every unprivileged qube (`X43-0046-03`).
- `construct_memop_from_reservation()` (`1042-1066`): called at `do_memory_op:1425` before `xsm_memory_adjust_reservation` (`1438`), taking `d->vnuma_rwlock` and indexing `d->vnuma->vnode_to_pnode[vnode]` without `array_index_nospec()` on any target `domid` (`X43-0046-07`).
- `xatp_permission_check()` (`1109-1123`): properly restricts `XENMAPSPACE_dev_mmio` to hardware domain targeting itself and enforces `xsm_add_to_physmap(XSM_TARGET)`.
- `acquire_resource()` (`1283`): enforces `xsm_domain_resource_map(XSM_DM_PRIV, d)` (dom0 or stubdom targeting `d`), and `ioreq_server_get_frame()` enforces `s->emulator == current->domain`.
- Leads produced: `X43-0046-02`, `X43-0046-03`, `X43-0046-07`.

## l. Chunk's own XSA history (checking fixed sites and recurring bug classes)
Reviewed all 20 XSAs listed in `xsa-history.tsv` for `xen/common/memory.c`:
- **XSA-29 (`d28573565f35`) & XSA-212 (`938fd2586eb0`)** — guest address range checks in `memory_exchange()`: **fix incomplete** — `memory_exchange()` (`596`) checks `exch.in.extent_start` from `exch.nr_exchanged` without checking chunk alignment, while line `674` reads from `(exch.nr_exchanged >> in_chunk_order) << in_chunk_order` (`X43-0046-05`).
- **XSA-31 (`8f5a6d979097`) & XSA-158 (`4a578b316eb9`)** — limiting guest-specified extent order in memops: **gap at `populate_physmap:171-172, 212`** — `MEMF_populate_on_demand` exempts callers from `max_order(curr_d)` up to `MAX_ORDER` (18) while only excluding `d == curr_d`, letting stub domains bypass `max_order` (`X43-0046-02`).
- **XSA-159 (`eedecb3cf0b2`) & XSA-287 (`3d4868a481ee`)** — `memory_exchange()` error handling and `steal_page` states: **gap at `memory_exchange:830-835`** — `fail:` path frees stolen ownerless pages on dying domain without adjusting `d->tot_pages` or dropping the domain reference, unlike lines `768-788` (`X43-0046-06`).
- **XSA-125 (`c3c756bde3fe`)**: large-page MMIO mappings (`p2m.c`), checked `guest_remove_page:358` rejects `p2m_mmio_direct`.
- **XSA-222 (`b614f642c35d`) & XSA-252 (`d798a0952903`) & XSA-277 (`d80988cfc04e`)**: `guest_remove_page()` return filtering (`455`), no implicit unpin, balanced `put_gfn()` on all paths — verified intact in `r43`.
- **XSA-231 (`2fece3530352`)**: `propagate_node()` `MAX_NUMNODES` check (`541`) — verified intact in `r43`.
- **XSA-276 (`7c7f7e8fba01`) & XSA-334 (`42317dede5be`)**: `acquire_resource()` caller-owned flag removed and RCU unlock path fixed — verified intact, while the unlocked MFN-to-`set_foreign_p2m_entry()` TOCTOU remains (`X43-0046-04`).
- **XSA-346 (`dea460d86957`) & XSA-355 (`9b156bcc3ffc`) & XSA-378 (`753cb68e6530`)**: `iommu_dont_flush_iotlb` suspension in `guest_remove_page()` (`415-425`), `pages[16]` off-by-one (`917`), identity mapping guards — verified intact in `r43`.
- **XSA-502 (`2afa6fea9d9e`)**: vNUMA teardown race — `construct_memop_from_reservation()` takes `read_lock(&d->vnuma_rwlock)` (`1047`), while `vnode_to_pnode[vnode]` still lacks `array_index_nospec()` (`X43-0046-07`).
- **XSA-511 (`ed7e656e6c18`)**: TLB flush ahead of page scrubbing — verified `populate_physmap()` flushes TLB at `306-307` and `r43` lacks `r44`'s `stash_allocation()`.
- **XSA-535 (Qubes patch 507) & XSA-537 (Qubes patch 511)**: present in `r43` (`guest_remove_page:317, 437-449` and `xenmem_add_to_physmap:933-945`) — verified complete on all error and normal paths in `r43`.
- **XSA-550 (2026-12-11, upstream `5bbc5247c3`, stable-4.19 `272fc1e923`)**: **ABSENT from `r43` (4.19.6-9)** — compat `XENMEM_increase_reservation` hits `BUG_ON` on translated guests (`X43-0046-01`).
- Leads produced: `X43-0046-01`, `X43-0046-02`, `X43-0046-04`, `X43-0046-05`, `X43-0046-06`, `X43-0046-07`.
