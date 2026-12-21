# Bug-Class Checklist: X44-0189 (r44)

Chunk: `xen/common/bitmap.c:1-474`, `xen/common/bug.c:1-93`, `xen/common/notifier.c:1-91`, `xen/common/preempt.c:1-40`, `xen/common/radix-tree.c:1-731`, `xen/common/random.c:1-39`.

## a. Sizes, counts, and indices from a guest
- Checked all word-loop bounds and shift masks in `xen/common/bitmap.c:42-184` (`__bitmap_empty` through `__bitmap_weight`). All guest-reachable callers pass hypervisor-controlled bit counts (`nr_cpu_ids <= CONFIG_NR_CPUS=256`, `nr_cpumask_bits`, `d->max_vcpus`, `HVM_MAX_VCPUS=128`), so `bits / BITS_PER_LONG` and `BITS_TO_LONGS(bits)` do not wrap and `BITMAP_LAST_WORD_MASK(bits)` shifts by `1..63` only when `bits % BITS_PER_LONG != 0`.
- Checked `__bitmap_set` / `__bitmap_clear` (`bitmap.c:187-225`, signed `int len`), `bitmap_find_free_region` / `bitmap_release_region` / `bitmap_allocate_region` (`bitmap.c:242-306`), and `#ifdef __BIG_ENDIAN` `bitmap_long_to_byte` / `bitmap_byte_to_long` (`bitmap.c:311-341`, unsigned `nbits -= 8` wrap when `nbits % 8 != 0`). None of these functions are reached in the x86_64 release build under Qubes defaults (unused or not compiled).
- Checked `bitmap_to_xenctl_bitmap` (`bitmap.c:362-417`) and `xenctl_bitmap_to_bitmap` (`bitmap.c:419-448`). Every caller (`domctl.c:43,50`, `sched/core.c:1755-1808`, `sched/cpupool.c:867,972`, `platform_hypercall.c:534,557`, `mce.c:1585`, `trace.c:386`) is gated by `XSM_PRIV` (dom0 only). Within that dom0-only path, observed three code defects:
  - `bitmap.c:402-409`: when `0 < guest_bytes < xen_bytes`, `last = bytemap[(nbits - 1) / 8]` reads the final Xen byte instead of `bytemap[copy_bytes - 1]`, applies the `nbits % 8` mask, and writes it to guest offset `copy_bytes - 1` (regression introduced by commit `288c4641c8`, absent in `r43`, still present in upstream `dev-qubes`).
  - `bitmap.c:388` and `bitmap.c:431`: `DIV_ROUND_UP(xenctl_bitmap->nr_bits, BITS_PER_BYTE)` wraps 32-bit `uint32_t` to `0` for `nr_bits >= 0xfffffff9U`.
  - `bitmap.c:412`: `guest_bytes` can be up to `0x20000000` (512 MiB) in the 1-byte zero-fill loop.
- Checked `xen/common/radix-tree.c`:
  - `height_to_maxindex[RADIX_TREE_MAX_PATH + 1]` (`radix-tree.c:39`, 12 entries for 64-bit keys with `RADIX_TREE_MAP_SHIFT=6`, `RADIX_TREE_MAX_PATH=11`) initialized by `__maxindex()` (`radix-tree.c:709-729`), producing `0` at height 0 and `~0UL` at height 11.
  - `radix_tree_extend` (`radix-tree.c:95-97`) is only called when `index > radix_tree_maxindex(root->height)` (`radix-tree.c:142`), so `root->height < 11` on entry and `height <= 11` on exit.
  - Negative `int` key `IRQ_MSI_EMU` (`-3`, `arch/x86/hvm/irq.c:399` -> `map_domain_emuirq_pirq` -> `radix_tree_insert`) sign-extends to `0xfffffffffffffffdUL` and exercises height 11 (`shift = 60`, `path[11]` inside `path[RADIX_TREE_MAX_PATH + 1]` = `path[12]` at `radix-tree.c:595`). Verified `radix_tree_insert`, `radix_tree_lookup_element`, `__lookup` (wraparound check `index == 0` at `radix-tree.c:361`), `radix_tree_gang_lookup` (`next_index == 0` break at `radix-tree.c:450`), `radix_tree_delete`, and `radix_tree_node_destroy` at height 11.
  - Checked `radix_tree_gang_lookup` (`radix-tree.c:420-425`) and `radix_tree_gang_lookup_slot` (`radix-tree.c:489-494`) for `max_items == 0`: direct-root path writes `results[0]` without checking `max_items`; all x86 callers pass constant `ARRAY_SIZE(pirqs)` or `1`.
