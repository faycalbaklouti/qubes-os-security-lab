# Bug-Class Checklist — Chunk X44-0201 (`xen/common/xmalloc_tlsf.c:1-741`, tree `r44`)

Scope note cross-check against `scope.tsv`: `scope.tsv` classifies `xen/common/xmalloc_tlsf.c` as class `G` ("core services every hypercall and exit path uses... allocation"). This matches the code for the 17 runtime allocator functions (`_xmalloc`, `_xzalloc`, `xfree`, `xmalloc_whole_pages`, `xmem_pool_alloc`, `xmem_pool_free`, `xmalloc_pool_get`, `xmalloc_pool_put`, `add_padding`, `strip_padding`, and the 7 TLSF helpers). Seven built functions are unreachable by any guest (or even dom0) under Qubes x86_64 defaults: `tlsf_init` and `xmem_pool_create` run strictly once during early BSP boot (`arch/x86/setup.c:1089`, before `smp_prepare_cpus()`), `xmem_pool_get_used_size`, `xmem_pool_get_total_size`, `xmem_pool_destroy`, and `xmem_pool_maxalloc` have no runtime callers, and `_xrealloc` has no reachable x86_64 caller (`arm/iommu_fwspec.c` is ARM-only, `common/llc-coloring.c` requires unset `CONFIG_LLC_COLORING`, and `common/vmap.c:_xvrealloc` has zero callers in `r44`).

## a. Sizes, counts, and indices from a guest (overflow, truncation, signedness, off-by-one, missing upper bound)
- Checked all macros and constants (`xmalloc_tlsf.c:35-56`): `MEM_ALIGN` (16), `MEM_ALIGN_MASK` (`~15UL`), `PTR_MASK` (`7UL`), `BLOCK_SIZE_MASK` (`0xFFFFFFF8UL`), `BHDR_OVERHEAD` (16), `MIN_BLOCK_SIZE` (16), `sizeof(struct bhdr)` (32), `REAL_FLI` (24), `MAX_SLI` (32).
- Checked `MAPPING_SEARCH` (128-156), `MAPPING_INSERT` (163-176), `FIND_SUITABLE_BLOCK` (182-204), `ADD_REGION` (284-302), and `xmem_pool_alloc` (385-464): exhaustively verified all sub-page sizes `1..4095` passed from `_xmalloc` (line 628 guard `size < PAGE_SIZE`). All `ROUNDUP_SIZE`, `MAPPING_SEARCH`, `fl` (`0..6 < REAL_FLI`), `sl` (`0..31 < MAX_SLI`), signed `int t` bitmask (`t <= 63`), `~0u << *sl`, `~0u << (*fl + 1)`, and split arithmetic (`tmp_size >= sizeof(struct bhdr)`) stay in bounds with zero underflow, overflow, or misalignment.
- Checked `_xmalloc` (607-638): zero-size returns `ZERO_BLOCK_PTR` (613-614); `align < MEM_ALIGN` clamps to `16` (617-618); `size += align - MEM_ALIGN` is guarded against unsigned wrap at line 622 (`if ( size < align - MEM_ALIGN ) return NULL;`); whole-page fallback passes recovered exact `size - align + MEM_ALIGN` (631).
- Checked `xmalloc_whole_pages` (540-563) and `xfree` (712-741): `get_order_from_bytes(max(align, size))` returns `order > MAX_ORDER (20)` for any request `> 4 GiB` (including values near `ULONG_MAX`), which `alloc_xenheap_pages` rejects with `NULL` (`page_alloc.c:995`) before `PAGE_ALIGN(size)` or `PFN_UP(size)`. For all succeeding allocations (`order <= 20`), `PFN_UP(size) <= 2^20` fits without truncation in `unsigned int` `PFN_ORDER`, `PAGE_SIZE << i` never overflows 64-bit `long`, `1 << i` in `xfree:728-730` stays within `i <= 20 < 31`, and tail trimming + reverse buddy freeing cover exact page sets `[N, 2^order - 1]` and `[0, N - 1]`.
- Checked `add_padding` (590-605) and `strip_padding` (576-588): sub-page TLSF blocks lie strictly inside `(region, region + 4080)`, `pad = -(long)p & (align - 1)` is a multiple of 16 in `16..2032` (`>= BHDR_OVERHEAD`), writes `b->size = pad | FREE_BLOCK` inside `[p, q)`, and never produces a page-aligned pointer.
- Unreachable latent defects noted (zero guest or dom0 reachability in Qubes `r44`): `_xrealloc` lines 686-690/705 omit subtracting alignment padding `ptr - p` from `curr_size`, causing an out-of-bounds read at `memcpy` line 705 when growing a padded TLSF block, and lines 691-699 shift `p` via `add_padding` without `memmove` when `align` changes in place; `xmem_pool_alloc:416` has a `>` off-by-one on `max_size` (`xenpool->max_size == 0`); `xmem_pool_get_total_size:359` uses `num_regions - 1` (0 callers); `xmem_pool_maxalloc:520` returns `4064` truncated to `int` even though `MAPPING_SEARCH` caps `xenpool` at `4032` (0 callers).
- Leads produced: none.

