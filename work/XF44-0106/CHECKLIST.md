# Bug-Class Checklist — X44-0106 (`xen/arch/x86/domain_page.c:1-338`)

Tree: `r44` (Xen 4.22.0 + Qubes `main` queue; `CONFIG_ARCH_MAP_DOMAIN_PAGE=y`, `CONFIG_PDX_OFFSET_COMPRESSION=y` with `CONFIG_PDX_OFFSET_TBL_ORDER=6`, `CONFIG_PV=y`, `CONFIG_HVM=y`, `# CONFIG_PV32 is not set`, `# CONFIG_SHADOW_PAGING is not set`, `# CONFIG_BIGMEM is not set`, `# CONFIG_XSM is not set`, `# CONFIG_DEBUG is not set` so `NDEBUG` is defined).

## Scope and Reachability Note Verification (`scope.tsv`)

`scope.tsv` lists `xen/arch/x86/domain_page.c` as class `G` with the note:
> memory ops: XENMEM_* and MMU hypercalls, p2m, page references and HAP for every qube; XENMEM_access_op only from the stub domain on its target; altp2m, PoD and nested p2m are off unless configured

Verification against code:
- Class `G` is accurate: HVM, PVH, PV64 stub domains, and HVM driver domains all reach `map_domain_page()`, `unmap_domain_page()`, `map_domain_page_global()`, `unmap_domain_page_global()`, and `domain_page_map_to_mfn()` via memory ops, MMU/p2m/IOMMU walks, grant ops, event-channel FIFO ops, `VCPUOP_*`, and HVM/viridian helpers.
- Refinement of reachability by domain type: the per-domain mapcache paths in `mapcache_current_vcpu()`, `map_domain_page()`, and `unmap_domain_page()` execute only for PV vCPUs (`is_pv_vcpu(v)` and `dcache->inuse != NULL`), which under Qubes defaults means PV64 stub domains (and dom0 if PV), not PVH/HVM AppVMs or HVM driver domains. `mapcache_domain_init()` and `mapcache_vcpu_init()` are invoked only during privileged domain/vCPU creation (`arch_domain_create` / `arch_vcpu_create`), not directly by untrusted guests.

---

## Per-Class Review

### a. Sizes, counts, and indices from a guest (overflow, truncation, signedness, off-by-one, missing upper bound)
- Checked all integer arithmetic, shifts, bitmaps, and bounds comparisons in `xen/arch/x86/domain_page.c:1-338`:
  - `map_domain_page()` (`domain_page.c:72`), `mapcache_domain_init()` (`domain_page.c:234`), and `map_domain_page_global()` (`domain_page.c:305`): checked the NDEBUG directmap boundary check `mfn_x(mfn) <= PFN_DOWN(__pa(HYPERVISOR_VIRT_END - 1))` (and `max_page <= ...`). Under `CONFIG_PDX_OFFSET_COMPRESSION` (default on x86 in `r44`), `__pa(HYPERVISOR_VIRT_END - 1)` indexes `pdx_pfn_lookup[DMAPOFF_TBL_IDX(5 TiB - 1)]`, which is neither valid on unpopulated PDX slots nor globally monotonic across region boundaries. This yields both false positives (valid RAM MFNs whose directmap VA is `>= HYPERVISOR_VIRT_END`, unmapped in PV L4 tables, pass the check) and false negatives (RAM MFNs above 5 TiB physical whose compressed directmap VA is `< HYPERVISOR_VIRT_END` fail the check). **Lead: X44-0106-01.**
  - `mapcache_domain_init()` (`domain_page.c:234`): also checked off-by-one between exclusive `max_page` and inclusive `PFN_DOWN(__pa(HYPERVISOR_VIRT_END - 1))`; using `<=` is conservative by 1 page (allocates mapcache one page early) and not an under-check.
  - `mapcache_domain_init()` (`domain_page.c:238-245`): checked `bitmap_pages = PFN_UP(BITS_TO_LONGS(MAPCACHE_ENTRIES) * sizeof(long))` and `BUILD_BUG_ON` against `PERDOMAIN_SLOT_MBYTES << 20` (1 GiB). With `MAX_VIRT_CPUS = 8192` and `MAPCACHE_VCPU_ENTRIES = 16`, `MAPCACHE_ENTRIES = 131072` (512 MiB of slots), `bitmap_pages = 4`, leaving 512 MiB minus 11 guard/bitmap pages; no overflow.
  - `mapcache_vcpu_init()` (`domain_page.c:258-259`): checked `ents = d->max_vcpus * MAPCACHE_VCPU_ENTRIES` (`<= 8192 * 16 = 131072`, bounded by `arch_sanitise_domain_config()` at `arch/x86/domain.c:608-610`) and `nr = PFN_UP(BITS_TO_LONGS(ents) * sizeof(long))` (`<= 4`); no overflow.
  - `map_domain_page()` (`domain_page.c:94`, `113-127`, `157`): checked `hashent->refcnt++` (`uint32_t`, cannot overflow in non-recursive hypercall paths), `find_next_zero_bit(..., dcache->entries, dcache->cursor)` (handles `cursor >= entries` cleanly in `asm/bitops.h:375`), `accum | (prev & BITMAP_LAST_WORD_MASK(dcache->entries))` (correctly masks trailing bits in the last word for any `entries > 0`), and `pfn_to_paddr(idx)` (`idx < 131072`, cast to `paddr_t` before `<< 12`).
  - `unmap_domain_page()` (`domain_page.c:187`): `idx = PFN_DOWN(va - MAPCACHE_VIRT_START)` checked for `va` in `[MAPCACHE_VIRT_START, MAPCACHE_VIRT_END)`.
  - Unused macros `mapcache_l2_entry` and `MAPCACHE_L2_ENTRIES` (`domain_page.c:57-58`): dead macros, no runtime effect.
