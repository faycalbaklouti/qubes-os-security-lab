# Chunk X44-0206 Bug-Class Checklist

Chunk: `X44-0206` (`r44`, 8 headers, 1,406 lines, 55 functions).
Files covered:
- `xen/include/xen/nodemask.h:1-290`
- `xen/include/xen/nospec.h:1-99`
- `xen/include/xen/notifier.h:1-71`
- `xen/include/xen/numa.h:1-155`
- `xen/include/xen/param.h:1-199`
- `xen/include/xen/pdx.h:1-339`
- `xen/include/xen/pv_console.h:1-33`
- `xen/include/xen/radix-tree.h:1-220`

## a. Sizes, counts, and indices from a guest

- Checked all bit-position and width arguments in `nodemask.h:70-233` (`__node_set`, `__node_clear`, `nodemask_test`, `__node_test_and_set`, `__first_node`, `__next_node`, `__last_node`, `__cycle_node`, and `bitmap_*` wrappers). Every bitmap operation passes fixed `nbits = MAX_NUMNODES` (64). Traced guest-reachable memory allocation callers in `xen/common/memory.c:637-660,1190-1216` and `xen/common/page_alloc.c:860-963,1273-1336`: unprivileged guests cannot inject physical node IDs (`propagate_node()` ignores `XENMEMF_get_node()` for non-hardware/non-control domains), vNUMA translates via dom0-configured `vnode_to_pnode[vnode]` after checking `vnode < d->vnuma->nr_vnodes`, `get_free_buddy()` rejects `node >= MAX_NUMNODES` (`page_alloc.c:895`), and `find_next_bit()` (`arch/x86/include/asm/bitops.h:343`) returns `size` when `offset >= size` (covering `n + 1 >= MAX_NUMNODES` in `__next_node` and `__cycle_node`).
- Checked `numa.h:93-103` (`mfn_to_nid`) and `page_to_nid`: index `pdx >> memnode_shift` into `memnodemap[]`. Traced all callers (`page_alloc.c`, `memory.c:207`, `p2m-pod.c:472`, `x86_64/mm.c`, `numa.c`); every caller passes either an allocated Xen heap `struct page_info` or an `mfn_valid()`-checked RAM frame (`page_alloc.c:1594,1618`).
- Checked `pdx.h:204-243` (`PFN_TBL_IDX`, `PDX_TBL_IDX`, `MADDR_TBL_IDX`, `DMAPOFF_TBL_IDX`, `pfn_to_pdx_xlate`, `pdx_to_pfn_xlate`, `maddr_to_directmapoff_xlate`, `directmapoff_to_maddr_xlate`): all four table indices mask with `& PDX_TBL_MASK` (`CONFIG_PDX_NR_LOOKUP - 1`). Checked shift widths (`pfn_index_shift`, `pdx_index_shift` set in `xen/common/pdx.c:420-433,479` from physical PFNs <= 40 bits, so `shift + PAGE_SHIFT <= 52 < 64`), and checked offset subtraction/addition arithmetic (`pfn_pdx_lookup[idx] <= ranges[i].base_pfn`, 64-bit `paddr_t` left shift by `PAGE_SHIFT` cannot overflow).
- Checked `radix-tree.h:173-203` (`radix_tree_int_to_ptr`, `radix_tree_ptr_to_int`, `radix_tree_ulong_to_ptr`, `radix_tree_ptr_to_ulong`): on x86_64 (`sizeof(long) == 8`, `sizeof(int) == 4`), `radix_tree_int_to_ptr` uses unsigned left shift `((unsigned long)val << 2) | 2` so all 32-bit signed `int` values round-trip without UB or truncation; `radix_tree_ulong_to_ptr` callers (`xen/common/grant_table.c:1261,1275,1304,1590`) pass `union maptrack_node::raw` (`grant_table.c:988-1001`), which reserves the top 2 bits (`_0 : 2`, zeroed) and bounds `rd`/`wr` to 31-bit bitfields with explicit overflow checks (`grant_table.c:1271-1272`).
- Checked `param.h:193` (`no_config_param`: `e - s` length calculation) — boot command-line `__init` only (`arch/x86/pv/domain.c:27-53`).
- Leads: none.

