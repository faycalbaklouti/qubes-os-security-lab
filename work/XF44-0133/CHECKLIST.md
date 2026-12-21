# Bug-Class Checklist — Chunk X44-0133 (`xen/common/memory.c:1401-2164`, tree `r44`)

## a. Sizes, counts and indices from a guest: overflow, truncation, signedness, off-by-one, missing upper bound

- `acquire_resource()` (`xen/common/memory.c:1429-1431, 1449-1479, 1521-1525`):
  - `xmar.frame` (`uint64_t`) and `xmar.nr_frames` (`uint32_t`) are checked by `(xmar.frame >> 32) || ((xmar.frame + xmar.nr_frames) >> 32)` (`:1429-1430`). Because `xmar.frame + xmar.nr_frames` is evaluated in `uint64_t` after confirming `xmar.frame <= UINT32_MAX`, the addition cannot wrap 64 bits and rejects any `frame + nr_frames > UINT32_MAX`.
  - When `frame_list` is NULL, `xmar.nr_frames || start_extent` is rejected (`:1449`).
  - When `frame_list` is non-NULL, `start_extent >= xmar.nr_frames || xmar.nr_frames > (UINT_MAX >> MEMOP_EXTENT_SHIFT)` (`:1463-1464`) rejects `nr_frames == 0` (since `start_extent` is `unsigned long`), out-of-range continuations, and counts that cannot fit in the continuation `cmd` encoding.
  - Each loop stride clamps `todo = MIN(ARRAY_SIZE(mfn_list), xmar.nr_frames)` (`32`, `:1478`) and checks `done == 0 || done > todo` (`:1487`).
- `do_memory_op()` — `XENMEM_increase_reservation`, `XENMEM_decrease_reservation`, `XENMEM_populate_physmap` (`xen/common/memory.c:1561-1632`):
  - Checks `reservation.nr_extents > (UINT_MAX >> MEMOP_EXTENT_SHIFT)` (`:1568`) and `start_extent >= reservation.nr_extents` (`:1571`) before truncating `nr_extents` and `start_extent` into `unsigned int` fields of `struct memop_args` (`:1177, :1585`).
  - In `populate_physmap()` (`xen/common/memory.c:242-244`), setting `XENMEMF_populate_on_demand` (`:1588-1590`) raises the `extent_order` bound from `max_order(curr_d)` (`9` for DomU and PV64 stub domains) to `MAX_ORDER` (`18` on x86_64, `262,144` 4 KiB pages per extent) without requiring a control-domain caller.
- `do_memory_op()` — `XENMEM_add_to_physmap` and `XENMEM_add_to_physmap_batch` (`xen/common/memory.c:1694-1698, 1734-1739`):
  - `BUILD_BUG_ON` checks that `uint16_t` `size` fits in `UINT_MAX >> MEMOP_EXTENT_SHIFT`, and `start_extent != (typeof(xatp.size))start_extent` rejects `start_extent > UINT16_MAX` with `-EDOM`.
- `do_memory_op()` — `XENMEM_get_vnumainfo` (`xen/common/memory.c:1887-1962`):
  - Compares guest `topology.nr_vnodes`, `topology.nr_vcpus`, `topology.nr_vmemranges` against domain values (`:1896-1898`), allocates temporary arrays sized from `dom_vnodes`, `dom_vranges`, `dom_vcpus` using `xvmalloc_array(unsigned int, dom_vnodes, dom_vnodes)` and `xmalloc_array(...)` (`:1913-1915`, bounded at creation by `vnuma_alloc()` in `xen/common/domctl.c:186-189`), and re-checks dimensions after re-taking `d->vnuma_rwlock` (`:1943-1950`).
- `do_memory_op()` — `XENMEM_reserved_device_memory_map` (`xen/common/memory.c:1995-2020`):
  - Checks `start_extent` (`:1999`), `guest_handle_okay(grdm.map.buffer, grdm.map.nr_entries)` (`:2003`), and `grdm.map.flags & ~XENMEM_RDM_ALL` (`:2006`); callback `get_reserved_device_memory()` (`:1240`) writes to `grdm->map.buffer` only while `grdm->used_entries < grdm->map.nr_entries`.
- `clear_domain_page()`, `copy_domain_page()`, `destroy_ring_for_helper()`, `check_get_page_from_gfn()`, `prepare_ring_for_helper()` (`xen/common/memory.c:2037-2154`):
  - Operate on single `mfn_t` / `gfn_t` page arguments with no guest-supplied sizes or array counts.
