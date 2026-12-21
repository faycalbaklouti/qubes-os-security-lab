# Bug-Class Checklist: X43-0039 (`xen/arch/x86/mm.c:1409-2893`, tree `r43`)

## Scope and Reachability Check (`scope.tsv`)
`scope.tsv` classifies `xen/arch/x86/mm.c` as `G` ("memory ops: XENMEM_* and MMU hypercalls, p2m, page references and HAP for every qube; ..."). For lines 1409-2893 specifically:
- PV page-table promotion, demotion, modification, and locking (`promote_l[234]_table`, `demote_l[1234]_table`, `mod_l[1234]_entry`, `init_xen_l4_slots`, `fill_ro_mpt`, `zap_ro_mpt`, `page_lock_unsafe`, `page_unlock`, `validate_page`, `devalidate_page`, `_put_final_page_type`) are reachable only from PV64 domains (under Qubes defaults: PV64 HVM Linux stub domains, which `tools/libs/light/libxl_dm.c:2329` sets to `max_vcpus = 1`, and dom0), not from PVH or HVM guests directly.
- General reference-count and mapping-cleanup functions (`cleanup_page_mappings`, `put_page`, `page_get_owner_and_reference`, `get_page`, `_put_page_type`) are reachable from all domain types (HVM, PVH, PV64 stubdom, driver domains).
- `current_locked_page_set`, `current_locked_page_check`, and `current_locked_page_ne_check` (`mm.c:2028-2042`) are compiled out under `#ifndef NDEBUG` (`CONFIG_DEBUG` is not set in `r43/xen/.config`).

## Per-Class Review

### a. Sizes, counts, and indices from a guest
- Checked table loop bounds (`0..L*_PAGETABLE_ENTRIES-1`) and `nr_validated_ptes` indexing in `promote_l[234]_table` (`mm.c:1429,1548,1768`) and `demote_l[234]_table` (`mm.c:1873,1925,1972`), including potential unsigned underflow of `nr_validated_ptes - !(partial_flags & PTF_partial_set)`.
- Checked refcount overflow/underflow guards in `page_lock_unsafe` (`mm.c:2059-2061`), `page_unlock` (`mm.c:2078-2082`), `put_page` (`mm.c:2525-2531`), `page_get_owner_and_reference` (`mm.c:2554`), `get_page_light` (`mm.c:2602-2603`), and `_put_page_type` (`mm.c:2820-2824`).
- Checked `init_xen_l4_slots` slot offsets and `memcpy` counts against `asm/config.h:175-220` (`mm.c:1667-1731`).
- Checked `d->arch.pv.nr_l4_pages` increment/decrement pairing (`mm.c:1844,1998`).
- Leads: `X43-0039-03`.

### b. Guest-controlled array indices without speculation barriers
- Checked `page_lock_unsafe` (`asm/mm.h:403`, wrapped in `lock_evaluate_nospec`) and `l3t_lock` (`mm.c:2120`, `block_lock_speculation()`).
- Checked `pl[1234]e[i]` indexing in `promote/demote` (fixed bounds `0..511`) and `pgentry_ptr_to_slot` in `mod_l[234]_entry` (`mm.c:2276,2342,2400`, offset masked to `~PAGE_MASK` by `do_mmu_update`). No guest-indexed Xen array lookups exist in this chunk.
- Leads: none.

### c. Guest memory double fetch and guest copy helpers
- Checked `promote_l[234]_table` (`mm.c:1432,1551,1776`): reads each PTE into a local variable while the page is in validate-locked state (no `PGT_writable_page` refs exist; TLB flushed by `_get_page_type`).
- Checked `mod_l[1234]_entry` (`mm.c:2161,2283,2345,2407`): reads old PTE atomically under `page_lock` and commits via `UPDATE_ENTRY`.
- No `copy_from_guest`, `copy_to_guest`, `__copy_*`, or `guest_handle_okay` calls exist in lines 1409-2893.
- Leads: none.

### d. Locking, ordering, RCU, races, and use after free
- Checked `page_lock_unsafe` / `page_unlock` (`mm.c:2049-2086`) and `l3t_lock` / `l3t_unlock` (`mm.c:2110-2132`): lock order `page_lock` -> `l3t_lock` -> `map_pgdir_lock`; `mod_l[234]_entry` uses `PTF_defer` so `_put_page_type` never runs under `page_lock`; `_put_page_type` (`mm.c:2880-2887`) waits on `PGT_locked | 1`.
- Checked non-atomic `type_info` writes in `validate_page` (`mm.c:2653-2676`), `_put_final_page_type` (`mm.c:2766-2780`), and `cleanup_page_mappings` (`mm.c:2500,2509`): occur only under exclusive validate/devalidate lock or zero refcount, where concurrent `PGT_non_coherent` updates cannot occur on PV page tables.
- Checked concurrent `cmpxchg` race in `_put_page_type` (`mm.c:2838,2890`) propagating `-EINTR` to `demote_l[34]_table` (`mm.c:1956,1987`) and `_put_final_page_type` (`mm.c:2768-2774`).
- Leads: `X43-0039-01`.