## b. Guest-controlled array indices without array_index_nospec() or evaluate_nospec()

- Checked `nospec.h:24-88`: `array_index_nospec()` expands to x86 `asm/nospec.h:50-60` (`cmp; sbb`) under `CONFIG_SPECULATIVE_HARDEN_ARRAY=y`; `block_lock_speculation()` and `lock_evaluate_nospec()` expand to `lfence` alternatives under `CONFIG_SPECULATIVE_HARDEN_LOCK=y`.
- Checked `pdx.h:207-243`: `pfn_pdx_lookup[PFN_TBL_IDX(pfn)]`, `pdx_pfn_lookup[PDX_TBL_IDX(pdx)]`, `pfn_pdx_lookup[MADDR_TBL_IDX(ma)]`, and `pdx_pfn_lookup[DMAPOFF_TBL_IDX(off)]` all apply bitwise `& PDX_TBL_MASK`, which bounds the lookup index to `[0, CONFIG_PDX_NR_LOOKUP)` even under speculative execution. `xen/common/pdx.c:52` also applies `evaluate_nospec(invalid)` in `__mfn_valid()` before callers use `pfn_to_pdx()` to index `pdx_group_valid` or `frame_table`.
- Checked `numa.h:99` (`memnodemap[pdx >> memnode_shift]`): callers only pass Xen-owned heap `struct page_info` or `mfn_valid()`-checked frames (guarded by `evaluate_nospec` in `__mfn_valid()`).
- Checked `nodemask.h` (`bits` bitmap operations): all guest-reachable paths operate on host/domain node IDs, not guest-supplied array indices.
- Checked `radix-tree.h`, `notifier.h`, `param.h`, `pv_console.h`: no array indexing in these headers.
- Leads: none.

## c. Guest memory read twice (double fetch) and guest handle copies

- Checked all 8 headers (`nodemask.h`, `nospec.h`, `notifier.h`, `numa.h`, `param.h`, `pdx.h`, `pv_console.h`, `radix-tree.h`) for any `copy_from_guest`, `copy_to_guest`, `__copy_*`, `guest_handle_*`, or direct guest memory dereference.
- None of the 55 functions or macros in this chunk reads or writes guest memory directly (`pv_console_puts` is an empty inline no-op stub under `!CONFIG_XEN_GUEST`).
- Leads: none.

## d. Locking, RCU, teardown races, and use-after-free

- Checked `radix-tree.h:133-162` (`radix_tree_deref_slot`, `radix_tree_deref_retry`, `radix_tree_replace_slot`): `radix_tree_replace_slot` uses `rcu_assign_pointer(*pslot, item)`. Verified all 7 call sites: `xen/common/grant_table.c:1274,1303,1589` hold `grant_write_lock(lgt)` across slot lookup and replacement; `xen/arch/x86/irq.c:1337,1346,2483,2853` hold `write_lock(&d->event_lock)` (asserted in `map_domain_pirq`, `unmap_domain_pirq`, `pirq_guest_unbind`, `map_domain_emuirq_pirq`). `radix_tree_deref_slot` and `radix_tree_deref_retry` are unbuilt/unused.
- Checked `nodemask.h`: `__node_set`/`__node_clear`/`__node_test_and_set` use atomic bitops (`set_bit`, `clear_bit`, `test_and_set_bit`). Checked `d->node_affinity` reads in `get_free_buddy` (`page_alloc.c:881-882`) and updates in `domain_set_node_affinity`/`domain_update_node_affinity` (`d->node_affinity_lock`), and `node_scrubbing` bit synchronization in `node_to_scrub`/`scrub_free_pages`.
- Checked `pdx.h:216-243`: all PDX offset tables and shifts (`pfn_pdx_lookup`, `pdx_pfn_lookup`, `pfn_index_shift`, `pdx_index_shift`) are `__ro_after_init` (`xen/common/pdx.c:313-319`), so no runtime write races exist.
- Checked `nospec.h:74-88`: `block_lock_speculation()` and `lock_evaluate_nospec()` emit speculation barriers on lock acquire/trylock sites (`spinlock.h`, `rwlock.h`, `seqcount.h`, `pci.h`, `mm-locks.h`, `asm/mm.h`) without altering lock ownership or release ordering.
- Checked `notifier.h`, `numa.h`, `param.h`, `pv_console.h`: `notifier.h` and `param.h` are CPU-hotplug/boot only; `numa.h` `memnodemap` is set at boot/memory hotplug; `pv_console.h` stubs are no-ops.
- Leads: none.

