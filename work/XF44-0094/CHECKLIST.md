# Bug-Class Checklist for Chunk X44-0094 (`xen/arch/x86/pv/grant_table.c:1-333`, tree `r44`)

Scope note check (`scope.tsv`): `scope.tsv` describes this file as "grant table hypercalls, mapping and copy paths, used by every qube and by its backends". In `xen/arch/x86/include/asm/grant_table.h:21-23,30-32`, `create_grant_host_mapping()` and `replace_grant_host_mapping()` dispatch to `pv/grant_table.c` only when `!paging_mode_external(current->domain)`. Under Qubes OS defaults, HVM and PVH qubes (including HVM driver domains `sys-net` and `sys-usb`) use external paging and route to `xen/arch/x86/hvm/grant_table.c` instead. The untrusted domains that execute `pv/grant_table.c` directly under Qubes defaults are PV64 Linux stubdomains (`LIBXL_DOMAIN_TYPE_PV`, `tools/libs/light/libxl_dm.c:2070`), alongside trusted PV64 dom0. HVM/PVH qubes can still participate as the remote granting domain (`rd`) whose frames are mapped by dom0 or a PV64 stubdomain.

## a. Sizes, counts, and indices from a guest
- `grant_to_pte_flags()` (`pv/grant_table.c:20-35`): checked `grant_flags >> _GNTMAP_guest_avail0` (`_GNTMAP_guest_avail0 = 16`, `public/grant_table.h:619`) fed into `MASK_INSR(..., _PAGE_AVAIL)` (`include/xen/macros.h:19`, `_PAGE_AVAIL = 0xE00` at `asm/page.h:312`), which masks strictly to bits 9..11; checked `cache_flags >> 5` fed into `cacheattr_to_pte_flags()` (`asm/page.h:364-367`), which masks with `& 4` and `& 3` to `_PAGE_PAT|_PAGE_PCD|_PAGE_PWT` (`0x98`) with unsigned arithmetic throughout.
- `create_grant_pv_mapping()` (`pv/grant_table.c:55-92`): checked `GNTMAP_contains_pte` alignment check `IS_ALIGNED(addr, sizeof(nl1e))` (`:58`, `sizeof(nl1e) == 8`), shift `addr >> PAGE_SHIFT` passed to `get_page_from_mfn()` (`:65-67`, validates `mfn_valid()` at `asm/mm.h:416`), and byte-offset pointer addition `map_domain_page(gl1mfn) + (addr & ~PAGE_MASK)` (`:71`, `void *` arithmetic, offset in `[0, 4088]`). Checked linear path `map_guest_l1e(addr, &gl1mfn)` (`:79` -> `pv/mm.c:23-44`), which validates `__addr_ok(linear)` (`asm/x86_64/uaccess.h:47-49`), checks `_PAGE_PRESENT` and `!_PAGE_PSE` (`pv/mm.c:38`), and indexes by `l1_table_offset(linear)` (`0..511`).
- `steal_linear_address()` (`pv/grant_table.c:138-182`): checked `unsigned long linear` (64-bit on x86-64, no truncation from `uint64_t new_addr`) validated via `map_guest_l1e()` (`:149`) and `get_page_from_mfn()` (`:157`).
- `replace_grant_pv_mapping()` (`pv/grant_table.c:218-265`): checked `GNTMAP_contains_pte` alignment (`:225`), `addr >> PAGE_SHIFT` (`:231`), `addr & ~PAGE_MASK` (`:237`), PV32 upper-32 checks (`:243, :250`), and `int rc` status values (`GNTST_general_error == -1`, `GNTST_okay == 0`) against callers (`common/grant_table.c:1186,1225,1528`).
- Leads produced: none.

## b. Guest-controlled array indices without `array_index_nospec()` / `evaluate_nospec()`
- Checked all indexing and pointer arithmetic in `pv/grant_table.c:1-333`: no direct array subscripting in this file.
- `pv/grant_table.c:71,237`: `addr & ~PAGE_MASK` masks the offset to `0..4095` regardless of speculation; `gl1mfn` is validated by `get_page_from_mfn()` (`asm/mm.h:416`) before `map_domain_page()` or dereference.
- `pv/grant_table.c:94,161,267`: `page_lock(page)` expands to `lock_evaluate_nospec(page_lock_unsafe(pg))` (`asm/mm.h:399`), placing a speculation barrier on lock acquisition.
- `pv/grant_table.c:97,164,270`: `(page->u.inuse.type_info & PGT_type_mask) != PGT_l1_page_table` precedes `ol1e = *pl1e`, where `page` is already proven owned by `currd` via `get_page_from_mfn(gl1mfn, currd)`, so speculative read of `*pl1e` only accesses `currd`'s own RAM.
- Leads produced: none.

