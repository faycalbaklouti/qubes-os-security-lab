# Bug-Class Checklist — X44-0004 (`xen/arch/x86/domain.c:2441-2703`)

Tree: `r44` (Xen 4.22.0 + `qubes-vmm-xen` main queue, release config: `CONFIG_PV=y`, `CONFIG_HVM=y`, `CONFIG_COMPAT=y`, `CONFIG_PV32=n`, `CONFIG_SHADOW_PAGING=n`, `CONFIG_MEM_SHARING=n`, `CONFIG_XSM=n`, `CONFIG_DEBUG=n`).
Chunk functions reviewed (all 8 `built=yes`): `domain_relinquish_resources` (:2442-2612), `arch_dump_domain_info` (:2614-2617), `arch_dump_vcpu_info` (:2619-2624), `vcpu_kick` (:2626-2642), `vcpu_mark_events_pending` (:2644-2656), `vcpu_kick_softirq` (:2658-2665), `init_vcpu_kick_softirq` (:2667-2671), `domain_max_paddr_bits` (:2674-2693).

## Scope and Reachability Note Audit

`scope.tsv` classifies `xen/arch/x86/domain.c` as class `G` with note: "hypercall entry and dispatch, vcpu_op, sched_op, physdev_op, xen_version, multicall, the domctl subset a stub domain may use on its target (XSM_DM_PRIV), and the guest-memory copy helpers". Checked against lines 2441-2703:
- `vcpu_kick` (:2626), `vcpu_mark_events_pending` (:2644), and `vcpu_kick_softirq` (:2658) are guest-reachable by HVM/PVH qubes, PV64 stubdomains, and driver domains via `EVTCHNOP_send`/`unmask`, `VCPUOP_send_nmi`/`register_vcpu_info`, and HVM interrupt delivery (`vlapic`, `vioapic`, `vpic`, `vpt`) — paths not explicitly named in the file-level `scope.tsv` note.
- `domain_relinquish_resources` (:2442) is invoked only by dom0 via `XEN_DOMCTL_destroydomain` (`XSM_PRIV`), though it tears down guest-accumulated domain state after guest-triggered shutdown/crash.
- `arch_dump_domain_info` (:2614), `arch_dump_vcpu_info` (:2619), `init_vcpu_kick_softirq` (:2667), and `domain_max_paddr_bits` (:2674) are boot-only or dom0-only (`XEN_SYSCTL_debug_keys`, domain creation, `XEN_DOMCTL_set_cpu_policy`).

## a. Sizes, counts, and indices from a guest

- Checked `domain_relinquish_resources` (:2442-2612): `d->arch.rel_priv` is an `unsigned int` assigned only enum values `1..10` (`PROG_iommu_pagetables`..`PROG_done`); `for_each_vcpu(d, v)` (:2539, :2552) iterates a Xen-maintained linked list bounded by dom0-configured `d->max_vcpus`. No guest-supplied sizes, counts, or indices.
- Checked `vcpu_kick` (:2626-2642): passes scheduler-owned `v->processor` (`int`, always a valid online pCPU `< nr_cpu_ids`) and compile-time constant `VCPU_KICK_SOFTIRQ` (`NR_COMMON_SOFTIRQS + 2`) to `cpu_raise_softirq`.
- Checked `vcpu_mark_events_pending` (:2644-2656): passes constant bit `0` to `test_and_set_bit`; `v->vcpu_info_area.map` offset and size are checked in `map_guest_area` (`xen/common/domain.c:1863-1873`) or set in `vcpu_info_reset` (`xen/common/domain.c:318-321`) based on `v->vcpu_id < XEN_LEGACY_MAX_VCPUS` (32).
- Checked `domain_max_paddr_bits` (:2674-2693): reads boot-time `hap_paddr_bits`/`paddr_bits` (default 36, capped at `PADDR_BITS` in `xen/arch/x86/cpu/common.c:419-432`) and clamps via `min(bits, 32U + PAGE_SHIFT)` or `min(bits, 48U)`. No overflow, truncation, or underflow; caller `amd_iommu_domain_init` (`pci_amd_iommu.c:372`) shifts by `bits - PAGE_SHIFT` (`>= 24`).
- Checked `arch_dump_domain_info`, `arch_dump_vcpu_info`, `vcpu_kick_softirq`, `init_vcpu_kick_softirq`: no sizes, counts, or indices.
- Leads produced: none.

## b. Guest-controlled array indices without `array_index_nospec()` / `evaluate_nospec()`

- Checked all 8 functions in lines 2441-2703: no array indexing occurs inside the chunk on any guest-controlled value. (`vcpu_kick` reads Xen-owned `v->processor`, which `cpu_raise_softirq` -> `arch_set_softirq` uses to index `irq_stat[cpu]`; `domain_relinquish_resources` walks linked lists.)
- Leads produced: none.