### e. Reference counts (`get_page`/`put_page`, type counts, grant/foreign refs)
- Checked `promote_l[234]_table` + `get_page_and_type_from_mfn` (`mm.c:1109-1115`) + `validate_page` (`mm.c:2650-2679`) general and type ref retention on normal, `-ERESTART`, `-EINTR`, and `-EINVAL` paths, including `old_guest_table` transfers (`mm.c:1592,1608-1636,1799-1832`).
- Checked `mod_l1_entry` (`mm.c:2179-2259`) temporary `get_page_from_gfn` ref release across paged/unshare/fast/slow/error branches, and `mod_l[234]_entry` rollback on `UPDATE_ENTRY` failure.
- Checked `put_page`, `page_get_owner_and_reference`, `get_page`, `get_page_light`, `cleanup_page_mappings`, and `_put_page_type` (`mm.c:2465-2893`).
- Leads: `X43-0039-01`, `X43-0039-02`.

### f. Error paths leaving state half-updated
- Checked error unwind paths in `promote_l[234]_table`, `demote_l[234]_table`, `mod_l[1234]_entry`, `cleanup_page_mappings`, `validate_page`, `devalidate_page`, `_put_final_page_type`, and `_put_page_type`.
- Checked `cleanup_page_mappings` (`mm.c:2487-2501`) and `put_page` (`mm.c:2533-2538`): IOMMU unmap failure preserves `type_info` and withholds `free_domheap_page`.
- Leads: `X43-0039-01`, `X43-0039-02`, `X43-0039-03`.

### g. Hypercall continuations and preemption
- Checked `hypercall_preempt_check()` placement and progress guarantees in `promote_l[23]_table` (`mm.c:1434,1553`), `demote_l[23]_table` (`mm.c:1889,1942`), and `_put_page_type` (`mm.c:2890`).
- Checked `promote_l4_table` and `demote_l4_table` (bounded 496 guest L4 slots; recursive L3/L2 work preempts).
- Checked `-ERESTART` and `-EINTR` state transitions (`nr_validated_ptes`, `partial_flags`, `PGT_partial`, `PGT_validated`) across promotion and demotion boundaries (`mm.c:1586-1597,1788-1833,1951-1961,1982-1992,2655-2678,2768-2781`).
- Leads: `X43-0039-01`, `X43-0039-02`.

### h. `ASSERT()`-only checks and guest-reachable `BUG()`/`BUG_ON()`/`domain_crash()`
- Checked all `ASSERT()` and `ASSERT_UNREACHABLE()` sites (`mm.c:1460,1472,1488,1627,1631,1676,1822,1826,2053,2074,2078,2082,2165,2204,2235,2492,2525,2560,2626,2630,2634,2656,2661,2672,2701-2703,2721,2725,2729,2763,2770,2793,2822,2877`).
- Checked all `BUG()`/`BUG_ON()` sites (`mm.c:2129,2602-2603,2645,2736,2777,2815,2820,2861`). Noted external caller `put_old_guest_table` (`mm.c:3194`, outside this chunk) can reach `_put_page_type:2815` on 2-vCPU `-EINTR`.
- Checked `pv_l1tf_check_l[1234]e` (`domain_crash(d)` terminates only the offending PV guest).
- Leads: `X43-0039-02` (`ASSERT_UNREACHABLE()` at `mm.c:1826` reachable from a 1-vCPU PV64 guest; compiles out in release builds leaving `old_guest_table` overwritten).

### i. Uninitialised data copied to a guest
- Checked all 30 functions for guest writes: none copies host structures to guest memory; `init_xen_l4_slots` (`mm.c:1657-1732`) overwrites all Xen L4 slots 256..271, and `fill_ro_mpt`/`zap_ro_mpt` write only slot 256.
- Leads: none.

### j. 32-bit compat, PV vs HVM/PVH differences, other vCPUs
- Checked `CONFIG_PV32` (`is_pv_32bit_domain`, `PGT_pae_xen_l2`) paths (`mm.c:1502,1525,1545,1555,2342`): compiled out/constant false in Qubes `r43`.
- Checked foreign HVM translation in `mod_l1_entry` (`mm.c:2179-2212`, PV64 stubdom mapping `paging_mode_translate(pg_dom)` HVM target) and `put_page_from_l1e` (`mm.c:1240`) refcount parity.
- Checked multi-vCPU interactions on shared PV64 page tables (`_put_page_type`, `_put_final_page_type`, `promote_l[34]_table`, `demote_l[34]_table`).
- Leads: `X43-0039-01`, `X43-0039-02`.

### k. XSM checks for stub domains and driver domains
- No `xsm_*` calls reside inside lines 1409-2893. Verified callers (`do_mmu_update:4103`, `do_mmuext_op:3597`, `get_page_from_l1e:982`) enforce `XSM_TARGET`/`XSM_HOOK` before entering `mod_l[1234]_entry`, `validate_page`, or `devalidate_page`. Under Qubes (`CONFIG_XSM` off), dummy policy restricts PV64 stubdom foreign mappings to its target HVM qube.
- Leads: none.

### l. Chunk XSA history and completeness of past fixes
- `xsa-history.tsv` lists `-` for `xen/arch/x86/mm.c`, but upstream git history shows prior fixes in this range including XSA-240, XSA-299 (`1b6fa638d2`, `18b0ab6978`, `3c15a2d8cc`, `c40b33d726`, `4e70f4476c`), XSA-344/378 (IOMMU unmap/map), XSA-373 (`42a572a38e`, `03cf7ca23e`), and XSA-386/389 (`c1c9cae3a9`).
- Re-checked XSA-299 partial validation/devalidation and `old_guest_table` fixes at `mm.c:1586-1639`, `1788-1835`, `1951-1961`, `1982-1992`, and `2768-2781`: those fixes did not cover `i == 0` in `promote_l[34]_table` or `i == 511` with `PGT_partial` in `demote_l[34]_table` / `_put_final_page_type`.
- Leads: `X43-0039-01`, `X43-0039-02`.