## b. Guest-controlled array indices without `array_index_nospec()` / `evaluate_nospec()`
- Checked all array accesses in `xmalloc_tlsf.c`: `p->sl_bitmap[*fl]` (185, 198, 219, 220, 245, 246, 276) and `p->matrix[*fl][*sl]` (191, 199, 212-215, 240-243, 272-275).
- Checked speculative path past `_xmalloc:628` (`if ( size < PAGE_SIZE )`) into `xmem_pool_alloc` -> `MAPPING_SEARCH` -> `FIND_SUITABLE_BLOCK`: Qubes `r44` enables `CONFIG_SPECULATIVE_HARDEN_LOCK=y`, so `spin_lock(&pool->lock)` (`xmem_pool_alloc:406`, `xen/include/xen/spinlock.h:244`) executes `block_lock_speculation()` (`lfence`) before `MAPPING_SEARCH` and `FIND_SUITABLE_BLOCK`, preventing speculative out-of-bounds indexing into `sl_bitmap` or `matrix`.
- Leads produced: none.

## c. Guest memory read twice (double fetch) / `copy_*_guest` / `guest_handle_okay`
- Searched `xmalloc_tlsf.c` for guest memory accesses and guest handles: none exist. The allocator operates exclusively on Xen-private heap pointers and `struct bhdr`/`struct xmem_pool` metadata.
- Leads produced: none.

## d. Locking, RCU, races with vCPU or domain teardown, use-after-free
- Checked `pool_list_lock` (69, 343-345, 376-378): only used in boot-only `xmem_pool_create` and uncalled `xmem_pool_destroy`.
- Checked `pool->lock` (103, 406-460, 478-515): held across all `fl_bitmap`, `sl_bitmap`, `matrix`, `bhdr`, `used_size`, and `num_regions` mutations.
- Checked lock drop in `xmem_pool_alloc:419-424`: no pool block pointer is carried across the drop during `pool->get_mem(pool->grow_size)`, `ADD_REGION` adds the freshly allocated private page under the re-acquired lock, and `retry_find` re-runs `MAPPING_SEARCH` (idempotent) and `FIND_SUITABLE_BLOCK` from scratch while keeping `pool->lock` held.
- Checked lock nesting in `xmem_pool_free:504`: `pool->put_mem(b)` (`free_xenheap_page` -> `free_heap_pages`) acquires `heap_lock` while `pool->lock` is held. Verified `xen/common/page_alloc.c` never calls `xmalloc`/`xfree` while holding `heap_lock` (`init_node_heap` at `page_alloc.c:648-649` runs without `heap_lock` during boot/hotplug), so lock order `pool->lock -> heap_lock` has no ABBA inversion. (Upstream commit `e33b6d11fe` later dropped `pool->lock` before `put_mem` to reduce contention under sparse directmap TLB flushes, which is not enabled in Qubes `r44`.)
- Checked lazy init of `xenpool` (`_xmalloc:625-626`, `tlsf_init:565-570`): triggered during early single-CPU BSP boot (`arch/x86/setup.c:1089`, well before `smp_prepare_cpus()` at line 2112), and `xenpool` is never destroyed (`xmem_pool_destroy` has 0 callers).
- No RCU, vCPU, or domain-teardown state is managed in this file.
- Leads produced: none.

## e. Reference counts (pages, domains, RCU domain locks, grant maps)
- Checked xenheap page lifecycle in `xmalloc_pool_get`/`xmalloc_pool_put`, `xmem_pool_alloc`/`xmem_pool_free`, `xmalloc_whole_pages`, and `xfree`: `xmalloc_tlsf.c` only uses unowned xenheap pages (`alloc_xenheap_page`/`alloc_xenheap_pages`/`free_xenheap_page`/`free_xenheap_pages`) and manipulates no domain or grant reference counts.
- Verified exact page accounting: `xmalloc_whole_pages` trims tail pages `[PFN_UP(size), 2^order - 1]` and records `PFN_ORDER = PFN_UP(size)`; `xfree` clears `PFN_ORDER` and frees `[0, PFN_UP(size) - 1]`. Emptied TLSF regions are returned via `put_mem` once all blocks coalesce (`b->prev_hdr == NULL` and next block is sentinel).
- Leads produced: none.

## f. Error paths leaving state half-updated
- Checked every error return: `xmem_pool_create:324` (returns `NULL` before `list_add_tail`), `xmem_pool_alloc:399-400` (returns `NULL` before lock), `xmem_pool_alloc:414-418` (`out_locked` unlocks and returns `NULL`), `xmem_pool_alloc:420-421` (`get_mem` failure returns `NULL` with lock already dropped), `xmalloc_whole_pages:548-549` (returns `NULL` cleanly), `_xmalloc:622-623` (overflow returns `NULL`), `_xmalloc:630-631` (falls back to `xmalloc_whole_pages` with original `size`), `_xzalloc:644` (returns `NULL` on `_xmalloc` failure), `_xrealloc:678-679,703-707` (preserves `ptr` on failure; unreachable in `r44`).
- Leads produced: none.