## c. Guest memory read twice (double fetch), unchecked guest handles, `copy_*_guest`

- Checked all 8 functions: none takes or dereferences `XEN_GUEST_HANDLE*` or calls `copy_from_guest`, `copy_to_guest`, `__copy_*`, or `guest_handle_okay`.
- Checked `vcpu_mark_events_pending` (:2646-2647): accesses guest-shared `vcpu_info(v, evtchn_upcall_pending)` via a single atomic `test_and_set_bit(0, ...)` (`lock btsl` in `xen/arch/x86/include/asm/bitops.h:163`), so no double fetch occurs. However, when `v->vcpu_info_area.map == &dummy_vcpu_info` (unregistered vCPU `>= 32`), this atomic write targets Xen's single global cross-domain `dummy_vcpu_info` rather than guest-private memory.
- Leads produced: `X44-0004-01`.

## d. Locking, RCU, teardown races, and use-after-free

- Checked `domain_relinquish_resources` (:2442-2612): runs under `domctl_lock` (`xen/common/domain.c:1315`) after `domain_pause(d)`, `d->is_dying = DOMDYING_dying`, `rspin_barrier(&d->domain_lock)`, `domain_teardown(d)`, and `evtchn_destroy(d)`. Uses `nrspin_lock(&d->page_alloc_lock)` (:2568-2571) around `page_list_splice(&d->arch.relmem_list, &d->page_list)`, which cannot recurse into `free_domheap_page`. Checked `pirq_eoi_map` teardown (:2560-2566) against `set_pirq_eoi`/`clear_pirq_eoi` (`xen/arch/x86/irq.c:1194-1210,1745-1747`) and `PHYSDEVOP_pirq_eoi_gmfn_v1/v2` (`xen/arch/x86/physdev.c:236-276`): `d` is paused and `evtchn_destroy` already ran, so no concurrent reader/writer exists. (Note: the separate teardown-order DMA window between `domain_teardown`/`gnttab_release_mappings` and `domain_relinquish_resources`/`pci_release_devices` is in `xen/common/domain.c:1327-1333`, outside this chunk, and already tracked in `/srv/qubes-lab/tracker/work/EXP-U67/finding-02/`.)
- Checked `vcpu_kick` (:2626-2642): lockless read of `v->is_running` before `vcpu_unblock(v)` (`test_and_clear_bit` full barrier + `vcpu_wake`) and `v->processor` after; verified against `context_switch` and `vcpu_unblock` that concurrent migration or pause/unpause changes poll pending events/interrupts and keep `v->processor` valid.
- Checked `vcpu_mark_events_pending` (:2644-2656): checked lifetime of `v->vcpu_info_area.map` against `map_guest_area` (`xen/common/domain.c:1907-1955`), `unmap_guest_area` (`:1965-1989`), `domain_kill` (`:1330-1342`), and `domain_soft_reset` (`:1790-1803`). No UAF on `area.map` because old `shared_info`/`dummy_vcpu_info` outlive `evtchn`, and registered pages are unmapped only after `evtchn_destroy`/`evtchn_reset` while paused. Found missing cross-domain isolation on global `dummy_vcpu_info` (`xen/common/domain.c:137`) mutated without checking `v->vcpu_info_area.map == &dummy_vcpu_info`.
- Checked `arch_dump_domain_info`, `arch_dump_vcpu_info`: called under `rcu_read_lock(&domlist_read_lock)` (`xen/common/keyhandler.c:269`).
- Checked `vcpu_kick_softirq`, `init_vcpu_kick_softirq`, `domain_max_paddr_bits`: no locks or shared mutable state.
- Leads produced: `X44-0004-01`.

## e. Reference counts and error-path leaks/underflows

- Checked `domain_relinquish_resources` (:2442-2612):
  - `put_domain(parent)` (:2516): inside `#ifdef CONFIG_MEM_SHARING` (disabled in Qubes), clears `d->parent = NULL` before unpausing/putting.
  - `vcpu_destroy_pagetables(v)` (:2541): clears `guest_table`/`guest_table_user` before dropping page/type refs and saves partial work in `old_guest_table` on `-ERESTART`.
  - `unmap_guest_area(v, &v->arch.time_guest_area)` (:2545): swaps `area->pg` to `NULL` under `domain_lock` before `unmap_domain_page_global` + `put_page_and_type`.
  - `vpmu_destroy(v)` (:2547): clears `VPMU_CONTEXT_ALLOCATED`, `vpmu->xenpmu_data`, and `VPMU_AVAILABLE` under `vpmu_lock` before unmap/`put_page_and_type` and `vpmu_count--`.
  - `pv_destroy_ldt(v)` / `pv_destroy_gdt(v)` (:2555-2556): clear PTEs before `put_page_and_type`.
  - `d->arch.pirq_eoi_map` (:2560-2566): pairs `get_page_from_gfn` + `get_page_type(PGT_writable_page)` (`physdev.c:246-253`) with `unmap_domain_page_global` + `put_page_and_type`, then sets `d->arch.pirq_eoi_map = NULL`.
  - `relinquish_memory` (:2575, :2581, :2587, :2593): releases `xenpage_list` and `page_list` L4/L3/L2 references; verified `PGT_l1_page_table` cannot carry `PGT_partial` (`promote_l1_table`/`demote_l1_table` in `xen/arch/x86/mm.c:1317,2716` are non-preemptible) or form linear-PT cycles.