- Leads produced: `X44-0133-02`

## b. Guest-controlled array indices without `array_index_nospec()` or `evaluate_nospec()`

- Checked all array indexing in `xen/common/memory.c:1401-2164`:
  - `acquire_resource()` (`:1477, 1502, 1508-1511`): `mfn_list[32]` and `gfn_list[32]` are stack arrays indexed by `0 <= i < done <= todo <= 32`, where `done` is returned by `_acquire_resource()`.
  - `do_memory_op()` (`:1559, 1604, 1671`): switch statements on `op = cmd & MEMOP_CMD_MASK`; no guest-indexed hypervisor lookup table appears in `1401-2164` (`vnode` indexing in `construct_memop_from_reservation()` is at `:1198-1205`, outside this chunk; XSM checks `xsm_default_action` use `evaluate_nospec` in `xen/include/xsm/dummy.h:85, 90, 94`).
  - `clear_domain_page()`, `copy_domain_page()`, `destroy_ring_for_helper()`, `check_get_page_from_gfn()`, `prepare_ring_for_helper()`: no array indexing.
- Leads produced: none

## c. Guest memory read twice (double fetch), unchecked handles, `__copy_*` vs `copy_*`, `guest_handle_okay`

- `acquire_resource()` (`xen/common/memory.c:1414, 1453, 1470, 1497, 1505`):
  - Copies `xen_mem_acquire_resource_t` once into stack `xmar` via `copy_from_guest(&xmar, arg, 1)` (`:1414`).
  - `__copy_field_to_guest(arg, &xmar, nr_frames)` (`:1453`) writes back to the `arg` handle already validated by `copy_from_guest(&xmar, arg, 1)` at `:1414`.
  - `copy_to_guest(xmar.frame_list, mfn_list, done)` (`:1497`) and `copy_from_guest(gfn_list, xmar.frame_list, done)` (`:1505`) perform full `guest_handle_okay` checks on each batch after `guest_handle_add_offset`. On continuation, `xmar` is re-copied once into fresh stack storage and re-validated in full.
- `do_memory_op()`:
  - Reservation ops (`:1564`), stat ops (`:1657`), `add_to_physmap` (`:1700`), `add_to_physmap_batch` (`:1741`), `remove_from_physmap` (`:1779`), `claim_pages` (`:1821`), `get_vnumainfo` (`:1862`), and `reserved_device_memory_map` (`:2002`) each copy their top-level request struct once into local stack variables via `copy_from_guest(..., arg, 1)`.
  - In `XENMEM_get_vnumainfo`: `__copy_to_guest(arg, &topology, 1)` (`:1908, :1983`) reuses `arg` already validated by `copy_from_guest(&topology, arg, 1)` at `:1862`; the three sub-handles `topology.vmemrange.h`, `topology.vdistance.h`, and `topology.vcpu_to_vnode.h` use full checking `copy_to_guest()` (`:1967-1977`).
  - In `XENMEM_reserved_device_memory_map`: `guest_handle_okay(grdm.map.buffer, grdm.map.nr_entries)` is checked upfront (`:2003`) before `get_reserved_device_memory()` uses `__copy_to_guest_offset(grdm->map.buffer, grdm->used_entries, &rdm, 1)` for `grdm->used_entries < grdm->map.nr_entries` (`:1240-1248`), and `__copy_to_guest(arg, &grdm.map, 1)` (`:2016`) writes to `arg` validated at `:2002`.
- Leads produced: none

## d. Locking: missing lock, wrong order, lock dropped while state reused later, RCU, teardown races, use after free

- `acquire_resource()` (`xen/common/memory.c:1433-1546`):
  - Holds RCU lock on remote domain `d` via `rcu_lock_remote_domain_by_id(xmar.domid, &d)` across all resource operations and unlocks at `out:` (`:1545`). Callees `gnttab_acquire_resource()` and `ioreq_server_get_frame()` acquire `grant_write_lock(gt)` and `d->ioreq_server.lock` respectively.