## c. Double fetch, guest handles, and copy helpers
- Checked all four functions for `copy_from_guest` / `copy_to_guest` / `__copy_*` / `guest_handle_okay`: none are called in `pv/grant_table.c`. Callers `gnttab_map_grant_ref()`, `gnttab_unmap_grant_ref()`, and `gnttab_unmap_and_replace()` validate `guest_handle_okay()` in `do_grant_table_op()` (`common/grant_table.c:3727,3744,3760`) and copy each op into a local stack struct before calling into this file.
- Checked PTE reads `ol1e = *pl1e` (`:100, :167, :273`): each read occurs under `page_lock(page)` on a validated `PGT_l1_page_table` (which is read-only to the guest, so only hardware A/D bit updates can race concurrently), and `*pl1e` is overwritten via `write_atomic` (or `cmpxchg` in debug builds) in `UPDATE_ENTRY` before `ol1e` is consumed.
- Leads produced: none.

## d. Locking, lock order, RCU, teardown races, and TLB synchronization
- Checked `page_lock(page)` / `page_unlock(page)` in `create_grant_pv_mapping()` (`:94-115`), `steal_linear_address()` (`:161-174`), and `replace_grant_pv_mapping()` (`:267-311`):
  - `page_lock_unsafe()` (`arch/x86/mm.c:2045-2064`) atomically requires `PGT_validated` and `PGT_count_mask > 0`, checks against counter overflow, increments type count, and sets `PGT_locked`; `_put_page_type()` (`arch/x86/mm.c:2879-2886`) spins on `PGT_locked | 1` so type teardown cannot drop the last ref while locked.
  - No nested `page_lock()`: `steal_linear_address()` unlocks `new_addr`'s L1 page at `:174` before returning to `replace_grant_pv_mapping()`, which locks `addr`'s L1 page at `:267`.
  - No other locks are taken inside `page_lock`..`page_unlock`; `put_page_from_l1e()` is always called after `page_unlock(page)` (`:122, :320`), respecting `arch/x86/mm.c:2004`.
  - Checked caller lock order in `unmap_common()` (`common/grant_table.c:1466,1492,1526`): `grant_read_lock(rgt)` -> `spin_lock(&act->lock)` -> `page_lock(page)` and (on `:320` error path) -> `put_page_from_l1e()` -> `page_alloc_lock` / `heap_lock`; verified no reverse path acquires grant locks under `page_lock`, `page_alloc_lock`, or `heap_lock`, and `map_guest_l1e()`'s `get_unsafe` fault fixup is lockless (`arch/x86/traps.c:1696-1704`).
  - Checked race between `map_guest_l1e(addr, &gl1mfn)` and `get_page_from_mfn(gl1mfn, currd)` (`:79-89, :149-157, :257-262`): `pl1e` is never dereferenced until after `get_page_from_mfn()`, `page_lock()`, and `PGT_l1_page_table` checks succeed.
- Checked cross-domain TLB synchronization around `put_page_from_l1e()`:
  - `create_grant_pv_mapping()` (`:100-123`) overwrites `*pl1e` and calls `put_page_from_l1e(ol1e, currd)` (`:122`) without flushing `currd->dirty_cpumask`. When `ol1e` is a writable (`_PAGE_RW`) mapping of a foreign PV domain's page (`pg_owner != currd`, `!paging_mode_external(pg_owner)`), `put_page_from_l1e()` (`arch/x86/mm.c:1235-1237`) drops `put_page_and_type(page)`, allowing `PGT_writable_page` to drop to 0 while `currd` retains a stale writable TLB entry; `_get_page_type()` (`arch/x86/mm.c:3050`) subsequently flushes only `page_get_owner(page)->dirty_cpumask`, missing `currd`'s pCPU.
  - `replace_grant_pv_mapping()` (`:317-321`) calls `put_page_from_l1e(nl1e, currd)` (`:320`) on error after `steal_linear_address()` (`:254`) before `gnttab_unmap_and_replace()` invokes `gnttab_flush_tlb(current->domain)` (`common/grant_table.c:1788`), leaving up to 31 remaining ops of `GNTTAB_UNMAP_BATCH_SIZE` (`32`) before the flush while `currd` holds a stale writable TLB entry to a stolen foreign PV page whose `PGT_writable_page` count already dropped to 0.
- Leads produced: `X44-0094-01`, `X44-0094-02`.