- Leads produced: **X44-0106-01**.

### b. Guest-controlled array indices without `array_index_nospec()` / `evaluate_nospec()`
- Checked all array/table indexing in the file:
  - `vcache->hash[MAPHASH_HASHFN(mfn_x(mfn))]` (`domain_page.c:89`, `131`, `133`, `189`): `MAPHASH_HASHFN(pfn)` masks with `MAPHASH_ENTRIES - 1` (`& 7`), and `mfn` is already an internal validated MFN; the bitwise mask guarantees index `0..7` even speculatively (no branch-based bounds check to bypass).
  - `__linear_l1_table[l1_linear_offset(...)]` (`domain_page.c:60`, `337`): indexed by internal `idx < dcache->entries` (selected by Xen bitmap search, not guest index) or internal Xen VA `ptr`.
  - `dcache->inuse[i]` / `dcache->garbage[i]` (`domain_page.c:119-124`): bounded by `dcache->entries` (fixed at domain creation from `d->max_vcpus`).
  - `is_pv_vcpu(v)` (`domain_page.c:31`, `77`, `261`): uses `evaluate_nospec()` inside `is_pv_domain()` (`xen/include/xen/sched.h:1174-1178`).
- Leads produced: none.

### c. Guest memory read twice (double fetch), unchecked guest handles, `copy_from_guest` / `copy_to_guest`
- Checked the entire file (`domain_page.c:1-338`): no guest handles, no `copy_from_guest` / `copy_to_guest`, and no dereference of guest-controlled memory. All reads/writes operate on Xen-owned per-CPU variables, per-domain mapcache structures/bitmaps, and Xen L1 page-table entries (`MAPCACHE_L1ENT`).
- Leads produced: none.

