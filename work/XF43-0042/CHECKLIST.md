# Bug-Class Checklist — Chunk X43-0042 (`xen/arch/x86/mm.c:5524-6779`, tree `r43`)

All 21 functions in `xen/arch/x86/mm.c:5524-6779` were checked against each bug class below.

## a. Sizes, counts, and indices (overflow, truncation, signedness, off-by-one, upper bounds)
- Checked `map_pages_to_xen` (`mm.c:5525-5932`): `nr_mfns` and `virt` are `unsigned long`; 1 GiB skip path (`mm.c:5660-5667`) computes `i <= (1u << 18)` so `i << PAGE_SHIFT` is at most `0x40000000u` (no 32-bit overflow); 2 MiB skip path (`mm.c:5764-5771`) computes `i <= 512` so `i << L1_PAGETABLE_SHIFT` is at most `0x200000u`; superpage branches check `nr_mfns >= (1UL << 18)` (`mm.c:5586`) and `nr_mfns >= (1u << 9)` (`mm.c:5706`) before decrementing.
- Checked `modify_xen_mappings` (`mm.c:5951-6224`): `while ( v < e )` ensures `e - v` does not underflow at `mm.c:6002` and `6060`; callers pass aligned Xen virtual ranges (`dom0`/boot only).
- Checked `__set_fixmap` / `__set_fixmap_x` (`mm.c:6307-6319`): `BUG_ON(idx >= __end_of_fixed_addresses || idx <= FIX_RESERVED)` (`mm.c:6310`) and `BUG_ON(idx >= __end_of_fixed_addresses_x || idx <= FIX_X_RESERVED)` (`mm.c:6317`) bound `idx` (GCC treats enum with non-negative enumerators as unsigned, so negative values also trip `>=`); `flags` (`unsigned long` -> `unsigned int`) only receives internal 24-bit constants.
- Checked `ioremap` / `ioremap_wc` (`mm.c:6326-6361`): `offs = pa & (PAGE_SIZE - 1)`, `nr = PFN_UP(offs + len)`, low-1 MiB check `!((pa + len - 1) >> 20)` (`mm.c:6334`). No untrusted domain controls `pa` or `len` (`subpage_mmio_map_page` passes Xen-registered `entry->mfn` and `PAGE_SIZE`).
- Checked `create_perdomain_mapping` / `destroy_perdomain_mapping` / `free_perdomain_mappings` (`mm.c:6363-6588`): `nr` is bounded within one L3 slot by fixed caller counts (`0`, `16`, `ents`, `PFN_UP(COMPAT_ARG_XLAT_SIZE)`); `free_perdomain_mappings` loops `i < PERDOMAIN_SLOTS` (`3 < 512`).
- Checked `write_32bit_pse_identmap` (`mm.c:6677-6684`): `i < PAGE_SIZE / sizeof(*l2)` (`1024`), `i << 22` fits in `uint32_t`.
- Checked `get_upper_mfn_bound` (`mm.c:6686-6695`): `paddr_bits` is in `[36, 52]`, so `paddr_bits - PAGE_SHIFT` is in `[24, 40]`, and `max_page > 0` prevents underflow on `- 1`.
- Leads produced: none.

## b. Guest-controlled array indices without `array_index_nospec()` / `evaluate_nospec()`
- Checked all array indexing in `mm.c:5524-6779`: `l2t[i]`, `l1t[i]`, `l1t[j]` in `map_pages_to_xen` (`mm.c:5608,5619,5626,5728,5852,5899`) and `modify_xen_mappings` (`mm.c:6153,6197`) use fixed loop bounds `0..511`; `l2_xenmap[l2_table_offset(v)]` and `pl1t[l1_table_offset(v)]` in `modify_xen_mappings_lite` (`mm.c:6265,6287`) are boot-only; `l3tab`/`l2tab`/`l1tab`/`pl1tab` indexing in `*_perdomain_mapping*` (`mm.c:6397-6570`) is dom0-only; `l2[i]` in `write_32bit_pse_identmap` (`mm.c:6682`) uses fixed `0..1023`.
- No guest-controlled array index exists in this chunk. Conditional locking speculation barriers (`L3T_LOCK` at `mm.c:5452-5458`, `spin_lock_if` at `mm.c:5686,5789,5828,5880,6027,6086,6130,6177`) are in place.
- Leads produced: none.