## e. Reference counts on all normal and error paths
- `create_grant_pv_mapping()` (`:37-126`): traced every exit (`:62`, `:69`, `:77`, `:86` -> `out`; `:91` -> `out_unmap`; `:95` -> `out_put`; `:98` -> `out_unlock`; `:101` success/failure). `get_page_from_mfn`/`put_page`, `map_domain_page`/`unmap_domain_page`, `page_lock`/`page_unlock`, and `put_page_from_l1e(ol1e, currd)` (only when `rc == GNTST_okay`) are balanced on every path. Verified PV host-mapping refcount ownership matches `gnttab_release_host_mappings()` (`asm/grant_table.h:64`, false for PV) and `gnttab_host_mapping_get_page_type()` (`asm/grant_table.h:60-61`) vs `put_page_from_l1e()` (`arch/x86/mm.c:1235-1239`).
- `steal_linear_address()` (`:138-182`): traced `:154` -> `out`, `:159` -> `out_unmap`, `:162` -> `out_put`, `:165` -> `out_unlock`, `:170-171` transfer of `ol1e` ref to `*out`. Balanced on every path.
- `replace_grant_pv_mapping()` (`:189-323`): traced `:222,:228,:235,:246,:251,:255` (`nl1e == l1e_empty()` -> `out`, `put_page_from_l1e` no-op), `:260` -> `out`, `:264` -> `out_unmap`, `:268` -> `out_put`, `:271,:287` -> `out_unlock` (all error exits after `steal_linear_address` drop `nl1e` at `:320`), and `:296` success (`nl1e` moved to `*pl1e`, `ol1e` dropped by caller `unmap_common_complete()` after `gnttab_flush_tlb()`). No refcount leak or double-put inside this file.
- Leads produced: none.

## f. Error paths leaving state half-updated
- `create_grant_pv_mapping()` (`:37-126`) and `steal_linear_address()` (`:138-182`): all failure paths occur before `UPDATE_ENTRY` (or when `UPDATE_ENTRY` returns false), leaving `*pl1e` unmodified.
- `replace_grant_pv_mapping()` (`:254-322`): when `steal_linear_address(new_addr, &nl1e)` succeeds (`:254`) and a later check on `addr` fails (`:260,:264,:268,:271,:287`), `new_addr`'s PTE has already been cleared to `l1e_empty()` and is not restored; instead `:320` drops `nl1e` via `put_page_from_l1e(nl1e, currd)` before `gnttab_flush_tlb()` runs. In particular, passing `new_addr == addr` zaps the active grant PTE and drops its page/type ref while failing with `GNTST_general_error` and leaving the maptrack entry active.
- Leads produced: `X44-0094-02`.

## g. Hypercall continuations and preemption
- Checked all four functions (`:20-323`): each function operates on at most two L1 PTEs (`new_addr` and `addr`) with no guest-controlled loops or continuation handling. Preemption across multi-entry grant batches is handled in callers (`common/grant_table.c:1394,1731,1796`).
- Leads produced: none.

## h. `ASSERT()`-only checks, `ASSERT_UNREACHABLE()`, `BUG()`, `BUG_ON()`, `domain_crash()`, `panic()`
- `create_grant_pv_mapping()` `:109`: `ASSERT(!cache_flags || is_iomem_page(frame));` — checked callers `common/grant_table.c:1184,1224`; RAM path always passes `cache_flags = 0`, and IOMEM path (`!pg || owner == dom_io`, `:1157`) satisfies `is_iomem_page(frame)` (and is unreachable on x86 via `get_paged_frame()`).
- `steal_linear_address()` `:147`: `ASSERT(is_pv_domain(currd));` — only called from `replace_grant_pv_mapping()`, which is only called when `!paging_mode_external(current->domain)` (`asm/grant_table.h:30-32`).
- `replace_grant_pv_mapping()` `:227` and `:245`: `ASSERT_UNREACHABLE();` inside `!IS_ALIGNED(addr, sizeof(nl1e))` (`:225`, when `flags & GNTMAP_contains_pte`) and `addr != (uint32_t)addr` (`:243`, when `is_pv_32bit_domain(currd)`). Comment at `:211` erroneously asserts `addr` comes from Xen's `active_entry` tracking, whereas `unmap_grant_ref()` (`common/grant_table.c:1684`) and `unmap_and_replace()` (`common/grant_table.c:1750`) pass guest-supplied `op->host_addr` verbatim. Any PV64 guest mapping a grant with `GNTMAP_contains_pte` and unmapping it with misaligned non-zero `host_addr` reaches `:227` (crashing `CONFIG_DEBUG=y` builds; compiled out in Qubes release builds `# CONFIG_DEBUG is not set`, where `:228` safely executes `goto out;`). `:245` is similarly reachable on PV32 debug builds (`# CONFIG_PV32 is not set` in Qubes).
- `UPDATE_ENTRY` (`pv/mm.h:93`): `BUG_ON((t ^ old) & ~(_PAGE_ACCESSED|_PAGE_DIRTY))` is only compiled when `PTE_UPDATE_WITH_CMPXCHG` (debug builds) or `preserve_ad == 1`; all three call sites pass `preserve_ad == 0` and hold `page_lock(page)`, serializing all software PTE updates.
- Leads produced: `X44-0094-03`.