### d. Locking, RCU, races with vCPU/domain teardown, use after free
- Checked all synchronization in `domain_page.c:1-338`:
  - `mapcache_current_vcpu()` (`domain_page.c:21-55`): reads `this_cpu(pgtable_vcpu)` and `current`; if in PV lazy context switch (`this_cpu(curr_vcpu) != curr`), invokes `sync_local_execstate()` (which disables local IRQs inside `__sync_local_execstate()` at `arch/x86/domain.c:2254`), then reloads `this_cpu(pgtable_vcpu)` with `ACCESS_ONCE()` so a concurrent `FLUSH_VCPU_STATE` IPI cannot leave a stale PV vCPU pointer. Note: `is_pv_vcpu(idle_vcpu)` is true (since `idle_domain->options == 0`), so `mapcache_current_vcpu()` can return `idle_vcpu[cpu]` after `sync_local_execstate()`; `map_domain_page()` handles this safely via `if ( !dcache->inuse ) return mfn_to_virt(...)` (`domain_page.c:82`), and `unmap_domain_page()` is only reached for VAs `< DIRECTMAP_VIRT_START` (which can only have been allocated while running on a PV domain's CR3, never `idle_vcpu`).
  - `map_domain_page()` (`domain_page.c:87-164`): disables local IRQs (`local_irq_save`) across per-vCPU hash lookup/update, `spin_lock(&dcache->lock)`, garbage reaping (`xchg(&dcache->garbage[i], 0)`), epoch/TLB flush handling, `set_bit(idx, dcache->inuse)`, `spin_unlock`, and `l1e_write`. Checked cross-vCPU TLB flush ordering: `unmap_domain_page()` always clears `MAPCACHE_L1ENT(idx)` to `l1e_empty()` (`domain_page.c:206, 218`) *before* atomic `set_bit(..., dcache->garbage)` (`208, 220`); during wrap (`114-154`), `map_domain_page()` reaps garbage under `dcache->lock`, flushes local TLB (`flush_tlb_local()`), increments `dcache->epoch`, and records `dcache->tlbflush_timestamp = tlbflush_current_time()` (after `pre_flush()` has already ticked `tlbflush_clock`), ensuring any other CPU with `shadow_epoch != epoch` that has not flushed since the wrap triggers `NEED_FLUSH()` at line 106 and flushes before using a reaped slot. Also checked `dcache->epoch` 32-bit wrap: every `++dcache->epoch` executes `flush_tlb_local()`, which increments `tlbflush_clock`, so the global `tlbflush_clock` shootdown (`new_tlbflush_clock_period`) fires at least as often as `epoch` could wrap.
  - `unmap_domain_page()` (`domain_page.c:181-223`): reads `mfn` from `MAPCACHE_L1ENT(idx)` (which belongs exclusively to this mapping while `inuse` is set and `garbage` is clear), disables local IRQs around `v->arch.pv.mapcache.hash` access, zaps PTE before setting `garbage` bit (atomic `set_bit` synchronizes with `xchg` in `map_domain_page()`).
  - Checked `mapcache_vcpu_init()` (`domain_page.c:264-282`): runs only during sequential vCPU creation (`vcpu_create` enforces ascending `vcpu_id` and `d->max_vcpus` is fixed before vCPU 0 is created), so `ents > dcache->entries` executes only on vCPU 0 before any vCPU runs.
  - Known Xen limitation (noted in upstream commit `622c9a5ba9` and `traps.c:1577`): `map_domain_page()` is not safe from NMI/#MC context if interrupting a CPU inside `map_domain_page()` holding `dcache->lock`, nor from arbitrary IRQ handlers interrupting `unmap_domain_page()`; normal guest-reachable traps (`__page_fault_type` at `traps.c:1579`) explicitly bail on `in_irq()`.
  - `map_domain_page_global()` / `unmap_domain_page_global()`: delegate to `vmap()` / `vunmap()`, which serialize on `vm_lock` and `map_pgdir_lock`.
- Leads produced: none.

### e. Reference counts (page/domain/RCU/grant leaks and underflows on error paths)
- Checked `domain_page.c:1-338`: none of the 8 functions acquire or release `get_page`/`put_page`, `get_domain`/`put_domain`, RCU domain locks, or grant counts.
- Checked internal `hashent->refcnt` (`domain_page.c:94`, `134`, `196-199`): incremented on hash hit in `map_domain_page()`, decremented on matching `hashent->idx == idx` in `unmap_domain_page()`, and only `refcnt == 0` entries can be evicted (`134`, `199`). Note that an entry newly added to `hashent` during `unmap_domain_page()` (`212-213`) starts with `refcnt == 0` (representing a cached, unmapped slot), and its first reuse increments `refcnt` to 1, matching the subsequent `unmap_domain_page()` decrement back to 0. Balanced on all paths.
- Checked `map_domain_page_global()` callers (`common/domain.c:1886`, `common/event_fifo.c:438`, `hvm/hvm.c:2745`, `physdev.c:264`, `hvm/vlapic.c:1700`) for NULL return cleanup: all inspected callers handle NULL and drop references.
- Leads produced: none.

### f. Error paths that leave state half-updated
- Checked error paths in `domain_page.c:1-338`:
  - `mapcache_domain_init()` (`domain_page.c:248-250`): if `create_perdomain_mapping()` fails, `arch_domain_create()` jumps to `fail:` (`arch/x86/domain.c:912, 950`) and calls `free_perdomain_mappings(d)`.
  - `mapcache_vcpu_init()` (`domain_page.c:267-281`): if any of the three `create_perdomain_mapping()` calls fails, it returns `rc` without setting `dcache->entries = ents`; `vcpu_create()` cleans up on failure and partial perdomain mappings are freed on domain destroy (`free_perdomain_mappings`).
  - `map_domain_page_global()` (`domain_page.c:309`): `vmap()` handles partial `map_pages_to_xen()` failure internally by calling `vunmap(va)` and returning `NULL`.
  - Other functions have no fallible error returns.
- Leads produced: none.

### g. Hypercall continuations, preemption, and unbounded work
- Checked loops in `domain_page.c:1-338`:
  - `map_domain_page()` line 119: `for ( i = 0; i < BITS_TO_LONGS(dcache->entries); i++ )`: bounded by `BITS_TO_LONGS(MAPCACHE_ENTRIES) = 2048` longs (at most 16 KiB = 4 pages for an 8192-vCPU PV domain; for a Qubes 1-vCPU PV64 stubdom, `dcache->entries = 16`, so 1 iteration).
  - `map_domain_page()` lines 132-145: `do { ... } while ( i != MAPHASH_HASHFN(...) )`: strictly bounded by `MAPHASH_ENTRIES = 8` iterations.
  - `mapcache_vcpu_init()` line 286: strictly bounded by `MAPHASH_ENTRIES = 8` iterations.
- No guest-controlled loop bounds or unbounded work.
- Leads produced: none.

### h. Release-build `ASSERT()`-only checks, and guest-reachable `BUG()`, `BUG_ON()`, `domain_crash()`, `panic()`
- Audited every `ASSERT` and `BUG_ON` in `domain_page.c:1-338`:
  - `domain_page.c:42, 45`: `ASSERT(curr == idle_vcpu[...])`, `ASSERT(cr3_pa(read_cr3()) == __pa(idle_pg_table))` — invariants maintained by `context_switch()` (`domain.c:2198-2199`).
  - `domain_page.c:93, 95, 96`: `ASSERT(idx < dcache->entries)`, `ASSERT(hashent->refcnt)`, `ASSERT(mfn_eq(...))` — note that if a buggy caller ever passed `INVALID_MFN` (`~0UL`) when `dcache->inuse != NULL`, `hashent->mfn == ~0UL` would match an unused hash entry (`MAPHASHENT_NOTINUSE == 0xffffffff`) and skip the `ASSERT` in `NDEBUG` builds, returning `MAPCACHE_VIRT_START + pfn_to_paddr(0xffffffff)` (`0xffff92003ffff000`, unmapped PML4 slot 292 in PV L4); however passing `INVALID_MFN` is already a fatal caller bug on the directmap path (`mfn_to_virt(~0UL)`). No caller passing guest-controlled `INVALID_MFN` to `map_domain_page()` was identified in this chunk.
  - `domain_page.c:137`: `ASSERT(l1e_get_pfn(MAPCACHE_L1ENT(idx)) == hashent->mfn)` — internal invariant.
  - `domain_page.c:147`: `BUG_ON(idx >= dcache->entries)` — checked exhaustively whether a PV domain can exhaust all `d->max_vcpus * 16` mapcache slots simultaneously (each vCPU can hold at most 8 unmapped cached hash entries in its own `vcache->hash[]`, leaving 8 slots per vCPU for active mappings; exhaustion requires average simultaneous active `map_domain_page()` calls per vCPU `K >= 9`, or `K >= 17` on a 1-vCPU PV64 stubdom). Audited PV-reachable call chains (`do_mmu_update` + `promote_l4/l3/l2/l1_table` + IOMMU + `gnttab_copy` + `#PF` walk): maximum simultaneous active mappings per PV vCPU is at most ~6–7 (`< 9`), so `BUG_ON` at line 147 is not reachable by a guest via normal PV hypercalls unless a caller leaks a mapping.
  - `domain_page.c:179, 182, 185, 195, 196, 204`: `unmap_domain_page()` internal invariants on VAs returned by `map_domain_page()`.
  - `domain_page.c:231`: `ASSERT(is_pv_domain(d))` — guarded by `else if ( is_pv_domain(d) )` at `arch/x86/domain.c:909`.
  - `domain_page.c:299-302`: `ASSERT(!in_irq() && (boot || local_irq_is_enabled()))` — all callers of `map_domain_page_global()` run in hypercall/init context with IRQs enabled.
  - `domain_page.c:319, 335`: `ASSERT` on VA bounds for `unmap_domain_page_global()` and `domain_page_map_to_mfn()`.
  - Note: in `map_domain_page()` (`72`), `mapcache_domain_init()` (`234`), and `map_domain_page_global()` (`305`), the `#ifdef NDEBUG` guards are compiled *in* for Qubes release builds (`# CONFIG_DEBUG is not set`), which is why **X44-0106-01** manifests specifically on release builds (`NDEBUG`).
- Leads produced: **X44-0106-01** (via `#ifdef NDEBUG` directmap fast path).

### i. Uninitialized data copied to a guest (padding, partial structures)
- Checked `domain_page.c:1-338`: no data is copied to guest memory anywhere in this file.
- Leads produced: none.

### j. 32-bit compat translation; PV vs HVM vs PVH differences; state of other vCPUs
- `CONFIG_PV32` is disabled in Qubes (`xen/.config`). No 32-bit compat code exists in `domain_page.c`.
- Checked PV vs HVM/PVH differences:
  - HVM/PVH domains (`!is_pv_vcpu(v)`) get the full directmap (`short_directmap = false` in `init_xen_l4_slots()`, `arch/x86/mm.c:1660`) covering all PML4 slots `262..510` (up to 124.5 TiB), whereas PV domains (`short_directmap = true`, including Qubes PV64 stubdoms) only map slots `256..271` (directmap ends at `HYPERVISOR_VIRT_END`, 5 TiB offset from `DIRECTMAP_VIRT_START`).
  - This PV-vs-PVH/HVM asymmetry directly interacts with **X44-0106-01**: on a host with PVH dom0 and an overshooting `CONFIG_PDX_OFFSET_COMPRESSION` memory map, PVH dom0 and PVH/HVM AppVMs can dereference directmap VAs `>= HYPERVISOR_VIRT_END` without faulting, while a PV64 stub domain faults Xen with a fatal Ring-0 `#PF` when `map_domain_page()` or `map_domain_page_global()` returns a directmap VA `>= HYPERVISOR_VIRT_END`.
  - Also checked `map_domain_page_global()` (`domain_page.c:305`) on false-negative layouts (e.g. 4-socket Granite Rapids): it omits any `is_pv_vcpu()` check and falls back to `vmap()` even for HVM/PVH domains whose directmap covers all RAM.
  - Checked multi-vCPU state: `dcache->inuse`, `dcache->garbage`, `dcache->epoch`, `dcache->cursor`, and `dcache->tlbflush_timestamp` are shared across all vCPUs of a PV domain and synchronized via `dcache->lock` + atomic `set_bit`/`xchg`; `vcache->hash[]` and `vcache->shadow_epoch` are per-vCPU and accessed only by the running vCPU with local IRQs disabled.
- Leads produced: **X44-0106-01**.

### k. XSM checks (privileged operations reachable by stubdom or driver domain)
- `domain_page.c` is a low-level internal Xen mapping facility with no hypercall entry points or XSM policy boundaries; callers perform XSM checks before acquiring MFNs or calling `map_domain_page{_global}()`.
- Leads produced: none.

### l. Chunk's own XSA history
- `xsa-history.tsv` lists `-` for `xen/arch/x86/domain_page.c`.
- However, git history of `r44` / upstream Xen shows two recent security-adjacent changes touching or depending on `domain_page.c`:
  - **XSA-494 / CVE-2026-42488** (commit `622c9a5ba9`, present in `r44` and `r43`): replaced `current`/`override` in `mapcache_current_vcpu()` with `this_cpu(pgtable_vcpu)` updated under disabled IRQs in `switch_cr3_cr4()` (`flushtlb.c:153`) and `pv/domain.c:492`. Checked completeness: every `write_cr3()` path that switches address-space tables (`switch_cr3_cr4`, `pv/domain.c:492`, `smpboot.c:1082`) updates `pgtable_vcpu` with IRQs disabled; `mapcache_current_vcpu()` forces `sync_local_execstate()` when `curr_vcpu != curr` and reloads `pgtable_vcpu` with `ACCESS_ONCE()`. The fix is complete for lazy-switch/shadow-failure CR3 tracking (and `CONFIG_SHADOW_PAGING` is disabled in Qubes).
  - Earlier audit `EXP-U60` noted **XSA-534** (PV mapcache interaction with XPTI when RAM > 5 TiB); `domain_page.c`'s `mapcache_domain_init()` guard (`line 234`) is the gate deciding whether PV mapcache is allocated, which is broken by **X44-0106-01** under `CONFIG_PDX_OFFSET_COMPRESSION`.
- Leads produced: **X44-0106-01**.