## e. Reference counts (pages, domains, RCU, grant map counts)

- Checked all 8 headers for any page, domain, or RCU reference-count acquisition/release: none of the 55 functions acquires or drops `get_page`/`put_page`, `get_domain`/`put_domain`, or `rcu_lock_domain_by_id`.
- Checked grant maptrack refcount encoding/decoding in `radix-tree.h:192-203` (`radix_tree_ulong_to_ptr`, `radix_tree_ptr_to_ulong`) and its sole callers in `xen/common/grant_table.c:1248-1317,1563-1596`: `union maptrack_node` keeps 31-bit `rd` and 31-bit `wr` counts strictly inside the 62 usable bits, checks overflow on increment (`grant_table.c:1271-1272`), rolls back on `iommu_legacy_map` failure (`grant_table.c:1297-1308`), and deletes the radix-tree entry when `node.raw` returns to zero (`grant_table.c:1586-1587`).
- Leads: none.

## f. Error paths leaving state half-updated

- Checked every function in the chunk with side effects or rollback interaction:
  - `nodemask.h` (`__node_set`, `__node_clear`, `__node_test_and_set`, `__nodes_*`): single bitmap mutation operations; callers (`page_alloc.c:1327-1328`, `x86_64/mm.c:1333-1334`, `sched/core.c:1892-1894`) handle cleanup on failure.
  - `radix-tree.h:158-162` (`radix_tree_replace_slot`): single atomic pointer store via `rcu_assign_pointer`; checked caller error paths in `grant_table.c:1294-1308` (reverts `node.cnt.rd/wr` or deletes entry on IOMMU failure) and `arch/x86/irq.c:1324-1329,2858-2862` (cleans up on insert error before replacing).
  - `notifier.h:60-69` (`notifier_from_errno`, `notifier_to_errno`): pure errno-to-notifier bit encoding/decoding (CPU hotplug only).
  - `nospec.h`, `numa.h`, `param.h`, `pdx.h`, `pv_console.h`: read-only computations, barriers, logging, or empty stubs.
- Leads: none.

## g. Hypercall continuations and preemption

- Checked all loops across the 8 headers: only one loop exists in the entire chunk, `__last_node()` (`nodemask.h:203-211`), which iterates at most `MAX_NUMNODES` (64) bits and is only called by dom0-only `XEN_SYSCTL_numainfo` (`common/sysctl.c:297`).
- No other function in the chunk contains loops, continuations, or unbounded guest-controlled work.
- Leads: none.

## h. ASSERT()-only checks and reachable BUG() / BUG_ON() / domain_crash() / panic()