## c. Double fetch and guest-memory copy helpers
- Searched `mm.c:5524-6779` for `copy_from_guest`, `copy_to_guest`, `__copy_*`, and `guest_handle_*`: none occur in this chunk. All functions operate on Xen page tables, fixmaps, per-domain tables, Xen stacks, or Xen globals.
- Leads produced: none.

## d. Locking, lock ordering, RCU, teardown races, and use-after-free
- Checked `map_pages_to_xen` (`mm.c:5525-5932`) and `modify_xen_mappings` (`mm.c:5951-6224`): `L3T_LOCK(current_l3page)` is acquired before reading or writing `*pl3e` (`mm.c:5581,5983`) and held across L2/L1 walks, superpage split/coalesce, `flush_area()`, and `free_xen_pagetable()`. Lock order is strictly `page_lock()` / `vm_lock` / `msix->table_lock` (callers) -> `L3T_LOCK` -> `map_pgdir_lock` (always released before `flush_area()`), and `L3T_LOCK` -> `flush_lock` (inside `flush_area_mask`). No reverse lock path exists; `l3t_lock` leaves IRQs enabled so remote flush IPIs cannot deadlock.
- Checked `free_xen_pagetable` calls in `map_pages_to_xen` (`mm.c:5629,5632,5731,5865,5913`) and `modify_xen_mappings` (`mm.c:6163,6207`): every page-table page is freed strictly after `flush_area()` completes across all online CPUs (and `mm.c:5698,5801,6038,6097` only free an unlinked freshly allocated page if a race occurred).
- Checked `create_perdomain_mapping` / `destroy_perdomain_mapping` / `free_perdomain_mappings` (`mm.c:6363-6588`): invoked only during domain/vCPU creation or post-RCU `arch_domain_destroy` when no vCPU is active.
- Checked `paging_invlpg` (`mm.c:6661-6674`): all callers pass `v == current`, avoiding cross-vCPU races.
- Leads produced: none.

## e. Reference counts and page/mapping leaks
- No `get_page`/`put_page`, `get_domain`/`put_domain`, `rcu_lock_domain_by_id`, or grant-map refcounting occurs in `mm.c:5524-6779`.
- Audited all `map_domain_page` / `__map_domain_page` / `map_l2t_from_l3e` / `map_l1t_from_l2e` pairings with `unmap_domain_page` / `UNMAP_DOMAIN_PAGE` across normal and error paths in `map_pages_to_xen` (`mm.c:5573-5574,5620,5631,5681,5730,5784,5808,5855,5903,5929-5930`), `modify_xen_mappings` (`mm.c:5975-5976,6025,6084,6121,6155,6199,6221-6222`), `modify_xen_mappings_lite` (`mm.c:6302`), `create_perdomain_mapping` (`mm.c:6386,6402,6412,6416,6475,6481`), `destroy_perdomain_mapping` (`mm.c:6522,6533,6536`), and `free_perdomain_mappings` (`mm.c:6572,6581,6585`): all balanced.
- Audited `free_perdomain_mappings` (`mm.c:6561-6587`) against `create_perdomain_mapping` (`mm.c:6426-6466`) and `destroy_perdomain_mapping` (`mm.c:6515-6519`): xenheap vs domheap L1 tables (`is_xen_heap_page`) and `_PAGE_AVAIL0`-tagged leaf pages match without leaks or double frees.
- Leads produced: none.

