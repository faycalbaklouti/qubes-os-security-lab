# Bug-Class Checklist — X43-0043 (`xen/arch/x86/mm/p2m-pt.c:1-1187`, tree `r43`)

Reachability check against `scope.tsv`:
- `scope.tsv` says: `memory ops: XENMEM_* and MMU hypercalls, p2m, page references and HAP for every qube; XENMEM_access_op only from the stub domain on its target; altp2m, PoD and nested p2m are off unless configured`.
- Verification against `r43` code (`xen/arch/x86/mm/p2m-basic.c:37-47`, `xen/arch/x86/mm/p2m-pt.c:792-793,1168-1185`, `xen/.config`):
  1. `p2m-pt.c` is active only for HVM and PVH qubes (`is_hvm_domain(d)` true) on **AMD SVM (NPT)** hosts; Intel VMX hosts use `p2m-ept.c` (`p2m-basic.c:43-46`) and `CONFIG_SHADOW_PAGING` is disabled in Qubes `xen/.config`.
  2. `XENMEM_access_op` (`p2m_access_t` enforcement) is not implemented in `p2m-pt.c` (`p2m-pt.c:792-793`, always returns `p2m_access_rwx`).
  3. A PV64 stub domain reaches `p2m-pt.c` on its target HVM qube via `XEN_DMOP_set_mem_type`, `XEN_DMOP_map_mem_type_to_ioreq_server`, `XEN_DMOP_track_dirty_vram`, `HVMOP_get_mem_type`, and `XENMEM_*` memory ops (`XSM_TARGET` / `XSM_DM_PRIV` under dummy XSM).
  4. `p2m_pt_init()` is only called during dom0 domain creation (`p2m-basic.c:46`), and `p2m_pt_audit_p2m()` is compiled out (`#if P2M_AUDIT`, `CONFIG_DEBUG=n`).

---

## (a) Sizes, counts and indices from a guest: overflow, truncation, signedness, off-by-one, missing upper bound

Checked:
- `p2m_find_entry()` (`p2m-pt.c:169-184`): `u32 index; index = *gfn_remainder >> shift;` truncates bits `[63:59]` when `shift == 27` (L4) before `if ( index >= max )`. In `r43`, `0512-xsa538.patch` added `if ( gfn >> (L4_PAGETABLE_SHIFT + PAGETABLE_ORDER - PAGE_SHIFT) ) return -EINVAL;` (`p2m-pt.c:597-598`, rejecting `gfn >= 2^36`) in `p2m_pt_set_entry()`. Checked all other callers of `p2m_find_entry()`:
  - `do_recalc()` (`p2m-pt.c:404,468`): reached from `p2m_pt_set_entry:618` (`gfn < 2^36`), `p2m_pt_handle_deferred_changes:530` (`PFN_DOWN(gpa) < 2^52 < 2^59`), and `finish_type_change()` (`p2m.c:966`, clamped to `max_mapped_pfn < 2^36`).
  - `p2m_pt_set_recalc_range()` (`p2m-pt.c:335,354,356`): reached only via `p2m_pt_change_entry_type_range()` <- `change_type_range()` (`p2m.c:851-885`, clamped to `max_pfn < 2^36`).
  - `p2m_next_level()` (`p2m-pt.c:224`): reached only from the three callers above.
  - Also checked `*gfn_remainder &= (1 << shift) - 1;` (`p2m-pt.c:182`): `shift` is always `27`, `18`, `9`, or `0`, so signed `1 << shift` never overflows 32 bits.
  - Latent `u32 index` truncation remains in `p2m_find_entry()` (and combines with missing `array_index_nospec`, see class b and class l).