- Checked `xen/common/bug.c:58-63` (`fixup = strlen(filename)`, `fixup > 50` truncation) and `xen/common/random.c:22-26` (unsigned shifts `i = 0, 11, 22 < 32`).
- Leads produced: none.

## b. Guest-controlled array indices without array_index_nospec() or evaluate_nospec()
- Checked `radix_tree_lookup_element` (`radix-tree.c:217-218`), `radix_tree_insert` (`radix-tree.c:168`), `__lookup` (`radix-tree.c:355,375`), and `radix_tree_delete` (`radix-tree.c:620`). Every slot index is computed via `& RADIX_TREE_MAP_MASK` (`& 0x3f`), masking the index into `slots[64]` arithmetically regardless of speculative branch prediction.
- Checked `radix_tree_maxindex(height)` (`radix-tree.c:83`): `height` comes from internal `root->height` or `node->height` (`0..11`), never directly from a guest integer.
- Checked `xen/common/bitmap.c`, `bug.c`, `notifier.c`, `preempt.c`, and `random.c`: no guest-controlled index is used to index a Xen array.
- Leads produced: none.

## c. Guest memory read twice (double fetch) and guest copy helpers
- Checked all guest-memory accesses in the chunk: only `bitmap_to_xenctl_bitmap` (`bitmap.c:392,409,413`) and `xenctl_bitmap_to_bitmap` (`bitmap.c:436`) access guest memory.
- Both receive `struct xenctl_bitmap *` already copied into hypervisor stack storage by their callers (`do_domctl`, `do_sysctl`, `do_platform_op`, `do_mca`), read `nr_bits` from that private kernel copy, and use checked `copy_to_guest`, `copy_to_guest_offset`, and `copy_from_guest` (no unchecked `__copy_*`). All callers are gated by `XSM_PRIV`.
- No guest-memory accesses exist in `bug.c`, `notifier.c`, `preempt.c`, `radix-tree.c`, or `random.c`.
- Leads produced: none.

## d. Locking, RCU, teardown races, and use-after-free
- Checked `xen/common/radix-tree.c` RCU reader/writer synchronization across `radix_tree_extend` (104-118), `radix_tree_insert` (154-183), `radix_tree_lookup_element` (199-227), `__lookup` (349-385), `radix_tree_gang_lookup` (416-455), `radix_tree_shrink` (522-578), `radix_tree_delete` (589-661), and `radix_tree_node_free` / `_rcu_node_free` (56-75):
  - All writer callers (`pirq_tree`, `irq_pirq`, `emuirq_pirq`, `maptrack_tree`) hold their respective write locks (`d->event_lock` write lock or `grant_write_lock`).
  - Lockless readers (`hvm/irq.c:29,84,391,403`, `arch/x86/irq.c:1237,1963`) run within Xen's non-preemptible RCU read context (`rcu_read_lock` disables quiescence; grace periods complete across hypervisor exit/softirq quiescent states).
  - RCU readers use `node->height` (not `root->height`), `radix_tree_extend` and `radix_tree_insert` publish new nodes via `rcu_assign_pointer` (`smp_wmb()`) before updating `root->height`, and `radix_tree_delete` clears parent slot pointers before queuing nodes to `call_rcu`.
  - Verified `radix_tree_shrink` (`radix-tree.c:572-574`) tags `to_free->slots[0]` with `RADIX_TREE_INDIRECT_PTR` only when `root->height == 0` (bottom-level node), so interior-node traversal in `radix_tree_lookup_element:219` and `__lookup:369` never encounters a tagged child pointer, while bottom-level lookup (`radix-tree.c:227`, `446`) strips `RADIX_TREE_INDIRECT_PTR` via `indirect_to_ptr()`.
  - Checked `radix_tree_destroy` callers (`domain.c:1111,1534`, `arch/x86/irq.c:1390,1392`, `grant_table.c:4024`, `amd/iommu_init.c:1143`): invoked only after domain death or boot failure cleanup when concurrent accesses have ceased.