- Checked all other 7 functions: no reference-count operations.
- Leads produced: none.

## f. Error paths leaving state half-updated

- Checked `domain_relinquish_resources` (:2442-2612): every `if (ret) return ret;` leaves `d->arch.rel_priv` at the immediately preceding `PROGRESS()` marker so continuation resumes at that step. Checked `PROG_vcpu_pagetables` (:2533-2548) when `vcpu_destroy_pagetables(v)` returns `-ERESTART` on vCPU `k > 0`: vCPUs `0..k-1` re-run `vcpu_destroy_pagetables`, `unmap_guest_area`, and `vpmu_destroy`, all verified idempotent. Checked `domain_kill` (:1336-1337) returning `-ERESTART` from `cpupool_move_domain` after `PROG_done`: re-entry calls `pit_deinit` and `hvm_domain_relinquish_resources`, both verified idempotent. Checked `pci_release_devices` non-`-ERESTART` error: `rel_priv` remains `0` and failed pdevs are spliced back to `d->pdev_list`.
- Checked `vcpu_mark_events_pending` (:2649-2650): early return on `already_pending` suppresses subsequent `hvm_assert_evtchn_irq`/`vcpu_kick` when global `dummy_vcpu_info.evtchn_upcall_pending` was already set by another domain.
- Checked remaining 6 functions: no multi-step error paths.
- Leads produced: `X44-0004-01`.

## g. Hypercall continuations and preemption

- Checked `domain_relinquish_resources` (:2442-2612): `d->arch.rel_priv` is Xen-owned; every long-running stage (`pci_release_devices`, `iommu_free_pgtables`, `relinquish_p2m_mapping`, `paging_teardown`, `vcpu_destroy_pagetables`, `relinquish_memory` for `xen`/`l4`/`l3`/`l2`) has a `PROGRESS()` label and propagates `-ERESTART` to `do_domctl` -> `hypercall_create_continuation`. Checked non-preempted `for_each_vcpu` loops (:2552-2558 and inside `hvm_domain_relinquish_resources`): O(`d->max_vcpus`) with O(1) work per vCPU (`<= 30` GDT/LDT slots for PV).
- Checked remaining 7 functions: O(1) non-looping helpers.
- Leads produced: none.

## h. `ASSERT()`-only checks, `BUG()`, `BUG_ON()`, `domain_crash()`, `panic()`

- Checked `domain_relinquish_resources:2447`: `BUG_ON(!cpumask_empty(d->dirty_cpumask))`. Traced `domain_kill` -> `domain_pause(d)` -> `vcpu_sleep_sync(v)` -> `sync_vcpu_execstate(v)` -> `__context_switch` (`domain.c:2161`) with permanent `d->pause_count` increment; no guest can leave `dirty_cpumask` non-empty or re-dirty it once dying.
- Checked `domain_relinquish_resources:2603`: `default: BUG();`. Not reached because `d->arch.rel_priv` is only assigned `0` or enum values `PROG_iommu_pagetables..PROG_done` within this function.
- Checked remaining 7 functions: no `ASSERT`, `BUG`, `BUG_ON`, `domain_crash`, or `panic` calls.
- Leads produced: none.

## i. Uninitialised data copied to a guest

- Checked all 8 functions: none copies structures back to guest memory. Checked `vcpu_mark_events_pending` (:2646-2647) with `vcpu_info_populate` (`xen/common/domain.c:2120-2126`): `vcpu_mark_events_pending` only flips bit 0 of `evtchn_upcall_pending`, and `vcpu_info_populate` zeroes the newly registered page when replacing `&dummy_vcpu_info` rather than copying `dummy_vcpu_info` bytes.
- Leads produced: none.

## j. 32-bit compat translation, PV/HVM/PVH differences, and other vCPUs' state