- Enumerated every `ASSERT` and `BUG_ON` in the chunk (note: `CONFIG_DEBUG` is unset in Qubes `r44`):
  - `numa.h:98`: `ASSERT((pdx >> memnode_shift) < memnodemapsize);` and `numa.h:100`: `ASSERT(nid < MAX_NUMNODES && node_data[nid].node_spanned_pages);` in `mfn_to_nid()`. Checked all callers: only Xen-allocated heap pages or `mfn_valid()`-checked RAM MFNs reach `mfn_to_nid()`, so these invariants hold in release builds.
  - `param.h:193`: `ASSERT(e >= s);` in `no_config_param()`. Boot-only (`__init` `parse_pv`), unreachable by guests.
  - `radix-tree.h:160`: `BUG_ON(radix_tree_is_indirect_ptr(item));` in `radix_tree_replace_slot()`. Checked all 7 callers (`arch/x86/irq.c:1337,1346,2483,2853`; `common/grant_table.c:1274,1303,1589`): every caller passes `radix_tree_int_to_ptr(...)` or `radix_tree_ulong_to_ptr(...)`, which computes `(val << 2) | 2` with bit 0 unconditionally cleared, so `BUG_ON` cannot be triggered.
  - `radix-tree.h:176`: `ASSERT((_ptr >> 2) == val);` in `radix_tree_int_to_ptr()`. Always true for all 32-bit `int` values on 64-bit x86.
  - `radix-tree.h:182`: `ASSERT(((long)ptr & 0x3) == 0x2);` in `radix_tree_ptr_to_int()`. Callers (`asm/irq.h:213,220`) check non-NULL and only read entries created by `radix_tree_int_to_ptr()`.
  - `radix-tree.h:195`: `ASSERT((ptr >> 2) == val);` in `radix_tree_ulong_to_ptr()`. Sole caller (`grant_table.c`) passes `union maptrack_node::raw` whose top 2 bits (`_0 : 2`) are always 0.
  - `radix-tree.h:201`: `ASSERT(((unsigned long)ptr & 0x3) == 0x2);` in `radix_tree_ptr_to_ulong()`. Sole caller (`grant_table.c:1265,1571`) checks `likely(slot)` under `grant_write_lock` and only reads entries created by `radix_tree_ulong_to_ptr()`.
- Leads: none.

## i. Uninitialised data copied to a guest

- Checked all 8 headers for structure initialization or guest buffer writes: none of these headers copies structures to a guest.
- Checked `nodemask.h:239-257` (`NODE_MASK_ALL`, `NODE_MASK_NONE`) and `radix-tree.h:75` (`RADIX_TREE_INIT()`): fully initialize their internal structures. Checked `grant_table.c:1250` (`union maptrack_node node = { .cnt.rd = ..., .cnt.wr = ... };`): zero-initializes reserved `_0` bits.
- Leads: none.

## j. 32-bit compat translation, PV/HVM/PVH differences, and cross-vCPU state

- Checked `CONFIG_PV32` (unset in Qubes `r44`), `sizeof(long) == 8` on x86_64:
  - `radix-tree.h:173-203` pointer-tagging bit shifts depend on 64-bit `unsigned long` (`BITS_PER_LONG == 64`), holding all 32-bit `int` values and 62-bit `unsigned long` values safely across PV (stubdom), PVH, and HVM callers.
  - `pdx.h:224-243`: 64-bit `unsigned long` and `paddr_t` are uniform across PV, HVM, and PVH; x86 uses `asm/pdx.h` `PDX_ASM_GOTO` alternative patched at boot across all CPUs.
  - `nospec.h:52-62`: `array_index_nospec` enforces `BUILD_BUG_ON(sizeof(_i) > sizeof(long))` and `BUILD_BUG_ON(sizeof(_s) > sizeof(long))`; `block_lock_speculation` / `lock_evaluate_nospec` apply identically across PV, HVM, and PVH paths.
  - `nodemask.h`, `numa.h`: `MAX_NUMNODES` is 64 (`1` unsigned long); `d->last_alloc_node` and `d->node_affinity` are shared across vCPUs of a domain and safely bounded in `get_free_buddy()`.
- Leads: none.

## k. XSM checks for stub domains and driver domains