- Checked `xen/common/bug.c:22` (`find_text_region(pc)` drops `rcu_read_lock` before returning `region`): under Qubes defaults `CONFIG_LIVEPATCH` is disabled, so `virtual_region_list` is static after `free_init_memory()` during boot.
- Checked `xen/common/notifier.c`: registration/unregistration are `__init`; `notifier_call_chain` is serialized by `cpu_hotplug_begin()`/`done()` in `xen/common/cpu.c` and unreachable by guests.
- Checked `xen/common/random.c:13,29` (`this_cpu(seed)`): per-CPU non-cryptographic LCG state with no pointer dereference or shared-memory race.
- Leads produced: none.

## e. Reference counts
- Checked all 6 files for domain, page, or grant reference counts: none of the functions in X44-0189 acquire or release domain, page, or grant references.
- Checked internal `radix_tree_node.count` maintenance across `radix_tree_extend` (`radix-tree.c:114`), `radix_tree_insert` (`162,179`), `radix_tree_shrink` (`536`), and `radix_tree_delete` (`635,643`): every non-NULL slot in `node->slots[]` corresponds to one count unit; `radix_tree_delete` decrements only after finding a non-NULL leaf slot and unlinking along `path[]`.
- Leads produced: none.

## f. Error paths leaving state half-updated
- Checked `bitmap_to_xenctl_bitmap` (`bitmap.c:377-416`), `xenctl_bitmap_to_bitmap` (`426-447`), and `xenctl_bitmap_to_cpumask` (`462-473`): allocated buffers/cpumasks are freed on all error paths.
- Checked `radix_tree_extend` (`radix-tree.c:104-118`) and `radix_tree_insert` (`154-176`) on `-ENOMEM`:
  - In `radix_tree_extend`, partial allocation before `-ENOMEM` updates `root->rnode` and `root->height` in lockstep, leaving a valid taller tree.
  - When `root->rnode == NULL`, `radix_tree_extend:99-101` sets `root->height = height` before `radix_tree_insert` allocates nodes; if `radix_tree_insert:157` subsequently fails with `-ENOMEM` mid-descent, empty interior nodes (`count == 0`) remain attached to their parent (with parent `count` incremented) or `root->height > 0` with `root->rnode == NULL`. Verified that subsequent `radix_tree_lookup`, `radix_tree_gang_lookup`, `radix_tree_insert`, `radix_tree_delete`, `radix_tree_shrink`, and `radix_tree_destroy` handle this state without crashing or corrupting memory, and `radix_tree_destroy` frees all attached empty nodes.
- Leads produced: none.

## g. Hypercall continuations and preemption
- Checked all loops in the chunk for unbounded execution without preemption:
  - `bitmap.c:42-184`: bounded by `nr_cpu_ids <= 256`, `d->max_vcpus`, or `HVM_MAX_VCPUS = 128`.
  - `bitmap.c:412-414`: `bitmap_to_xenctl_bitmap` zero-fills `copy_bytes .. guest_bytes - 1` one byte per iteration without preemption (up to `0x20000000` iterations), gated by `XSM_PRIV` (dom0 only).
  - `bug.c:26-39`: scans static linker `.bug_frames.*` sections on ring-0 `#UD`.
  - `notifier.c:27-33,79-85`: `__init` or boot/dom0 CPU hotplug only.
  - `radix-tree.c`: tree depth bounded by `RADIX_TREE_MAX_PATH = 11`; `radix_tree_gang_lookup` bounded by caller `max_items` (`8`, `16`, or `1`); `radix_tree_destroy` traverses bounded x86 trees (`d->nr_pirqs`, `nr_irqs`, `NR_HVM_DOMU_IRQS + 1`, and emptied `maptrack_tree`).
  - `random.c:22-26`: fixed 3 iterations.
- Leads produced: none.

## h. ASSERT(), BUG(), BUG_ON(), domain_crash(), and panic()
- `bitmap.c:300`: `BUG_ON(pages > BITS_PER_LONG)` in `bitmap_allocate_region` — 0 callers in `r44`.
- `bug.c:77,88`: `panic(...)` in `do_bug_frame` — implements Xen's `BUG()`/`ASSERT()` trap handler itself; only entered when Xen executes ring-0 UDB (`0xd6`).
- `preempt.c:36-38`: `ASSERT(...)` in `ASSERT_NOT_IN_ATOMIC` — compiled out (`#ifndef NDEBUG`, `CONFIG_DEBUG` off).
- `radix-tree.c:139`: `BUG_ON(radix_tree_is_indirect_ptr(item))` in `radix_tree_insert` — all callers pass `xzalloc` pointers or `radix_tree_{int,ulong}_to_ptr()` (bit 0 always 0).
- `radix-tree.c:529`: `BUG_ON(!radix_tree_is_indirect_ptr(to_free))` in `radix_tree_shrink` — only called from `radix_tree_delete:645` when `root->height >= 1` and `root->rnode != NULL`; invariant holds because every non-NULL `root->rnode` with `root->height >= 1` is assigned via `ptr_to_indirect()`.
- `radix-tree.c:673`: `BUG_ON(radix_tree_is_indirect_ptr(slot))` in `radix_tree_node_destroy` — only unlinked `to_free` nodes ever receive `RADIX_TREE_INDIRECT_PTR` on `slots[0]` (`radix_tree_shrink:573`), never live nodes reachable from `root->rnode`.
- Leads produced: none.