## g. Hypercall continuations and preemption (unbounded work)
- No hypercall continuations exist in this file.
- Checked every loop/goto: `xmem_pool_alloc:407/424` (`retry_find`) runs at most twice because `ADD_REGION` inserts a `4064`-byte free block into `(5, 31)` and `pool->lock` stays held across `goto retry_find`, guaranteeing `FIND_SUITABLE_BLOCK` succeeds for every `size <= 4064`; `xmalloc_whole_pages:551` loops `order <= MAX_ORDER (20)` times; `xfree:726` loops at most `MAX_ORDER + 1 (21)` times. All other functions are loop-free O(1).
- Leads produced: none.

## h. `ASSERT()`-only checks and guest-reachable `BUG()`/`BUG_ON()`/`domain_crash()`/`panic()`
- `CONFIG_DEBUG` and `CONFIG_XMEM_POOL_POISON` are both unset in Qubes `r44` `xen/.config`.
- Audited all 11 `ASSERT`/`ASSERT_ALLOC_CONTEXT` sites (391, 471, 531, 560, 584, 599, 611, 616, 636, 661, 696, 714):
  - `ASSERT_ALLOC_CONTEXT()` (391, 471, 611, 714): caller context contract (non-IRQ, IRQs enabled).
  - `ASSERT(size == PAGE_SIZE)` (531), `ASSERT(PFN_ORDER(...) == PFN_UP(size))` (560), `ASSERT(!(b->size & FREE_BLOCK))` (584), `ASSERT(q > p)` (599), alignment assertions (636, 696): hold mathematically for all valid reachable inputs.
  - `ASSERT((align & (align - 1)) == 0)` (616, 661): audited all direct x86 callers of `_xmalloc`/`_xzalloc` (`vpmu_intel.c:460` passes `sizeof(struct xen_pmu_intel_ctxt) == 64`, `io_apic.c:2005` passes `8`, `hvm.c:660` passes `PAGE_SIZE`, `cpumask.h` passes `sizeof(long) == 8`, macros pass `__alignof__` or `SMP_CACHE_BYTES == 64`); all are compile-time powers of 2.
- Audited all 4 `BUG`/`BUG_ON` sites (258, 318, 569, 724):
  - `EXTRACT_BLOCK:258` (`BUG()`): compiled out (`CONFIG_XMEM_POOL_POISON` is unset).
  - `xmem_pool_create:318` and `tlsf_init:569`: boot-only with fixed valid constants (`0`, `PAGE_SIZE`).
  - `xfree:724` (`BUG_ON((unsigned long)p & ((PAGE_SIZE << order) - 1))`): always false for valid allocations from `xmalloc_whole_pages` because buddy allocation alignment `PAGE_SIZE << orig_order` satisfies `orig_order >= order`. Only reachable if an external caller passes a bogus page-aligned pointer or corrupts `PFN_ORDER`.
- Leads produced: none.

## i. Uninitialized data copied to a guest
- `xmalloc_tlsf.c` never copies data to a guest.
- `_xmalloc` returns uninitialized memory by contract (reused TLSF block after zeroing the first 16 bytes `free_ptr` in `EXTRACT_BLOCK_HDR:223`, or `MEMF_no_scrub` xenheap pages from `xmalloc_whole_pages`).
- `_xzalloc` (640-645) unconditionally calls `memset(p, 0, size)` before returning (`x86_64` `memset.S` safely performs zero writes when `size == 0` on `ZERO_BLOCK_PTR`), ensuring zeroed storage for all `xzalloc*` callers.
- Leads produced: none.

## j. 32-bit compat translation; PV/HVM/PVH differences; other vCPU state
- `CONFIG_PV32` is unset; Xen runs 64-bit x86_64 (`sizeof(void *) == 8`, `sizeof(long) == 8`).
- `xmalloc_tlsf.c` has no compat translation paths, no PV/HVM/PVH branching, and reads no vCPU state.
- Leads produced: none.

## k. XSM checks
- `CONFIG_XSM` is unset in Qubes `r44` `xen/.config`.
- Low-level allocator functions are internal hypervisor primitives with no direct guest entry point; caller hypercall handlers enforce privilege/XSM and quota checks before allocating.
- Leads produced: none.

## l. Chunk's own XSA history
- `xsa-history.tsv` lists no XSAs (`-`) for `xen/common/xmalloc_tlsf.c`.
- Reviewed the historical integer-overflow hardening commit `cf38b4926e` (`xmalloc: guard against integer overflow`): verified that all three overflow checks (`xmem_pool_alloc:399`, `_xmalloc:622`, `_xrealloc:678`) and `xmalloc_whole_pages`'s `MAX_ORDER` rejection remain intact and complete in `r44`.
- Leads produced: none.