## i. Uninitialized data copied to a guest
- Checked all four functions (`:20-323`): no structures are copied to guest memory. All written PTEs (`nl1e` at `:47-48,:101,:296`, `l1e_empty()` at `:168`) are fully initialized 64-bit `l1_pgentry_t` values.
- Leads produced: none.

## j. 32-bit compat translation; PV / HVM / PVH differences; other vCPUs' state
- Checked `xen/.config`: `CONFIG_PV=y`, `# CONFIG_PV32 is not set`, `# CONFIG_SHADOW_PAGING is not set`, `CONFIG_COMPAT=y`. Because `CONFIG_PV32` is disabled, `is_pv_32bit_domain(currd)` is statically false (`:76`, `:241-252` are dead; `:205` is always true). HVM/PVH domains (including 32-bit compat callers) have `paging_mode_external() == true` and route to `hvm/grant_table.c` (`asm/grant_table.h:21,30`).
- Checked PV vs HVM/PVH reachability against `scope.tsv` (see scope note at top): only PV64 stubdomains (and dom0) reach `pv/grant_table.c` directly.
- Checked other vCPUs' state:
  - Concurrent L2/L3/L4 updates between `map_guest_l1e()` and `get_page_from_mfn()` are safely handled before `*pl1e` is dereferenced.
  - Stale TLB entries on the calling vCPU (AMD / Intel `RDCL_NO` without XPTI, or Intel XPTI with default `opt_pcid = PCID_XPTI` setting `X86_CR3_NOFLUSH`) and on sibling vCPUs (for multi-vCPU PV64 guests) are NOT flushed before `put_page_from_l1e()` drops `PGT_writable_page` on a foreign PV page at `:122` and `:320`.
- Leads produced: `X44-0094-01`, `X44-0094-02`.

## k. XSM checks
- `pv/grant_table.c` contains no `xsm_*` hooks; access control relies on `xsm_grant_mapref()` (`common/grant_table.c:1053`) and `xsm_grant_unmapref()` (`common/grant_table.c:1454`).
- Checked `xen/.config` (`# CONFIG_XSM is not set`) and `include/xsm/dummy.h:194-205`: both hooks use `XSM_HOOK`, which returns `0` unconditionally. Thus any two PV64 stubdomains (e.g., `sys-net-dm` and `sys-usb-dm`) can map grants from each other without XSM restriction.
- Checked L1 target ownership in `pv/grant_table.c:67,89,157,233,262`: `get_page_from_mfn(gl1mfn, currd)` enforces `page_get_owner(page) == currd`, preventing a stubdomain from modifying its target HVM domain's pages or another domain's L1 page tables via `host_addr` / `new_addr`.
- Leads produced: `X44-0094-01`, `X44-0094-02` (enabled by unrestricted inter-stubdomain granting under dummy XSM).

## l. Chunk's own XSA history (`XSA-402`)
- `xsa-history.tsv` lists `XSA-402` (`c1c9cae3a963`, CVE-2022-26364: "x86/pv: Track and flush non-coherent mappings of RAM"), which added comments and assertions at `pv/grant_table.c:103-109` (`create_grant_pv_mapping`) and `pv/grant_table.c:298-306` (`replace_grant_pv_mapping`).
- Audited both fixed sites for completeness:
  - `create_grant_pv_mapping()` (`:47-48,:103-109`): `map_grant_ref()` passes `cache_flags = 0` (`_PAGE_WB`, coherent) for all RAM pages (`common/grant_table.c:1224`), and only passes non-zero `cache_flags` on the `!pg || owner == dom_io` IOMEM branch (`:1157,:1184`, unreachable on x86 via `get_paged_frame()`). Thus `create_grant_pv_mapping()` cannot create a non-coherent `_PAGE_WC | _PAGE_RW` mapping of RAM.
  - `replace_grant_pv_mapping()` (`:254,:296-308`): when `new_addr != 0`, `nl1e` is moved verbatim from `new_addr` via `steal_linear_address()`. Any `_PAGE_WC | _PAGE_RW` RAM mapping in `new_addr` was already marked `_PGT_non_coherent` when created in `get_page_from_l1e()` (`arch/x86/mm.c:1025-1027`), and that bit is only cleared on type transition away from `PGT_writable_page` (`arch/x86/mm.c:3105-3113`) or final page free (`arch/x86/mm.c:2506-2512`), neither of which can occur while `nl1e` holds its page/type references.
- Leads produced: none.