## f. Error paths leaving state half-updated
- Checked `__set_fixmap` (`mm.c:6307-6312`): `map_pages_to_xen(__fix_to_virt(idx), _mfn(mfn), 1, flags)` returns `int` (`-ENOMEM` when L1 PT allocation fails), which `__set_fixmap` discards (`void`). Because `l2_fixmap` (`x86_64.S:139-149`) statically maps only `l1_fixmap` (`idx = 0..511`), fixmap slots `idx >= 512` (including `FIX_MSIX_IO_RESERV_BASE + 57` through `FIX_MSIX_IO_RESERV_END` under Qubes `CONFIG_XHCI=y`) require dynamic L1 PT allocation on first use. On `-ENOMEM`, `msix_get_fixmap` (`msi.c:93`) returns `idx > 0` with an unmapped fixmap VA and `msix_capability_init` (`msi.c:907`) faults in Xen ring 0. -> **LEAD X43-0042-01**.
- Checked `map_pages_to_xen` (`mm.c:5525-5932`): returns `-ENOMEM` on page-table allocation failure with earlier iterations left mapped; callers handle cleanup (`__vmap` calls `vunmap(va)` at `vmap.c:235`; `vm_alloc` maps 1 page).
- Checked `modify_xen_mappings` (`mm.c:5951-6224`): on `-ENOMEM` (`goto out` at `mm.c:5980,6017,6077`) after modifying earlier PTEs, the trailing `flush_area(NULL, FLUSH_TLB_GLOBAL)` at `mm.c:6214` is bypassed; only dom0/boot callers reach `modify_xen_mappings` under Qubes defaults.
- Checked `memguard_guard_stack` / `memguard_unguard_stack` (`mm.c:6599-6625`): ignore `map_pages_to_xen` return values, but reachable only at boot or dom0 CPU hotplug.
- Checked `create_perdomain_mapping` (`mm.c:6363-6484`): partial allocation on `-ENOMEM` is cleaned up by callers' `destroy_perdomain_mapping` / `free_perdomain_mappings` teardown paths.
- Leads produced: `X43-0042-01`.

## g. Hypercall continuations, preemption, and unbounded work
- None of the 21 functions implement hypercall continuations or guest-controlled loops without bounds.
- Guest-reachable `map_pages_to_xen` paths bound `nr_mfns` to `1` (`map_domain_page_global`, `vm_alloc`), `<= ARRAY_SIZE(hvmemul_ctxt->mfn)` (`hvmemul_map_linear_addr` / `hvmemul_unmap_linear_addr`), or `PFN_UP(sizeof(struct vcpu_guest_context))` (`alloc_vcpu_guest_context`).
- Guest-reachable `__set_fixmap` (1 page), `ioremap` via `subpage_mmio_map_page` (`PAGE_SIZE`), `paging_invlpg`, and `get_upper_mfn_bound` perform O(1) work.
- Leads produced: none.

## h. `ASSERT()`-only checks and guest-reachable `BUG()`/`BUG_ON()`/`domain_crash()`/`panic()`
- Checked every `ASSERT` in `mm.c:5524-6779` (`mm.c:5560,5966-5967,5988,6050,6114,6259-6261,6269,6273,6291,6373-6374,6395,6434,6480,6491-6493`): the only guest-reachable one is `mm.c:5560` (`ASSERT(!mfn_eq(m_, INVALID_MFN))`), which is upheld by `flags & _PAGE_PRESENT ? mfn : _mfn(0)` (`mm.c:5585,5705`) and `flags == PAGE_HYPERVISOR` (`mm.c:5822,5874`).
- Checked every `BUG_ON` in `mm.c:5524-6779`: `mm.c:6310` (`__set_fixmap`) is guarded by `msix_fixmap_alloc()` bounds and `idx < 0` check in `msix_get_fixmap`; `mm.c:6317` (`__set_fixmap_x`) is unreachable (`CONFIG_HYPERV_GUEST=n`). Indirect `BUG_ON`s in `virt_to_xen_l2e` (`mm.c:5398`) and `virt_to_xen_l1e` (`mm.c:5436`) cannot be hit from `map_pages_to_xen` because PSE entries are split under `L3T_LOCK` before calling them.
- Checked `WARN_ON` in `ioremap` (`mm.c:6331`) and `ioremap_wc` (`mm.c:6356`): only Xen-registered MMIO addresses are passed.
- Checked `BUILD_BUG_ON` in `build_assertions` (`mm.c:6708-6765`): compile-time only.
- Leads produced: none.