- Checked all 8 headers and their entry-point callers under Qubes defaults (`CONFIG_XSM` unset, dummy policy in `xen/include/xsm/dummy.h`):
  - No XSM-gated privileged operation is implemented inside these 8 headers.
  - Checked dom0-only callers reaching `nodemask.h`, `notifier.h`, `param.h`: `XEN_SYSCTL_numainfo`/`physinfo`, `XEN_DOMCTL_setnodeaffinity`, `memory_add`, and CPU hotplug `platform_op` are restricted to dom0 by their top-level hypercall handlers before reaching these helpers.
  - Checked driver-domain and stub-domain reachable paths: `grant_table.c` IOMMU `maptrack_tree` (`radix-tree.h` for driver domains with PCI passthrough) and `physdev_hvm_map_pirq` / `hvm_inject_msi` (`arch/x86/irq.c` using `radix-tree.h` for HVM/stubdom) enforce their own domain/permission checks before modifying radix-tree slots.
- Leads: none.

## l. Chunk XSA history re-audit

- **XSA-453 (`xen/include/xen/nospec.h`, commit `7ef0084418e1` + 4 follow-ups):** Added `block_lock_speculation()` (`nospec.h:74-79`) and `lock_evaluate_nospec()` (`nospec.h:81-88`) to block speculative execution into lock-protected critical regions. Verified in `r44`: `CONFIG_SPECULATIVE_HARDEN_LOCK=y` is enabled in Qubes `xen/.config`, both helpers are `always_inline` (preventing call-fallthrough speculation bypass), `arch_block_lock_speculation()` emits `lfence`, and `arch_lock_evaluate_nospec()` emits `lfence` on both true and false branches (`arch/x86/include/asm/nospec.h:65-89`). All spinlock, rspinlock, nrspinlock, rwlock, percpu_rwlock, seqcount, pcidevs, page_lock, and mm-locks wrappers invoke them. (Note: as upstream designed in `7ef0084418e1`, runtime engagement defaults off via `opt_lock_harden = false` in `arch/x86/spec_ctrl.c:67,2190` unless `spec-ctrl=lock-harden` is passed on the boot command line; the `nospec.h` implementation itself is complete.)
- **XSA-380 (`xen/include/xen/radix-tree.h`, commit `9781b51efde2` + 5 follow-ups):** Added `radix_tree_ulong_to_ptr()` (`radix-tree.h:192-197`) and `radix_tree_ptr_to_ulong()` (`radix-tree.h:199-203`) so `grant_table.c` could replace the O(N) `mapkind()` scan with an MFN-indexed `maptrack_tree` storing 62-bit refcount pairs. Verified in `r44`: `union maptrack_node` reserves top 2 bits (`_0 : 2`), `map_grant_ref()` checks 31-bit overflow before calling `radix_tree_ulong_to_ptr()`, `unmap_common()` checks underflow and deletes zero entries, and `grant_write_lock(lgt)` serializes all radix-tree accesses. Checked the sibling `radix_tree_int_to_ptr`/`radix_tree_ptr_to_int` helpers in `radix-tree.h:173-184` for the same truncation/bit-collision/locking issues: all 32-bit signed ints fit losslessly in 62 bits on x86_64 with bit 0 cleared and bit 1 set, and all `irq.c` callers hold `write_lock(&d->event_lock)`.
- **Other 6 headers (`nodemask.h`, `notifier.h`, `numa.h`, `param.h`, `pdx.h`, `pv_console.h`):** No prior XSAs recorded in `xsa-history.tsv`. Checked `CONFIG_PDX_OFFSET_COMPRESSION` (newly defaulted on x86 in Xen 4.22 / `r44`) in `pdx.h:201-245` with extra scrutiny for lookup OOB, shift UB, and `mfn_valid` bypass; all lookups are bitmask-clamped and `__ro_after_init`.
- Leads: none.