- `p2m_pt_set_entry()` (`p2m-pt.c:597-598, 744-746`): `gfn < 2^36`, `page_order` in `{0, 9, 18}` with `gfn` aligned to `1UL << page_order` in `p2m_set_entry()` (`p2m.c:418-425`), so `gfn + (1UL << page_order) - 1 < 2^36` cannot overflow.
- `p2m_pt_get_entry()` (`p2m-pt.c:775, 795-807`): `gfn > p2m->max_mapped_pfn` rejects `gfn >= 2^36` before `addr = ((paddr_t)gfn) << PAGE_SHIFT` (`< 2^48`) and table-offset extraction; `*page_order` loop (`27, 18, 9, 0`) has no overflow.
- `p2m_pt_set_recalc_range()` (`p2m-pt.c:332, 353, 373`) and `p2m_pt_change_entry_type_range()` (`p2m-pt.c:981-1012`): `level` is in `1..4`, `mask` reaches 36 bits (`0xfffffffff`), `change_type_range()` (`p2m.c:851-884`) enforces `first_gfn <= last_gfn <= max_pfn < 2^36` and diverts `[0, max_pfn]` to `change_entry_type_global()`, guaranteeing termination inside `i <= 4` without underflow on `start_gfn - 1` or wrap on `end_gfn + 1`.
- `do_recalc()` (`p2m-pt.c:411, 443, 451, 475`): `~0UL << (level * 9)` uses shifts `27, 18, 9, 0`; unsigned wrap of `remainder` cancels identically in `gfn - remainder`.
- `p2m_next_level()` (`p2m-pt.c:280`): `i << ((level - 1) * PAGETABLE_ORDER)` has `level` in `{1, 2}` and `i < 512`, max `511 << 9`, fitting in `unsigned int`.
- `p2m_type_to_flags()` (`p2m-pt.c:60`): `(unsigned long)(t & 0x7f) << 12` fits in PTE software bits 52..58 (`put_pte_flags`), no overlap with `_PAGE_NX_BIT` (bit 23) or AMD IOMMU bits 59..62.

Leads produced: `X43-0043-03` (latent `u32 index` in `p2m_find_entry:172` paired with speculative OOB).

## (b) Guest-controlled array indices without `array_index_nospec()` or `evaluate_nospec()`

Checked:
- `p2m_pt_set_entry()` (`p2m-pt.c:597-598`) checks `if ( gfn >> 36 ) return -EINVAL;` without `evaluate_nospec()`.
- `p2m_find_entry()` (`p2m-pt.c:174-183`) computes `index = *gfn_remainder >> shift;` (unmasked 32-bit guest-controlled offset at L4 `shift = 27`), checks `if ( index >= max ) return NULL;` without `array_index_nospec(index, max)`, and returns `(l1_pgentry_t *)table + index`. Callers `do_recalc()` (`p2m-pt.c:404-406`) and `p2m_next_level()` (`p2m-pt.c:224-228, 301`) immediately dereference `*pent` / `*p2m_entry` and pass `l1e_get_mfn(*p2m_entry)` to `map_domain_page()`.
- By contrast, `p2m_pt_get_entry()` (`p2m-pt.c:813, 827, 869, 907`) uses `l{4,3,2,1}_table_offset(addr)` which masks with `& 0x1ff`, bounding offsets to `0..511` even speculatively.
- Checked Xen's `xen/.config` in `r43`: `CONFIG_SPECULATIVE_HARDEN_ARRAY=y` and `CONFIG_SPECULATIVE_HARDEN_BRANCH=y` are enabled; Xen uses `array_index_nospec()` across `arch/x86/mm/{p2m-ept,mem_access,altp2m}.c` and `arch/x86/hvm/{dm,vmsi,hpet,vioapic,vlapic,hvm}.c` (though not on `ept_next_level()`).

Leads produced: `X43-0043-03`.

## (c) Guest memory read twice (double fetch) / guest handle copies

Checked:
- No `copy_from_guest`, `copy_to_guest`, `__copy_*`, or `guest_handle_okay` calls exist in `p2m-pt.c`.
- Checked shared-memory double reads of live P2M PTEs in `p2m_pt_get_entry()` (`p2m-pt.c:816-822, 832-864, 874-903, 912-929`): when reached via unlocked callers (`get_gfn_query_unlocked()`), `*l4e`, `*l3e`, `*l2e`, and `*l1e` are each read multiple times without `read_atomic()` or `p2m_lock`/`p2m_read_lock`, allowing a concurrent writer (`p2m_pt_set_entry()`) to change a non-leaf L2/L3 entry into a 2 MiB/1 GiB superpage between the `_PAGE_PSE` check and `l{2,3}e_get_mfn()`, causing `map_domain_page()` to map guest-controlled RAM as a P2M page table.

Leads produced: `X43-0043-01`.

## (d) Locking, lock order, RCU, races with vCPU or domain teardown, use-after-free