## i. Uninitialized data copied to a guest
- Checked `bitmap_to_xenctl_bitmap` (`bitmap.c:362-417`): unused high bits in the final Xen byte are masked with `(1U << (nbits % 8)) - 1` (`403-404`) and bytes beyond `copy_bytes` are filled with `zero = 0` (`412-414`). In the `0 < guest_bytes < xen_bytes` regression (`402-409`), the byte written is an initialized byte from `bytemap[(nbits - 1) / 8]` (wrong byte, not uninitialized memory), and the function is dom0-only.
- No other function in the chunk copies memory to a guest.
- Leads produced: none.

## j. 32-bit compat translation, PV/HVM/PVH differences, and other vCPUs
- Checked `compat_platform_op` (`xen/arch/x86/x86_64/platform_hypercall.c` -> `platform_hypercall.c:530-557`): converts compat handle to `struct xenctl_bitmap` before calling `xenctl_bitmap_to_cpumask` / `cpumask_to_xenctl_bitmap`; gated by `XSM_PRIV` (and `CONFIG_PV32` is disabled in Qubes).
- Checked domain-type differences for `radix-tree.c` users: `d->arch.hvm.emuirq_pirq` is HVM-only (reachable by HVM guest via `physdev_hvm_map_pirq` and by PV64 stubdom via `XEN_DMOP_inject_msi`); `d->pirq_tree` and `d->arch.irq_pirq` are used by HVM/PVH/PV/driver domains; `lgt->maptrack_tree` (`gnttab_need_iommu_mapping`) is used only when `!paging_mode_translate(d) && need_iommu_pt_sync(d)` (dom0 / PV with IOMMU, not HVM/PVH).
- Checked `in_atomic` (`preempt.c:28-31`) and `get_random` (`random.c:11-32`): use CPU-local state only (`this_cpu(...)`); no cross-vCPU state corruption.
- Leads produced: none.

## k. XSM checks
- Checked every hypercall path into `xenctl_bitmap` helpers (`bitmap.c:362-474`):
  - `do_domctl` -> `xsm_domctl(XSM_PRIV, d, op)` (`domctl.c:550`)
  - `do_sysctl` -> `xsm_sysctl(XSM_PRIV, op)` (`sysctl.c:45`)
  - `do_platform_op` / `compat_platform_op` -> `xsm_platform_op(XSM_PRIV, op->cmd)` (`platform_hypercall.c:254`)
  - `do_mca` -> `xsm_do_mca(XSM_PRIV)` (`mce.c:1362`)
- Under Qubes defaults (`CONFIG_XSM` disabled, dummy policy in `xen/include/xsm/dummy.h:97-100`), `XSM_PRIV` requires `is_control_domain(src)`, blocking HVM/PVH qubes, PV64 stub domains, and driver domains.
- Checked `notifier_call_chain` (`notifier.c:68-91`): only reached at runtime via physical CPU hotplug / core parking behind `xsm_platform_op(XSM_PRIV, ...)`.
- Leads produced: none.

## l. Chunk XSA history
- Checked `/srv/lanes/xenwave/xsa-history.tsv` for all 6 files (`bitmap.c`, `bug.c`, `notifier.c`, `preempt.c`, `radix-tree.c`, `random.c`): none of the 6 files have historical XSA entries (`-`).
- Checked recent upstream commits on `bitmap.c` (`288c4641c8` and `cba90ddee0`, fixing a buffer over-read in `bitmap_to_xenctl_bitmap()` when `nbits % 8 == 0`): the over-read fix in `cba90ddee0` replaced `bytemap[nbits / 8]` with `bytemap[(nbits - 1) / 8]`, leaving behind the dom0-only truncation bug at `bitmap.c:402-409` when `0 < guest_bytes < xen_bytes`.
- Leads produced: none.
