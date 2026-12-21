# Findings: Chunk X43-0030 (`xen/arch/x86/traps.c:1406-2311`, tree `r43`)

## LEAD X43-0030-01 | xen/arch/x86/traps.c:1460 | map_domain_page() can invoke flush_tlb_local() mid-walk in __page_fault_type(), bypassing spurious_page_fault() page-table pinning

### Entry point and call chain
1. A PV64 guest vCPU (vCPU 0) invokes any hypercall that reads or writes a guest virtual address via `copy_from_user()` / `copy_to_user()` / `get_user()` / `put_user()` pointing to an unmapped or read-only guest page, triggering a hardware `#PF` in Xen context (`!guest_mode(regs)`).
2. `xen/arch/x86/x86_64/entry.S:771` (`entry_PF`) -> `entry.S:874` (`DISPATCH(X86_EXC_PF, do_page_fault)`) -> `xen/arch/x86/traps.c:1598` (`do_page_fault`).
3. `do_page_fault()` (`traps.c:1640-1642`) sees `!guest_mode(regs)` and calls `spurious_page_fault(addr, regs)` (`traps.c:1521`).
4. `spurious_page_fault()` (`traps.c:1531-1533`) disables local interrupts with `local_irq_save(flags)` and calls `__page_fault_type(addr, regs)` (`traps.c:1418`).
5. `__page_fault_type()` reads `cr3` (`traps.c:1421,1449`), reads `l4e` from the L4 table (`traps.c:1451-1454`), extracts `mfn = l4e_get_pfn(l4e)` (an L3 page-table page), and calls `map_domain_page(_mfn(mfn))` at `traps.c:1460` (and similarly at `traps.c:1471` for L2 and `traps.c:1482` for L1).
6. `map_domain_page()` (`xen/arch/x86/domain_page.c:62`) — whenever the PV mapcache path is active (`dcache->inuse != NULL` and the `#ifdef NDEBUG` fastpath at `domain_page.c:72` does not return early) — acquires `dcache->lock` and calls `flush_tlb_local()` on either a cross-CPU epoch wrap (`domain_page.c:103-111`) or a local mapcache wrap (`domain_page.c:114-154`).
7. `flush_tlb_local()` (`xen/arch/x86/include/asm/flushtlb.h:153`) -> `flush_area_local(NULL, FLUSH_TLB)` (`xen/arch/x86/flushtlb.c:193,232`) -> `do_tlb_flush()` (`flushtlb.c:87-112`) -> `pre_flush()` increments `tlbflush_clock` and `post_flush(t)` (`flushtlb.c:84`) writes `this_cpu(tlbflush_time) = t`.
8. Concurrently, a second vCPU (vCPU 1) of the same PV64 domain removes the L3 (or L2) page-table page via `HYPERVISOR_mmu_update` (`_put_final_page_type()` at `xen/arch/x86/mm.c:2764` records `page->tlbflush_timestamp = T1`), and then maps that same page as a writable data page (`_get_page_type()` at `xen/arch/x86/mm.c:3031-3071`), where `tlbflush_filter(mask, page->tlbflush_timestamp)` (`mm.c:3054`, `flushtlb.h:77-88`) clears vCPU 0's pCPU from `mask` because `per_cpu(tlbflush_time, cpu0) > T1`, skipping the `FLUSH_TLB | FLUSH_NO_ASSIST` IPI (`mm.c:3065-3069`).

### What the attacker controls and what goes wrong
The attacker runs code in a PV64 domain with at least two vCPUs, controlling guest virtual addresses passed to hypercalls, page-table updates (`HYPERVISOR_mmu_update`), mapcache turnover (by issuing hypercalls that map domain pages), and the contents written into a page once retyped to `PGT_writable_page`.