Checked:
- Lock hierarchy in `xen/arch/x86/mm/mm-locks.h`: `nestedp2m` (8) < `p2m` (16) < `altp2m` (40) < `pod` (48) < `page_alloc` (56) < `paging` (64).
- `write_p2m_entry()` (`p2m-pt.c:124-157`): acquires `paging_lock(d)` (64) under caller's `p2m_lock(p2m)` (16), releases `paging_lock(d)` before optional `p2m_flush_nestedp2m(d)` (nestedhvm off under Qubes defaults).
- `p2m_pt_handle_deferred_changes()` (`p2m-pt.c:529-531`): acquires and releases `p2m_lock(p2m)` around `do_recalc()`.
- `p2m_pt_get_entry()` (`p2m-pt.c:769-935`): invoked with **no** `p2m_lock` or `p2m_read_lock` via `get_gfn_query_unlocked()` from `hvmop_get_mem_type()` (`hvm/hvm.c:5061`), `hvmemul_*` (`hvm/emulate.c:338,1850,1931,2010,2011,2151`), `get_pat_flags()` (`hvm/mtrr.c:348`), and `svm_do_nested_pgfault()` (`hvm/svm/svm.c:1629,1654`). Races with:
  1. `p2m_teardown()` (`p2m-basic.c:148-192` -> `hap_free_p2m_page()` -> `hap_free()` -> `free_domheap_page()` at `hap/hap.c:260-265`), which frees L3/L2/L1 pages immediately without an RCU grace period while `d` is still in `domlist` (`rcu_lock_domain_by_any_id` still succeeds for a stubdom calling `HVMOP_get_mem_type`), causing UAF on P2M table pages in `p2m_pt_get_entry()`.
  2. Concurrent `p2m_pt_set_entry()` (`p2m-pt.c:652,726,761`), which overwrites L3/L2 entries with superpages and frees intermediate tables via `p2m_free_entry()` -> `p2m_free_ptp()` -> `hap_free_p2m_page()` while unlocked `p2m_pt_get_entry()` double-reads `*l3e`/`*l2e` and walks the freed or guest-RAM MFN.
- `p2m_type_to_flags()` (`p2m-pt.c:76`): reads `p2m->ioreq.flags` without `p2m->ioreq.lock` (paired with a TOCTOU in `dm.c:252` outside this chunk where `p2m_get_ioreq_server()` drops `p2m->ioreq.lock` before `p2m_change_type_one()` acquires `p2m_lock`).

Leads produced: `X43-0043-01`.

## (e) Reference counts (`get_page`/`put_page`, `p2m_entry_modify`, `ioreq.entry_count`, `nr_foreign`, `map_domain_page`)

Checked:
- `p2m_free_entry()` (`p2m-pt.c:188-206`) and `p2m_pt_set_entry()` (`p2m-pt.c:632-667, 706-741, 760-761`): when a 2 MiB (`PAGE_ORDER_2M`) or 1 GiB (`PAGE_ORDER_1G`) superpage replaces an intermediate L2/L3 table, `write_p2m_entry()` passes `level = 2` or `3` to `p2m_entry_modify()` (`asm/p2m.h:1034`, returns 0 early on `level != 1`), and `p2m_free_entry()` frees the L1/L2 page tables directly via `p2m_free_ptp()` without scanning L1 entries to decrement `p2m->ioreq.entry_count` for any contained `p2m_ioreq_server` leaves. Reachable via `XENMEM_populate_physmap(extent_order = 9)` (`CONFIG_DOMU_MAX_ORDER = 9`) -> `p2m_add_page()` (`p2m.c:638-740`, where `p2m_is_special(p2m_ioreq_server)` is false). (`p2m_map_foreign` is blocked from `p2m_add_page` and `set_typed_p2m_entry` by `p2m_is_special()`, and all `p2m_remove_page` callers use order 0.)
- `write_p2m_entry()` (`p2m-pt.c:132-146`): `p2m_entry_modify()` calls `put_page()` for `p2m_map_foreign` before `safe_write_pte()` and `hap_write_p2m_entry_post()` TLB flush; checked callers (`XENMEM_remove_from_physmap` holds an extra page ref at `memory.c:1641-1646`; `relinquish_p2m_mapping` runs with vCPUs paused; untrusted HVM/PVH qubes and PV stubdoms cannot install `p2m_map_foreign` in an HVM P2M under Qubes defaults).
- Verified all `map_domain_page()` / `unmap_domain_page()` pairs across all 16 functions (`p2m_free_entry:198/202`, `p2m_next_level:276/286/291/301/303`, `p2m_pt_set_recalc_range:331/379`, `do_recalc:399/463/512`, `p2m_pt_set_entry:622/764`, `p2m_pt_get_entry:812..931`, `p2m_pt_change_entry_type_global:950/971`): balanced on every normal and error exit path.
- Checked `p2m_alloc_ptp()` / `p2m_free_ptp()` in `p2m_next_level()` (`p2m-pt.c:233,272,311`): newly allocated page table is freed on every `write_p2m_entry()` error path.