- Checked `domain_relinquish_resources` (:2442-2612): distinguishes PV (`pv_destroy_ldt`/`gdt`, `relinquish_memory` L4/L3/L2) and HVM/PVH (`relinquish_p2m_mapping`, `paging_teardown`, `hvm_domain_relinquish_resources`); `CONFIG_PV32` is off in Qubes.
- Checked `vcpu_mark_events_pending` (:2644-2656): checked `vcpu_info(v, evtchn_upcall_pending)` for native vs compat (`has_32bit_shinfo`, `CONFIG_COMPAT=y`): `evtchn_upcall_pending` is `uint8_t` at offset 0 of a 64-byte struct in both layouts, aligned `>= 4` bytes in `map_guest_area`, matching 32-bit `lock btsl` in `test_and_set_bit`. Checked PV vs HVM/PVH asymmetry on `dummy_vcpu_info`: `VCPUOP_initialise` (`xen/common/domain.c:2160`, `xen/common/compat/domain.c:52`) blocks `dummy_vcpu_info` only for PV domains (relaxed for HVM/PVH in commit `03e484a4f6`), while `vcpu_mark_events_pending` mutates global `dummy_vcpu_info.evtchn_upcall_pending` across domains, affecting other domains' HVM/PVH vCPUs `>= 32` via `hvm_vcpu_has_pending_irq` (`hvm/irq.c:531-533`) and `vlapic_reg_write` (`hvm/vlapic.c:844-846`).
- Checked `vcpu_kick` (:2626-2642): `in_irq() || (v != current)` handles both self-kick from IRQ context and cross-vCPU kicks cleanly.
- Checked `domain_max_paddr_bits` (:2674-2693): handles HAP vs PV vs shadow (`CONFIG_SHADOW_PAGING` off in Qubes).
- Leads produced: `X44-0004-01`.

## k. XSM checks for stub domains and driver domains

- Checked Qubes `.config`: `# CONFIG_XSM is not set` (dummy policy in `xen/include/xsm/dummy.h`).
- Checked callers of `domain_relinquish_resources` (`XEN_DOMCTL_destroydomain`, `XSM_PRIV`), `arch_dump_domain_info`/`arch_dump_vcpu_info` (`XEN_SYSCTL_debug_keys`, `XSM_PRIV`), and `domain_max_paddr_bits` (boot / `XSM_PRIV` domctls): none is reachable by `XSM_DM_PRIV` stub domains or driver domains.
- Checked callers of `vcpu_kick` and `vcpu_mark_events_pending`: `EVTCHNOP_send` enforces `xsm_evtchn_send`, `VCPUOP_send_nmi` acts on `current->domain`. No missing XSM check in the chunk.
- Leads produced: none.

## l. Chunk's own XSA history

- Checked all 35 XSAs listed for `xen/arch/x86/domain.c` in `xsa-history.tsv` against lines 2441-2703 via upstream git (`ssh aws /srv/qubes-lab/repos/xen`). Four XSA commits directly touched `domain_relinquish_resources`:
  - `XSA-45` (`6cdc9be2a5f2`): made `vcpu_destroy_pagetables()` preemptible. Checked lines 2533-2548: `PROG_vcpu_pagetables` restarts cleanly and `vcpu_destroy_pagetables`, `unmap_guest_area`, and `vpmu_destroy` are all idempotent.
  - `XSA-77` / `XSA-97` (`95e6d8222468`): made log-dirty bitmap teardown preemptible in `paging_teardown()`. Checked lines 2526-2531: `PROG_paging` propagates `-ERESTART`.
  - `XSA-163`-related (`be18e39d2f69`): moved `vpmu_destroy(v)` into `domain_relinquish_resources` so mapped vPMU pages drop refs before `relinquish_memory`. Checked lines 2539-2548 and `vpmu.c:535-563`: runs before `PROG_xen` and is idempotent.
  - `XSA-410` (`e7aa55c0aab3`): moved paging pool freeing and `altp2m_vcpu_disable_ve` into preemptible `{hap,shadow}_teardown()` called from `PROG_paging` (:2529). Checked lines 2526-2531: propagates `-ERESTART`.
- Also inspected non-XSA security fix `0ec9b4ef31` (#VE info page teardown, later subsumed by XSA-410) and adjacent `XSA-299` (`bf656e02d8e7` in `relinquish_memory` above this chunk).
- Checked `domain_relinquish_resources` for the same bug classes (unpreemptible teardown loops or leaked guest-page references preventing domain teardown): all guest-page mappings owned by x86 (`time_guest_area`, `xenpmu_data`, `pirq_eoi_map`, PV LDT/GDT, pagetables) are unmapped before `relinquish_memory`, and `vcpu_info_area`/`runstate_guest_area` are unmapped in `domain_kill` (:1340-1341) after `PGC_allocated` is dropped. None of the 35 XSAs touched `vcpu_mark_events_pending`, `vcpu_kick`, `vcpu_kick_softirq`, `init_vcpu_kick_softirq`, `arch_dump_domain_info`, `arch_dump_vcpu_info`, or `domain_max_paddr_bits`.
- Leads produced: none.