- `do_memory_op()` — `XENMEM_get_vnumainfo` (`xen/common/memory.c:1878-1964`):
  - Drops `read_lock(&d->vnuma_rwlock)` at `:1911` before `xvmalloc_array` / `xmalloc_array` (`:1913-1915`), then re-acquires `read_lock(&d->vnuma_rwlock)` at `:1925`, re-checks `!d->vnuma` (`:1931-1937`, XSA-502 fix for concurrent `domain_kill()` -> `vnuma_replace(d, NULL)`), and re-checks `dom_vnodes < d->vnuma->nr_vnodes || dom_vranges < d->vnuma->nr_vmemranges || dom_vcpus < d->max_vcpus` (`:1943-1950`, returning `-EAGAIN` if `XEN_DOMCTL_setvnumainfo` replaced `d->vnuma` with larger arrays) before updating `dom_*` and copying into `tmp.*`.
- `do_memory_op()` — all domain-lookup branches (`:1574-1617, 1660-1685, 1707-1720, 1748-1761, 1782-1805, 1833-1845, 1868-1986`):
  - Pair `rcu_lock_domain_by_any_id` / `rcu_lock_domain_by_id` with `rcu_unlock_domain(d)` on every return path.
- `do_memory_op()` — `XENMEM_reserved_device_memory_map` (`xen/common/memory.c:2010-2011` -> `xen/drivers/passthrough/amd/iommu_map.c:715-717`):
  - Acquires and releases the global `pcidevs_lock()` inside an unpreempted `ivrs_bdf_entries` loop reachable by any unprivileged qube because `XENMEM_reserved_device_memory_map` lacks a privilege check.
- `destroy_ring_for_helper()` and `prepare_ring_for_helper()` (`xen/common/memory.c:2055-2066, 2124-2154`):
  - Callers `hvm_map_ioreq_gfn()` / `hvm_unmap_ioreq_gfn()` serialize under `d->ioreq_server.lock` (`xen/common/ioreq.c:752-786`); `vm_event_enable()` / `vm_event_disable()` serialize under `domctl_lock` (and `CONFIG_VM_EVENT` is off in Qubes `xen/.config`).
- Leads produced: `X44-0133-01`

## e. Reference counts: `get_page`/`put_page`, `get_domain`/`put_domain`, RCU domain locks, grant map counts, error-path leaks/underflows

- `acquire_resource()` (`xen/common/memory.c:1508-1515`):
  - For translated callers (`paging_mode_translate(currd)`), `set_foreign_p2m_entry()` -> `p2m_entry_modify()` (`xen/arch/x86/include/asm/p2m.h:1065-1077`) takes `page_get_owner_and_reference()` and increments `p2m->nr_foreign` for each successfully installed entry; if iteration `i > 0` fails, already-installed entries remain in `currd`'s P2M with their page references tracked in `p2m->nr_foreign` (released on `XENMEM_remove_from_physmap` or `relinquish_p2m_mapping`), and `rc = -EIO` notifies the caller per ABI (`public/memory.h:683-685`).