In `xen/arch/x86/traps.c:1521-1536`:
```c
static enum pf_type spurious_page_fault(unsigned long addr,
                                        const struct cpu_user_regs *regs)
{
    unsigned long flags;
    enum pf_type pf_type;

    /*
     * Disabling interrupts prevents TLB flushing, and hence prevents
     * page tables from becoming invalid under our feet during the walk.
     */
    local_irq_save(flags);
    pf_type = __page_fault_type(addr, regs);
    local_irq_restore(flags);

    return pf_type;
}
```
And in `xen/arch/x86/traps.c:1451-1474`:
```c
    l4t = map_domain_page(_mfn(mfn));
    l4e = l4e_read_atomic(&l4t[l4_table_offset(addr)]);
    mfn = l4e_get_pfn(l4e);
    unmap_domain_page(l4t);
    if ( ((l4e_get_flags(l4e) & required_flags) != required_flags) ||
         (l4e_get_flags(l4e) & disallowed_flags) )
        return real_fault;
    page_user &= l4e_get_flags(l4e);

    l3t  = map_domain_page(_mfn(mfn));
    l3e = l3e_read_atomic(&l3t[l3_table_offset(addr)]);
    mfn = l3e_get_pfn(l3e);
    unmap_domain_page(l3t);
    ...
    l2t = map_domain_page(_mfn(mfn));
    l2e = l2e_read_atomic(&l2t[l2_table_offset(addr)]);
```
Meanwhile, in `xen/arch/x86/domain_page.c:71-154`:
```c
#ifdef NDEBUG
    if ( mfn_x(mfn) <= PFN_DOWN(__pa(HYPERVISOR_VIRT_END - 1)) )
        return mfn_to_virt(mfn_x(mfn));
#endif
...
    /* Has some other CPU caused a wrap? We must flush if so. */
    if ( unlikely(dcache->epoch != vcache->shadow_epoch) )
    {
        vcache->shadow_epoch = dcache->epoch;
        if ( NEED_FLUSH(this_cpu(tlbflush_time), dcache->tlbflush_timestamp) )
        {
            perfc_incr(domain_page_tlb_flush);
            flush_tlb_local();
        }
    }
...
        /* /Second/, flush TLBs. */
        perfc_incr(domain_page_tlb_flush);
        flush_tlb_local();
        vcache->shadow_epoch = ++dcache->epoch;
        dcache->tlbflush_timestamp = tlbflush_current_time();
```
And in `xen/arch/x86/mm.c:3051-3069`:
```c
            cpumask_copy(mask, d->dirty_cpumask);

            /* Don't flush if the timestamp is old enough */
            tlbflush_filter(mask, page->tlbflush_timestamp);

            if ( unlikely(!cpumask_empty(mask)) )
            {
                perfc_incr(need_flush_tlb_flush);
                /*
                 * If page was a page table make sure the flush is
                 * performed using an IPI in order to avoid changing the
                 * type of a page table page under the feet of
                 * spurious_page_fault().
                 */
                flush_mask(mask,
                           (x & PGT_type_mask) &&
                           (x & PGT_type_mask) <= PGT_root_page_table
                           ? FLUSH_TLB | FLUSH_NO_ASSIST
                           : FLUSH_TLB);
            }
```
The safety invariant documented in both `spurious_page_fault()` (`traps.c:1528-1529`) and `_get_page_type()` (`mm.c:3060-3063`) is that disabling local IRQs prevents this CPU's TLB from being flushed while `__page_fault_type()` holds an unreferenced page-table MFN across levels, forcing `_get_page_type()` to wait on a `FLUSH_TLB | FLUSH_NO_ASSIST` IPI before changing the page's type. However, `map_domain_page()` itself executes `flush_tlb_local()` with IRQs disabled when PV mapcache wraps (or syncs another CPU's wrap), advancing `this_cpu(tlbflush_time)` via `do_tlb_flush()` -> `post_flush()` past `page->tlbflush_timestamp`. Once `this_cpu(tlbflush_time) > page->tlbflush_timestamp`, `NEED_FLUSH()` (`flushtlb.h:68-70`) returns `false` and `tlbflush_filter()` clears vCPU 0's pCPU from `mask`, so `_get_page_type()` never sends the IPI and allows vCPU 1 to retype the in-flight L3 (or L2) page-table page to `PGT_writable_page` while vCPU 0 is about to read an entry from it.

Consequences:
- **Bypass of `spurious_page_fault()` page-table type-change barrier (`shown`):** When mapcache is active, `map_domain_page()` calls `flush_tlb_local()` -> `post_flush()`, advancing `this_cpu(tlbflush_time)` mid-walk and causing `tlbflush_filter()` in `mm.c:3054` to drop this CPU from `mask`, bypassing the `FLUSH_NO_ASSIST` IPI barrier in `mm.c:3065-3069`.
- **Unvalidated 40-bit MFN passed to `map_domain_page()` and dereferenced in Xen (`shown`):** After vCPU 1 writes a crafted 64-bit entry with `_PAGE_PRESENT` (matching `required_flags`, without `_PAGE_PSE`) and an arbitrary 40-bit `mfn_evil` into the retyped L3 (or L2) page, vCPU 0 reads `l3e` (`traps.c:1461`), extracts `mfn_evil = l3e_get_pfn(l3e)` (`traps.c:1462`), and passes it without `mfn_valid()` validation to `map_domain_page(_mfn(mfn_evil))` (`traps.c:1471`) and reads `l2t[l2_table_offset(addr)]` (`traps.c:1472`).
- **Deterministic host panic via `PFEC_reserved_bit` (`shown`):** Because `l1e_from_mfn()` -> `l1e_from_pfn()` (`xen/arch/x86/include/asm/page.h:107-108`) shifts the 40-bit MFN without masking to CPU `paddr_bits`, supplying an `mfn_evil` with a bit `>= paddr_bits` (e.g., bit 51 via `mfn_evil = 1UL << 39` on <= 48-bit physical address CPUs) writes a reserved-bit PTE into `MAPCACHE_L1ENT(idx)` (`domain_page.c:161`). Dereferencing `l2t[...]` at `traps.c:1472` immediately triggers a nested Xen `#PF` with `PFEC_reserved_bit`, hitting `traps.c:1637` -> `goto fatal` -> `panic("FATAL PAGE FAULT")`.
- **Host panic via unmapped directmap hole on > 5 TB release builds (`shown`):** On a release (`NDEBUG`) host with > 5 TB RAM (where the L3 page resides above 5 TB and triggers mapcache, while `mfn_evil <= PFN_DOWN(__pa(HYPERVISOR_VIRT_END - 1))` hits the directmap fastpath at `domain_page.c:72`), choosing `mfn_evil` in an unmapped directmap hole causes `l2t = mfn_to_virt(mfn_evil)` to be unmapped, triggering an unrecovered Xen `#PF` at `traps.c:1472` -> `traps.c:1664` `panic("FATAL PAGE FAULT")`.
- **Arbitrary cacheable physical memory / MMIO read from Xen (`inferred`):** Choosing `mfn_evil` targeting an arbitrary valid physical MMIO/RAM address causes `map_domain_page()` to map it with `__PAGE_HYPERVISOR_RW` (WB) and issue an 8-byte load at `traps.c:1472`, which can trigger MMIO read side-effects, memory-type conflicts, or a hardware machine check (`#MC`) on unpopulated physical addresses.

### Preconditions under Qubes defaults
- Domain type: PV64 domain with **>= 2 vCPUs** (`CONFIG_PV=y` is enabled in Qubes `xen/.config`). Under Qubes defaults, AppVMs are PVH (cannot reach PV `spurious_page_fault()` on guest page tables) and HVM stub domains are PV64 but default to `max_vcpus = 1` (`tools/libs/light/libxl_dm.c:2329`).
- Hypervisor build / host memory: PV mapcache must be active for the walked page-table MFN. Qubes OS 4.3 builds Xen with `# CONFIG_DEBUG is not set` (`NDEBUG` defined) and `# CONFIG_BIGMEM is not set`, so `mapcache_domain_init()` (`domain_page.c:234`) returns early without allocating `dcache->inuse` unless `mem_hotplug != 0` or `max_page > PFN_DOWN(__pa(HYPERVISOR_VIRT_END - 1))` (5 TB physical memory), and `map_domain_page()` (`domain_page.c:72`) bypasses mapcache for all MFNs `<= 5 TB`.
- XSM: XSM is off (`# CONFIG_XSM is not set`); no special XSM permission is required beyond normal PV64 guest hypercalls (`HYPERVISOR_mmu_update` and any hypercall performing `copy_from_user`).
- What could not be established: whether any Qubes OS deployment or admin configuration runs a multi-vCPU PV64 untrusted domain (or multi-vCPU PV64 stubdom) on either a debug Xen build (`CONFIG_DEBUG=y`) or a > 5 TB host.

### Decisive observation for a lab test
On a `CONFIG_DEBUG=y` Xen build (or a host where `map_domain_page()` enters the PV mapcache path) running a 2-vCPU PV64 guest: instrument or observe `spurious_page_fault()` -> `__page_fault_type()` when vCPU 0 walks an L4->L3 pair while vCPU 1 unlinks the L3 page, wraps the domain's mapcache (`dcache->epoch` increment) or lets vCPU 0 wrap at `traps.c:1460`, retypes the L3 page to `PGT_writable_page`, and writes an L3E with `mfn_evil = 1UL << 39` (`_PAGE_PRESENT | _PAGE_RW | _PAGE_USER`). Before a fix, `_get_page_type()` skips the `FLUSH_NO_ASSIST` IPI to vCPU 0's pCPU, vCPU 0 maps `mfn_evil` into `MAPCACHE_L1ENT` and faults at `traps.c:1472` with `PFEC_reserved_bit` -> `FATAL PAGE FAULT` panic. After fixing (e.g. preventing `map_domain_page()`'s local TLB flush from advancing `this_cpu(tlbflush_time)` while in `spurious_page_fault()`, or checking `mfn_valid()` / holding a safe mapping method without `tlbflush_time` update), `_get_page_type()` waits on the `FLUSH_NO_ASSIST` IPI until `spurious_page_fault()` restores IRQs, and no panic or invalid MFN dereference occurs.

### Duplicate search
- Newest upstream `/srv/qubes-lab/repos/xen` (`dev-qubes`, 4.23-unstable): `git log -L :__page_fault_type:xen/arch/x86/traps.c` shows the only change since `r43` is commit `2ba11c33b5` renaming `l{4,3,2,1}e_read_atomic()` to `l{4,3,2,1}e_read()`; `xen/arch/x86/domain_page.c:62-166` is unchanged in `map_domain_page()` and still invokes `flush_tlb_local()` at lines 109 and 151. Not fixed upstream.
- `xsa-history.tsv`: no XSA addresses `map_domain_page()`'s `flush_tlb_local()` interaction with `spurious_page_fault()`. Commit `5b718d24e8` ("x86/tlb: fix assisted flush usage", renamed to `FLUSH_NO_ASSIST` in `54e3d5e0fb`) fixed assisted TLB flushes bypassing `spurious_page_fault()`'s IRQ-off barrier, but did not address `map_domain_page()`'s own local TLB flush advancing `this_cpu(tlbflush_time)`.
- `/srv/qubes-lab/tracker`: grep for `__page_fault_type` and `spurious_page_fault` returned `XF44-0091` (which marked `__page_fault_type` and `spurious_page_fault` `clean`) and `XF44-0181` (unrelated missing `"memory"` clobber in `local_irq_restore()`). No duplicate finding exists.

### Comparison with r44
`/srv/lanes/xenwave/trees/r44/xen/arch/x86/traps.c:1563-1681` has identical logic for `__page_fault_type()` and `spurious_page_fault()` (only `l{4,3,2,1}e_read_atomic` -> `l{4,3,2,1}e_read`), and `/srv/lanes/xenwave/trees/r44/xen/arch/x86/domain_page.c` is byte-for-byte identical to `r43`. Both trees are affected identically.

### Variants checked
- `xenidx.py similar r43:xen/arch/x86/traps.c:__page_fault_type -k 15`: checked top hits (`spurious_page_fault`, `do_page_fault`, `fixup_page_fault`, `ptwr_do_page_fault`, `get_page_type`, `get_page_and_type_from_mfn`, `_get_page_type`, `pv_ro_page_fault`, `get_page_from_mfn_and_type`, `hap_page_fault`). None of those perform a raw CR3 page-table walk via `map_domain_page()` without page references.
- `xenidx.py query --tree r43 "walk page tables from read_cr3 using map_domain_page without page reference" -k 15`:
  - `xen/arch/x86/x86_64/mm.c:60-110` (`do_page_walk`): walks PV guest page tables via `map_domain_page()` without page references, but checks `mfn_valid(_mfn(mfn))` at L3, L2, and L1 before descending (lines 81, 93, 105) and is only called from diagnostic stack-dump routines (`traps.c:222,297`).
  - `xen/arch/x86/x86_64/mm.c:1049-1115` (`handle_memadd_fault`, called from `fixup_page_fault` at `traps.c:1549`): walks `read_cr3()` -> L4 -> L3 -> L2 via `map_domain_page()` without even calling `local_irq_save()` or `mfn_valid()`, making it a direct variant of the unpinned CR3 walk; however it is strictly PV32-only (`is_pv_32bit_domain(d)` at `x86_64/mm.c:1061`, and `CONFIG_PV32` is unset in Qubes) and requires `mem_hotplug != 0`.
  - `xen/arch/x86/mm/guest_walk.c:533-576` (`map_domain_gfn`) and `xen/arch/x86/mm.c` (`create_perdomain_mapping` / `free_perdomain_mappings`): use `get_page_from_gfn` / `p2m` or Xen-owned per-domain page tables, not guest-mutable PV page tables.

### Optional features, modes, or parameters
- `CONFIG_DEBUG` (Xen Kconfig): Qubes default is `# CONFIG_DEBUG is not set` (`xen/.config`, compiled with `NDEBUG`), set at build time in `qubes-vmm-xen`; guest cannot change it.
- Physical RAM > 5 TB (`max_page > PFN_DOWN(__pa(HYPERVISOR_VIRT_END - 1))`) or `mem_hotplug` (ACPI SRAT hotplug memory above 5 TB): hardware/platform property; guest cannot change it.
- PV64 domain with `max_vcpus >= 2`: Qubes default AppVMs are PVH (`qubes-core-admin`), and HVM PV64 stub domains default to `max_vcpus = 1` (`tools/libs/light/libxl_dm.c:2329`); guest cannot increase its own `max_vcpus`.
- `tlb_clk_enabled` (`opt_tlb_clk`, `xen/arch/x86/flushtlb.c`): enabled by default (`true`); guest cannot change it.

### Ratings
- `defect: high` — Concrete logic defect that breaks the explicit `spurious_page_fault()` IRQ-disable / `FLUSH_NO_ASSIST` IPI synchronization invariant whenever PV mapcache is active, allowing a multi-vCPU PV64 guest to inject an arbitrary 40-bit MFN into `__page_fault_type()` and deterministically panic the host (`PFEC_reserved_bit` or unmapped directmap `#PF`) or read arbitrary physical/MMIO addresses.
- `trigger under Qubes defaults: low` — Under default Qubes OS 4.3 builds (`NDEBUG` release hypervisor, workstation RAM <= 5 TB, no `mem_hotplug`), `domain_page.c:72,234` bypasses PV mapcache completely, and Qubes PV64 stub domains default to 1 vCPU (`libxl_dm.c:2329`), so triggering on Qubes requires non-default conditions (a `CONFIG_DEBUG=y` build or > 5 TB host together with a >= 2-vCPU PV64 domain).