Leads produced: `X43-0043-02`.

## (f) Error paths that leave state half-updated

Checked:
- `write_p2m_entry()` (`p2m-pt.c:126-139`): `write_p2m_entry_pre` is NULL under Qubes (`CONFIG_SHADOW_PAGING=n`); on `p2m_entry_modify()` failure, unlocks `paging_lock(d)` and returns `rc` without writing `*p`.
- `p2m_next_level()` (`p2m-pt.c:231-312`): on split loop failure (`:284-288`), unmaps `l1_entry` and frees the detached new PTP; `*p2m_entry` and `*table` remain unmodified so caller's `unmap_domain_page` cleanly unmaps the parent.
- `do_recalc()` (`p2m-pt.c:420-465`): if child propagation loop fails (`:445-449`), parent `needs_recalc` stays set, parent page is unmapped (`:463`), and child page is unmapped (`:512`).
- `p2m_pt_set_entry()` (`p2m-pt.c:744-765`): raises `p2m->max_mapped_pfn` before `iommu_legacy_map()` (whose failure crashes `d` in `amd_iommu_map_page`, and with `gfn < 2^36` no longer aliases in `p2m_pt_get_entry`); still frees `intermediate_entry` via `p2m_free_entry()` so old tables do not leak if IOMMU update fails.
- Noted non-security/fail-safe behavior in `do_recalc()` (`p2m-pt.c:480-506`): lazy `p2m_ioreq_server -> p2m_ram_rw` transition updates NPT without calling `iommu_legacy_map()`, leaving the GFN unmapped in AMD IOMMU (fail-closed for the domain's own DMA).

Leads produced: none (beyond `X43-0043-02` where the non-error superpage path skips `p2m_entry_modify` on L1 leaves).

## (g) Hypercall continuations and preemption: guest-controlled counters, progress, unbounded work

Checked:
- `p2m-pt.c` has no direct hypercall continuation handlers.
- Checked loop bounds across every function:
  - `p2m_free_entry()` (`p2m-pt.c:200`): <= 512 recursive calls (depth <= 2 for 1G -> 2M).
  - `p2m_next_level()` (`p2m-pt.c:278`): fixed 512 iterations.
  - `p2m_pt_set_recalc_range()` (`p2m-pt.c:332,359`): <= 3 levels, <= 512 entries.
  - `do_recalc()` (`p2m-pt.c:400,435`): <= 3 levels x 512 entries = 1536 iterations.
  - `p2m_pt_change_entry_type_global()` (`p2m-pt.c:951`): fixed 512 iterations.
  - `p2m_pt_change_entry_type_range()` (`p2m-pt.c:987`): <= 8 calls to `p2m_pt_set_recalc_range()`.
  - `p2m_pt_get_entry()` (`p2m-pt.c:800`): <= 3 iterations; `pod_retry_l{3,2,1}` only fires when PoD entries exist (PoD off under Qubes defaults).
- Noted amplification under `X43-0043-02`: leaking `p2m->ioreq.entry_count > 0` prevents early exit in `XEN_DMOP_map_mem_type_to_ioreq_server(flags = 0)` (`hvm/dm.c:422-440`), forcing 4 KiB-by-4 KiB scans across `0..max_mapped_pfn` (up to `2^36 - 1`, preemptible every 256 GFNs via `-ERESTART`).

Leads produced: none independently (amplification noted under `X43-0043-02`).

## (h) `ASSERT()`-only checks (gone in release builds), and reachable `BUG()`/`BUG_ON()`/`domain_crash()`/`panic()`

Checked every `ASSERT`, `BUG`, `BUG_ON`, `domain_crash`, `panic` in `p2m-pt.c` (Qubes builds with `# CONFIG_DEBUG is not set`, so all `ASSERT*` compile out):
- `p2m_type_to_flags:94` `ASSERT(!level)`: runtime guard is in `set_mmio_p2m_entry()` (`p2m.c:1162`).
- `p2m_next_level:268` `ASSERT_UNREACHABLE(); return -EINVAL;`: safe fallback; `level` is always 1..3.
- `p2m_next_level:299` `ASSERT(flags & _PAGE_PRESENT);`: holds because non-empty L2/L3 leaves from `p2m_l{2,3}e_from_pfn()` always carry `_PAGE_PSE`, and empty entries have `flags == 0`.
- `p2m_next_level:309-310`, `p2m_pt_set_recalc_range:369`, `do_recalc:447,458,506`, `p2m_pt_change_entry_type_global:964`: all on `write_p2m_entry()` failure paths that still propagate `err` or cannot fail (non-foreign/non-ioreq or `nt == ot`).
- `do_recalc:413` `ASSERT(type != p2m_ioreq_server)` and `do_recalc:501` `ASSERT(!needs_recalc(l1, e))`: `p2m_ioreq_server` is 4K-only; `nt` is `p2m_ram_rw` or `p2m_ram_logdirty` (both set `P2M_BASE_FLAGS`).
- `p2m_pt_handle_deferred_changes:527` `ASSERT(!altp2m_active(current->domain))`: altp2m is EPT-only (`hvm_altp2m_supported()` false on AMD).
- `check_entry:550-560`: all `ASSERT`-only (compiled out in release); runtime `mmio_ro_ranges` check lives in `p2m.c:1162`; `ASSERT(old != p2m_ioreq_server)` fails even in debug builds to inspect L1 leaves under an overwritten intermediate L2/L3 entry (part of `X43-0043-02`).
- `p2m_pt_set_entry:637,687,711` `ASSERT(p2m_entry)`: guaranteed non-NULL after `gfn >> 36 == 0` and masking in `p2m_next_level()`.
- `p2m_pt_get_entry:858,897,933` `ASSERT(mfn_valid(mfn) || ...)`: under the unlocked race (`X43-0043-01`), forged guest RAM PTEs would trip line 933 in debug builds and return forged MFNs/types silently in release builds.
- `p2m_pt_audit_p2m:1074,1108,1141,1160` `BUG()`: entire function is `#if P2M_AUDIT` (`0`, not built in Qubes).
- Callee `p2m_entry_modify()` (`asm/p2m.h:1031-1032`) `BUG_ON(!level)` and `BUG_ON(level > 1 && (nt == p2m_ioreq_server || nt == p2m_map_foreign))`: checked every `write_p2m_entry()` call in `p2m-pt.c`; all pass `level >= 1`, and neither `p2m_ioreq_server` nor `p2m_map_foreign` can be installed at `level > 1`.

Leads produced: `X43-0043-01` (release build loses line 933 check on forged entries), `X43-0043-02` (`check_entry:551` misses L1 `p2m_ioreq_server` leaves).

## (i) Data copied to a guest that wasn't fully initialised

Checked:
- No data is copied to guest memory in `p2m-pt.c`.
- Checked `trace()` buffer `t` in `p2m_pt_set_entry()` (`p2m-pt.c:602-614`): `uint64_t gfn, mfn; uint32_t p2mt; uint16_t d, order;` (24 bytes, zero padding, every field initialized).

Leads produced: none.

## (j) 32-bit compat translation; PV vs HVM vs PVH paths; other vCPUs

Checked:
- `CONFIG_PV32` is unset in Qubes `xen/.config`. 32-bit HVM guests reaching memory/HVM hypercalls have GFN arguments widened before entering `p2m-pt.c`.
- PV domains never initialize or call `p2m-pt.c` (`p2m-basic.c:37`). Both HVM and PVH domains (`is_hvm_domain(d)` true) use `p2m-pt.c` on AMD hosts.
- Other vCPUs: `write_p2m_entry()` flushes `d->dirty_cpumask` via `hap_write_p2m_entry_post()` whenever replacing a present PTE, but concurrent vCPUs calling `get_gfn_query_unlocked()` -> `p2m_pt_get_entry()` race with `p2m_pt_set_entry()` and `p2m_teardown()` (`X43-0043-01`).
- Clear non-security AMD/Intel divergence noted (MCE/dom0-only, not attacker-triggerable): in `p2m_pt_get_entry()` (`p2m-pt.c:791,914-928`), non-present `p2m_ram_broken` entries (`vmce.c:536`, `domctl.c:1054`) hit `!(flags & _PAGE_PRESENT) && !p2m_is_paging(l1t)` and return `INVALID_MFN` with `*t = p2m_mmio_dm` instead of `p2m_ram_broken` (unlike Intel `ept_get_entry()` at `p2m-ept.c:1086`).

Leads produced: `X43-0043-01`.

## (k) XSM: privileged operations reachable by stubdom or driver domain without the right `xsm_*` check

Checked:
- `p2m-pt.c` contains no `xsm_*` checks; enforcement is performed at hypercall entry (`xsm_memory_adjust_reservation`, `xsm_add_to_physmap`, `xsm_remove_from_physmap`, `xsm_dm_op`, `xsm_hvm_param`, `xsm_map_gmfn_foreign`).
- Under Qubes defaults (`CONFIG_XSM=n`, dummy policy), a compromised PV stub domain legitimately passes `XSM_TARGET` / `XSM_DM_PRIV` for its target HVM qube, enabling it to invoke `HVMOP_get_mem_type` (`X43-0043-01`), `XEN_DMOP_map_mem_type_to_ioreq_server` + `XEN_DMOP_set_mem_type` + `XENMEM_populate_physmap(order=9)` (`X43-0043-02`), and `XEN_DMOP_track_dirty_vram`.
- Checked `xsm_map_gmfn_foreign(XSM_TARGET, tdom, fdom)` (`p2m.c:1903`): prevents untrusted HVM/PVH qubes and PV stubdoms from installing `p2m_map_foreign` entries into an HVM/PVH P2M.

Leads produced: none (XSM checks themselves behave as intended; stubdom's `XSM_TARGET`/`XSM_DM_PRIV` rights provide the reach for `X43-0043-01` and `X43-0043-02`).

## (l) The chunk's own XSA history (`XSA-27`, `XSA-125`, `XSA-154`, `XSA-378`, `XSA-538`)

Checked all five XSAs listed in `xsa-history.tsv` for `xen/arch/x86/mm/p2m-pt.c`:
1. **XSA-27** (`b3e024f31f5b`, lazy NPT recalc for `track_dirty_vram` DoS): checked `p2m_pt_change_entry_type_range()`, `p2m_pt_set_recalc_range()`, `do_recalc()`, and `p2m_pt_change_entry_type_global()`. All loops are strictly bounded (`<= 8` range calls, `<= 512` entries/level, `<= 1536` in `do_recalc`).
2. **XSA-125** (`c3c756bde3fe`, large-page MMIO mapping): checked 2M/1G `p2m_mmio_direct` paths in `p2m_pt_set_entry()` and runtime `mmio_ro_ranges` overlap gate in `set_mmio_p2m_entry()` (`p2m.c:1162`).
3. **XSA-154** (`c61a6f74f80e`, consistent MMIO cacheability): checked `p2m_type_to_flags()` (`p2m-pt.c:88-96`), which enforces `_PAGE_UCM` for normal MMIO and `_PAGE_UC` + RO for `mmio_ro_ranges`.
4. **XSA-378** (`d1bb6c97c31e`, `p2m_access_t` to `p2m_get_iommu_flags()`): checked `p2m_flags_to_access()` (`p2m-pt.c:537-544`) and `p2m_pt_set_entry()` (`p2m-pt.c:644-647,690-692,718-721,748-754`), and verified AMD IOMMU does not share NPT page tables (`clear_iommu_hap_pt_share()` at `drivers/passthrough/amd/iommu_init.c:1496`) so `need_iommu_pt_sync()` is always true when IOMMU is active.
5. **XSA-538** (`366ad1900b11` / Qubes patch `0512-xsa538.patch`, `p2m-pt.c:597-598`): adds `if ( gfn >> 36 ) return -EINVAL;` in `p2m_pt_set_entry()`. Checked completeness:
   - Architecturally blocks `gfn >= 2^36` on all reachable `p2m_find_entry()` paths in `r43`.
   - Incomplete as defense-in-depth and against speculative execution: `p2m_find_entry()` (`p2m-pt.c:172-183`) still truncates `index` to `u32` and lacks `array_index_nospec()`, and `p2m_pt_set_entry:597` lacks `evaluate_nospec()` (`X43-0043-03`).

Leads produced: `X43-0043-03`.