- `do_memory_op()` — `XENMEM_remove_from_physmap` (`xen/common/memory.c:1795-1803`):
  - `get_page_from_gfn(d, xrfp.gpfn, NULL, P2M_ALLOC)` takes a temporary reference on `page` (requiring `p2m_entry_modify` at `p2m.h:1097-1101` to see `count >= 2` when dropping a foreign P2M entry's reference), calls `guest_physmap_remove_page()`, and drops the temporary reference via `put_page(page)` at `:1800`.
- `check_get_page_from_gfn()` (`xen/common/memory.c:2078-2122`):
  - Calls `put_page(page)` if `page` is non-NULL on all three early-return branches (`p2m_is_paging` `:2090-2091`, `p2m_is_shared` `:2100-2101`, `p2mt == p2m_mmio_direct` `:2109-2110`) and transfers ownership of the reference to `*page_p` on `return 0` (`:2120-2121`).
- `prepare_ring_for_helper()` and `destroy_ring_for_helper()` (`xen/common/memory.c:2055-2066, 2124-2154`):
  - `prepare_ring_for_helper()` takes a page ref via `check_get_page_from_gfn` (`:2133`), takes a `PGT_writable_page` type ref via `get_page_type` (`:2137`, calling `put_page(page)` on failure at `:2139`), and maps globally via `__map_domain_page_global(page)` (`:2143`, calling `put_page_and_type(page)` on failure at `:2146`).
  - `destroy_ring_for_helper()` unmaps `va` via `unmap_domain_page_global(va)` (`:2062`), drops both refs via `put_page_and_type(page)` (`:2063`), and sets `*_va = NULL` (`:2064`).
- Leads produced: none

## f. Error paths that leave state half-updated

- `acquire_resource()` (`xen/common/memory.c:1508-1519`):
  - Partial `set_foreign_p2m_entry()` batch failure leaves `0..i-1` valid foreign P2M entries installed with balanced `nr_foreign` and page refcounts, converts `rc` to `-EIO` (`:1513-1514`), and unlocks RCU at `out:`.
- `do_memory_op()` — `XENMEM_get_vnumainfo` (`xen/common/memory.c:1913-1991`):
  - Initializes all three pointers `tmp.vdistance`, `tmp.vmemrange`, `tmp.vcpu_to_vnode` before checking for `NULL` (`:1913-1919`), so `vnumainfo_out:` safely calls `xvfree(tmp.vdistance)`, `xfree(tmp.vmemrange)`, `xfree(tmp.vcpu_to_vnode)` regardless of which allocation or `copy_to_guest` failed.
- `prepare_ring_for_helper()` (`xen/common/memory.c:2124-2154`):
  - Only writes `*_va` and `*_page` after all three steps succeed (`:2150-2151`); on failure in `hvm_map_ioreq_gfn()` (`xen/arch/x86/hvm/ioreq.c:168-169`), `iorp->va` is still `NULL`, so `hvm_unmap_ioreq_gfn()` skips `destroy_ring_for_helper` (`va == NULL`) and frees only `iorp->gfn`.
- Leads produced: none

## g. Hypercall continuations and preemption: guest-controlled counters, progress, unbounded work without preemption

- `acquire_resource()` (`xen/common/memory.c:1463-1470, 1521-1540`):
  - Processes at most 32 frames per iteration, advances `start_extent += done`, checks `done < todo || (xmar.nr_frames && hypercall_preempt_check())`, and encodes `start_extent << MEMOP_EXTENT_SHIFT` into `__HYPERVISOR_memory_op` continuation.
- `do_memory_op()` — `XENMEM_populate_physmap` (`xen/common/memory.c:1588-1631` -> `populate_physmap()` `:242-289` -> `guest_physmap_mark_populate_on_demand()` `xen/arch/x86/mm/p2m-pod.c:1395-1416`):
  - Preemption in `populate_physmap()` (`:271`) is checked only once per extent `i`. When a PV64 stub domain sets `XENMEMF_populate_on_demand` with `extent_order = MAX_ORDER` (`18` on x86_64) and an odd GFN, `guest_physmap_mark_populate_on_demand()` computes `chunk_order = ffsl(gfn | left) - 1 = 0` once before its `do ... while` loop and runs `262,144` (`2^18`) 4 KiB `mark_populate_on_demand()` calls inside a single extent with no `hypercall_preempt_check()`.
- `do_memory_op()` — `XENMEM_add_to_physmap` and `XENMEM_add_to_physmap_batch` (`xen/common/memory.c:1718-1727, 1759-1768`):
  - Reject `start_extent > UINT16_MAX`, advance progress by at least 1 per iteration in `xenmem_add_to_physmap` (`:1043-1049`, capped to 16 pages when `extra.ppage` is active) and `xenmem_add_to_physmap_batch` (`:1163-1164`), and re-encode `rc << MEMOP_EXTENT_SHIFT`.
- `do_memory_op()` — `XENMEM_reserved_device_memory_map` (`xen/common/memory.c:1995-2020` -> `xen/drivers/passthrough/amd/iommu_map.c:702-766`):
  - `amd_iommu_get_reserved_device_memory()` loops `for ( bdf = 0; bdf < ivrs_bdf_entries; ++bdf )` (up to `65,536` BDFs in segment 0) with no preemption check, taking and releasing `pcidevs_lock()` on every BDF where `ivrs_mappings[bdf].iommu == NULL`.
- All non-continuable sub-ops in `do_memory_op()` (`XENMEM_exchange` `:1635`, `XENMEM_maximum_ram_page` `:1642`, stat ops `:1654`, `XENMEM_remove_from_physmap` `:1776`, `XENMEM_claim_pages` `:1818`, `XENMEM_get_vnumainfo` `:1855`, `XENMEM_reserved_device_memory_map` `:1999`) reject non-zero `start_extent` with `-EINVAL`.
- Leads produced: `X44-0133-01`, `X44-0133-02`

## h. Checks that exist only as `ASSERT()`, and `BUG()`, `BUG_ON()`, `domain_crash()` or `panic()` paths a guest can reach

- `acquire_resource()` (`xen/common/memory.c:1487-1492`):
  - `if ( done == 0 || done > todo ) { ASSERT_UNREACHABLE(); rc = -EINVAL; goto out; }` has a runtime `if` guard; `_acquire_resource()` callees return `-errno` or `[1, todo]`.
- `do_memory_op()` (`xen/common/memory.c:1680, 1933`):
  - `ASSERT(op == XENMEM_maximum_gpfn)` (`:1680`) is inside a 3-case outer `switch` after the other two cases were handled.
  - `ASSERT(d->is_dying)` (`:1933`) when `!d->vnuma` after re-locking `d->vnuma_rwlock`: `XEN_DOMCTL_setvnumainfo` replaces `d->vnuma` only with a non-NULL `vnuma` pointer (`domctl.c:896-912`), while `domain_kill()` sets `d->is_dying = DOMDYING_dying` before calling `vnuma_replace(d, NULL)` (`domain.c:1320-1323`).
- `check_get_page_from_gfn()` (`xen/common/memory.c:2107-2113`):
  - Returns `-EPERM` when `p2mt == p2m_mmio_direct`. Two callers, `get_paged_frame()` (`xen/common/grant_table.c:505-520`) and `hvmemul_acquire_page()` (`xen/arch/x86/hvm/emulate.c:496-510`), switch on the return value expecting only `{0, -EAGAIN, -EINVAL}` and place `ASSERT_UNREACHABLE()` in `default:` before falling through to `case -EINVAL:`. A driver domain (`sys-net`, `sys-usb`) with `p2m_mmio_direct` BAR pages can trigger `-EPERM` via grant table operations or HVM MMIO string instruction emulation (or any HVM guest via its APIC access page GFN `0xfee00` on Intel), hitting `ASSERT_UNREACHABLE()` on debug builds (`CONFIG_DEBUG=y`); in Qubes' release hypervisor (`# CONFIG_DEBUG is not set`), `ASSERT_UNREACHABLE()` expands to `do { } while (0)`.
- Leads produced: `X44-0133-03`

## i. Data copied to a guest that wasn't fully initialised (padding, partial structures)

- `acquire_resource()` (`xen/common/memory.c:1453, 1497`):
  - `__copy_field_to_guest(arg, &xmar, nr_frames)` copies only the 4-byte `uint32_t nr_frames` field; `copy_to_guest(xmar.frame_list, mfn_list, done)` copies `done` elements initialized by `_acquire_resource()`.
- `do_memory_op()` — `XENMEM_get_vnumainfo` (`xen/common/memory.c:1862, 1908, 1956-1983`):
  - `topology` is populated by `copy_from_guest(&topology, arg, 1)` at `:1862`, so any padding bytes inside `topology` originate from the caller's own buffer before `__copy_to_guest(arg, &topology, 1)` at `:1908` or `:1983`.
  - `tmp.vmemrange`, `tmp.vdistance`, and `tmp.vcpu_to_vnode` are `memcpy`-filled in full from `d->vnuma` (`:1956-1961`), which was populated by dom0 via `XEN_DOMCTL_setvnumainfo` (`xen_vmemrange_t` consists of `uint64_t start, end; unsigned int flags, nid;`, 24 bytes with no unnamed padding).
- `do_memory_op()` — `XENMEM_reserved_device_memory_map` (`xen/common/memory.c:1242-1248, 2002, 2016`):
  - `grdm.map` is populated by `copy_from_guest(&grdm.map, arg, 1)` at `:2002` before `__copy_to_guest(arg, &grdm.map, 1)` at `:2016`.
  - `struct xen_reserved_device_memory rdm = { .start_pfn = start, .nr_pages = nr };` (`:1242-1244`) has two 8-byte fields (`xen_pfn_t`, `xen_ulong_t`) with zero padding bytes.
- Leads produced: none

## j. 32-bit compat translation; differences between PV, HVM and PVH paths; state of other vCPUs

- Checked `hvm_memory_op()` (`xen/arch/x86/hvm/hypercall.c:22-38`) and `compat_memory_op()` (`xen/common/compat/memory.c:57-746`):
  - `hvm_memory_op()` blocks only `XENMEM_machphys_mapping` (`:28-29`) and forwards all other sub-ops to `do_memory_op()` (64-bit HVM/PVH vCPU) or `compat_memory_op()` (32-bit HVM/PVH vCPU when `current->hcall_compat` is set).
  - `compat_memory_op()` handles `XENMEM_reserved_device_memory_map` directly (`xen/common/compat/memory.c:382-407`) without calling `do_memory_op()`, duplicating the same missing XSM / privilege check as `do_memory_op()` (`xen/common/memory.c:1995-2020`). Note also a minor divergence between the two callbacks: native `get_reserved_device_memory()` (`xen/common/memory.c:1237-1238`) skips incrementing `used_entries` when `!nr`, whereas compat `get_reserved_device_memory()` (`xen/common/compat/memory.c:27-54`) lacks `if ( !nr ) return 1;` and increments `used_entries` for `amd_iommu_get_reserved_device_memory()`'s `func(0, 0, sbdf.sbdf, ctxt)` probe calls (`iommu_map.c:725, 733`).
  - `compat_memory_op()` marshals `XENMEM_acquire_resource` through the per-vCPU compat xlat buffer (`compat/memory.c:410-476, 628-677`), capping each native call to `xlat_max_frames` and zeroing the continuation bits passed to `do_memory_op` (`cmd &= MEMOP_CMD_MASK`, `:444`) to avoid double-accounting `start_extent`.
  - In `acquire_resource()` (`xen/common/memory.c:1495-1516`), `!paging_mode_translate(currd)` (PV64 stub domain) receives resource MFNs via `copy_to_guest`, whereas `paging_mode_translate(currd)` (HVM/PVH) reads target GFNs via `copy_from_guest` and installs `p2m_map_foreign` entries via `set_foreign_p2m_entry()`.
- Checked `scope.tsv` reachability note for `xen/common/memory.c` against `r44`:
  - `scope.tsv` states `"XENMEM_access_op only from the stub domain on its target"`, whereas in the Qubes x86 config `CONFIG_VM_EVENT` is unset (`xen/.config`), so `mem_access_memop()` (`xen/include/xen/mem_access.h:101-106`) compiles to an inline stub returning `-ENOSYS` for all callers including stub domains.
  - `scope.tsv` states `"altp2m, PoD and nested p2m are off unless configured"`, whereas a PV64 stub domain can invoke `XENMEM_populate_physmap` with `XENMEMF_populate_on_demand` on its HVM target domain (`xen/common/memory.c:1588-1596`) when the HVM target has no passthrough devices, creating PoD P2M entries even when PoD was never configured by the toolstack.
- Leads produced: `X44-0133-01`, `X44-0133-02`

## k. XSM: privileged operation that a stub domain or driver domain reaches without the right `xsm_*` check

- Checked XSM hooks across every `do_memory_op()` case and `acquire_resource()` (`xen/common/memory.c:1402-2035`) against `xen/include/xsm/dummy.h`:
  - `acquire_resource()` (`:1437`): `xsm_domain_resource_map(XSM_DM_PRIV, d)` — allows dom0 and `curr_d->target == d` (stub domain on its target).
  - `XENMEM_increase_reservation`, `XENMEM_decrease_reservation`, `XENMEM_populate_physmap` (`:1592`): `xsm_memory_adjust_reservation(XSM_TARGET, curr_d, d)` — allows self, dom0, and `curr_d->target == d` (stub domain on its target). When `XENMEMF_populate_on_demand` is set (`:1588-1590`), no `XSM_PRIV` / `is_control_domain(curr_d)` check is enforced, letting a PV64 stub domain invoke PoD at `MAX_ORDER` on its HVM target (`d != curr_d`).
  - `XENMEM_maximum_ram_page` (`:1641-1646`): no XSM check; documented in `xen/include/public/memory.h:127-132` as an unprivileged guest query returning `max_page` (though `hvm_memory_op()` does not filter it out for HVM/PVH guests, unlike `XENMEM_machphys_mapping`).
  - `XENMEM_current_reservation`, `XENMEM_maximum_reservation`, `XENMEM_maximum_gpfn` (`:1664`): `xsm_memory_stat_reservation(XSM_TARGET, curr_d, d)`.
  - `XENMEM_add_to_physmap`, `XENMEM_add_to_physmap_batch` (`:1711, :1752` -> `:1257-1271`): `xatp_permission_check()` restricts `XENMAPSPACE_dev_mmio` to `is_hardware_domain(d) && d == current->domain` and calls `xsm_add_to_physmap(XSM_TARGET, current->domain, d)`.
  - `XENMEM_remove_from_physmap` (`:1786-1788`): requires `paging_mode_translate(d)` and `xsm_remove_from_physmap(XSM_TARGET, curr_d, d)`.
  - `XENMEM_claim_pages` (`:1837`): `xsm_claim_pages(XSM_PRIV, d)` — dom0 only.
  - `XENMEM_get_vnumainfo` (`:1871`): `xsm_get_vnumainfo(XSM_TARGET, d)`.
  - `XENMEM_reserved_device_memory_map` (`:1995-2020`, plus `compat/memory.c:382-407`): guarded in `xen/include/public/memory.h:580-614` by `#if defined(__XEN__) || defined(__XEN_TOOLS__)` for toolstack use, yet has no `xsm_*` call and no `is_control_domain` / `is_hardware_domain` check, making it callable by every HVM, PVH, stub, and driver domain.
- Leads produced: `X44-0133-01`, `X44-0133-02`

## l. The chunk's own XSA history: same class of bug again in this chunk, including completeness at fixed sites

- Checked all 20 XSAs listed in `xsa-history.tsv` for `xen/common/memory.c` (`XSA-29, 31, 125, 158, 159, 212, 222, 231, 252, 276, 277, 287, 334, 346, 355, 378, 502, 511, 535, 537`):
  - **XSA-31 (`8f5a6d9790`) & XSA-158 (`4a578b316e`, `extent_order` caps in memops)**: XSA-158 capped `extent_order` to `max_order(current->domain)` (`9` for DomU/stubdom) across reservation/exchange memops, but left `a->memflags & MEMF_populate_on_demand ? MAX_ORDER : max_order(curr_d)` in `populate_physmap()` (`:242-244`), while `do_memory_op()` (`:1588-1596`) permits `XENMEMF_populate_on_demand` under `XSM_TARGET` (which includes PV64 stub domains). The XSA-158 fix is therefore incomplete for stub domains targeting non-passthrough HVM qubes.
  - **XSA-276 (`7c7f7e8fba`, `acquire_resource` caller-owned flag & `pad` check)** and **XSA-334 (`42317dede5`, `acquire_resource` early return skipping `rcu_unlock_domain`)**: Checked `acquire_resource()` (`:1402-1548`). `arch_acquire_resource_check(currd)` (`:1411`), `copy_from_guest` (`:1414`), `xmar.pad != 0` (`:1417`), and `xmar.frame` overflow checks (`:1429-1431`) all run before `rcu_lock_remote_domain_by_id()` (`:1433`), and every path after `:1435` jumps to `out: rcu_unlock_domain(d);` (`:1544-1545`).
  - **XSA-378 (`753cb68e65`, `p2m_mmio_direct` guard in `check_get_page_from_gfn`)**: Added `if ( p2mt == p2m_mmio_direct ) { ... return -EPERM; }` at `xen/common/memory.c:2107-2113`, but did not update callers `get_paged_frame()` (`xen/common/grant_table.c:515`) and `hvmemul_acquire_page()` (`xen/arch/x86/hvm/emulate.c:506`), leaving `default: ASSERT_UNREACHABLE();` reachable on `-EPERM` in debug builds.
  - **XSA-502 (`2afa6fea9d`, `XENMEM_get_vnumainfo` race with `domain_kill` freeing `d->vnuma`)**: Checked `xen/common/memory.c:1878-1964`. After dropping and re-acquiring `read_lock(&d->vnuma_rwlock)` across allocations (`:1911-1925`), `:1931-1937` re-checks `if ( !d->vnuma )` and `:1943-1955` re-checks and reloads `dom_vnodes`, `dom_vranges`, and `dom_vcpus` under the lock before `memcpy`.
  - Remaining XSAs in `xen/common/memory.c` (`XSA-29, 125, 159, 212, 222, 231, 252, 277, 287, 346, 355, 511, 535, 537`) touch functions outside lines `1401-2164` (`populate_physmap`, `guest_remove_page`, `decrease_reservation`, `memory_exchange`, `xenmem_add_to_physmap`, `construct_memop_from_reservation`); checked `XENMEM_remove_from_physmap` (`:1795-1804`) for XSA-535 page-lifetime ordering (`get_page_from_gfn` reference is held across `guest_physmap_remove_page` and released via `put_page(page)` after P2M unlock/flush).
- Leads produced: `X44-0133-02`, `X44-0133-03`