## i. Uninitialized data copied to a guest
- No structure copies to guests exist in `mm.c:5524-6779`. `get_upper_mfn_bound` returns a single `unsigned long` converted to a bit count in `cpuid_hypervisor_leaves` (`traps.c:1184`). All newly allocated pages in `create_perdomain_mapping` are cleared via `clear_page` / `clear_domain_page` (`mm.c:6382,6406,6448,6460`).
- Leads produced: none.

## j. 32-bit compat translation, PV/HVM/PVH differences, and other vCPUs
- Checked `paging_invlpg` (`mm.c:6661-6674`): handles PV (`flush_tlb_one_local`) and HVM/PVH (`hap_invlpg` + `hvm_invlpg` -> `vmx_invlpg`/`svm_invlpg`) uniformly after `is_canonical_address(linear)` (32-bit guest linear addresses zero-extend to canonical 64-bit addresses; LA57 is not supported). Operates only on `current`.
- Checked `get_upper_mfn_bound` (`mm.c:6686-6695`): CPUID leaf `0x40000005` is restricted to PV domains (`!is_hvm_domain(d)` at `traps.c:1181`), matching PV MFN exposure.
- Checked `create_perdomain_mapping` / `destroy_perdomain_mapping` compat usage (`setup_compat_arg_xlat` / `free_compat_arg_xlat`): dom0 create/destroy only.
- Leads produced: none.

## k. XSM checks and stub/driver domain privilege boundaries
- No `xsm_*` hooks live inside `mm.c:5524-6779`; access control is enforced in callers.
- Checked `scope.tsv` reachability note against this chunk: `scope.tsv` labels the whole `xen/arch/x86/mm.c` file class G ("XENMEM_* and MMU hypercalls, p2m, page references and HAP for every qube; XENMEM_access_op only from the stub domain on its target; altp2m, PoD and nested p2m are off unless configured"). Within lines 5524-6779, 5 functions are reachable by untrusted domains (`map_pages_to_xen`, `__set_fixmap`, `ioremap`, `paging_invlpg`, `get_upper_mfn_bound`), 15 are boot/dom0-only, and 1 is not built. Specifically, `__set_fixmap` is reached by a PV stub domain via `PHYSDEVOP_map_pirq` (`xsm_map_domain_pirq(XSM_DM_PRIV, d)` at `physdev.c:108`) on its target domain with a passed-through PCI device; `ioremap` is reached on first write to a Xen-registered subpage-RO MMIO page (`subpage_mmio_map_page`, Qubes patch 301).
- Leads produced: none (XSM checks themselves match Xen's intended device-model boundary; the `__set_fixmap` failure-handling defect is tracked under class `f` as `X43-0042-01`).

## l. Chunk's own XSA history
- `xsa-history.tsv` lists `-` for `xen/arch/x86/mm.c`, so upstream git history in `/srv/qubes-lab/repos/xen` was checked directly.
- XSA-345 (`1ce75e99d7`, "x86/mm: Prevent some races in hypervisor mapping updates") introduced per-L3 `L3T_LOCK` serialization in `map_pages_to_xen` and `modify_xen_mappings`. Re-checked every read/write of `*pl3e`/`*pl2e`/`*pl1e` and every `free_xen_pagetable` call in `map_pages_to_xen` (`mm.c:5581-5928`) and `modify_xen_mappings` (`mm.c:5983-6220`): `L3T_LOCK` is held consistently across all walks, updates, flushes, and frees.
- XSA-453 (`03cf7ca23e`, `42a572a38e`, CVE-2024-2193) added `block_lock_speculation()` to `l3t_lock()`, `L3T_LOCK()`, and `spin_lock_if()`. Verified all conditional lock acquisitions in `map_pages_to_xen` (`mm.c:5581,5686,5789,5828,5880`) and `modify_xen_mappings` (`mm.c:5983,6027,6086,6130,6177`) use `L3T_LOCK` or `spin_lock_if`.
- XSA-402 (`ae09597da3`, CVE-2022-26363) removed directmap cacheability changes (`update_xen_mappings`); confirmed no directmap cacheability manipulation remains in this chunk.
- Leads produced: none.
