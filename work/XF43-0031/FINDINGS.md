# Findings — X43-0031 (`xen/arch/x86/x86_64/traps.c:1-398`, tree `r43`)

## LEAD X43-0031-01 | xen/arch/x86/x86_64/traps.c:207 | show_page_walk() walks live PV64 guest page tables with IRQs enabled and no page references, allowing concurrent page-table retyping to trigger a ring-0 #PF host panic

### Attacker-to-line path
1. **Path A (unhandled PV64 `#PF`):**
   - PV64 guest vCPU clears its `#PF` trap handler via `HYPERVISOR_set_trap_table` (`trap_ctxt[X86_EXC_PF].address = 0`) and triggers a page fault on a canonical address `addr` whose L4->L3->L2 chain is present and whose L2 entry is empty.
   - `do_page_fault()` (`xen/arch/x86/traps.c:1598`): re-enables hardware interrupts at `traps.c:1610-1611` (`if ( regs->flags & X86_EFLAGS_IF ) local_irq_enable();`; hardware `RFLAGS.IF` is always 1 for PV guests), then calls `pv_inject_page_fault(regs->error_code, addr)` at `traps.c:1670`.
   - `pv_inject_event()` (`xen/arch/x86/pv/traps.c:21`): sees `null_trap_bounce(curr, tb)` at `pv/traps.c:86` and `vector == X86_EXC_PF` at `pv/traps.c:92`, and calls `show_page_walk(event->cr2)` at `pv/traps.c:93` with IRQs still enabled and before the domain is crashed.
2. **Path B (PV64 `create_bounce_frame` stack write fault):**
   - `create_bounce_frame` (`xen/arch/x86/x86_64/entry.S:509`) runs with IRQs enabled (`ASSERT_INTERRUPTS_ENABLED` at `entry.S:510`).
   - A fault on `STORE_GUEST_STACK` (`entry.S:545-580`) jumps via extable fixup to `domain_crash_page_fault_*` (`entry.S:611-626`), which calls `show_page_walk` at `entry.S:626` before jumping to `asm_domain_crash_synchronous` at `entry.S:644`.

### What the attacker controls and what goes wrong
In `xen/arch/x86/x86_64/traps.c:207-267`:
```c
void show_page_walk(unsigned long addr)
{
    unsigned long pfn, mfn = read_cr3() >> PAGE_SHIFT;
    l4_pgentry_t l4e, *l4t;
    l3_pgentry_t l3e, *l3t;
    l2_pgentry_t l2e, *l2t;
    l1_pgentry_t l1e, *l1t;

    printk("Pagetable walk from %016lx:\n", addr);
    if ( !is_canonical_address(addr) )
        return;

    l4t = map_domain_page(_mfn(mfn));
    l4e = l4t[l4_table_offset(addr)];
    unmap_domain_page(l4t);
    mfn = l4e_get_pfn(l4e);
    pfn = mfn_valid(_mfn(mfn)) && machine_to_phys_mapping_valid ?
          get_gpfn_from_mfn(mfn) : INVALID_M2P_ENTRY;
    printk(" L4[0x%03lx] = %"PRIpte" %016lx\n",
           l4_table_offset(addr), l4e_get_intpte(l4e), pfn);
    if ( !(l4e_get_flags(l4e) & _PAGE_PRESENT) ||
         !mfn_valid(_mfn(mfn)) )
        return;

    l3t = map_domain_page(_mfn(mfn));
    l3e = l3t[l3_table_offset(addr)];
    unmap_domain_page(l3t);
    mfn = l3e_get_pfn(l3e);
    pfn = mfn_valid(_mfn(mfn)) && machine_to_phys_mapping_valid ?
          get_gpfn_from_mfn(mfn) : INVALID_M2P_ENTRY;
    printk(" L3[0x%03lx] = %"PRIpte" %016lx%s\n",
           l3_table_offset(addr), l3e_get_intpte(l3e), pfn,
           (l3e_get_flags(l3e) & _PAGE_PSE) ? " (PSE)" : "");
    if ( !(l3e_get_flags(l3e) & _PAGE_PRESENT) ||
         (l3e_get_flags(l3e) & _PAGE_PSE) ||
         !mfn_valid(_mfn(mfn)) )
        return;

    l2t = map_domain_page(_mfn(mfn));
    l2e = l2t[l2_table_offset(addr)];
    unmap_domain_page(l2t);
    mfn = l2e_get_pfn(l2e);
    pfn = mfn_valid(_mfn(mfn)) && machine_to_phys_mapping_valid ?
          get_gpfn_from_mfn(mfn) : INVALID_M2P_ENTRY;
    printk(" L2[0x%03lx] = %"PRIpte" %016lx%s\n",
           l2_table_offset(addr), l2e_get_intpte(l2e), pfn,
           (l2e_get_flags(l2e) & _PAGE_PSE) ? " (PSE)" : "");
    if ( !(l2e_get_flags(l2e) & _PAGE_PRESENT) ||
         (l2e_get_flags(l2e) & _PAGE_PSE) ||
         !mfn_valid(_mfn(mfn)) )
        return;

    l1t = map_domain_page(_mfn(mfn));
    l1e = l1t[l1_table_offset(addr)];
    unmap_domain_page(l1t);
```

- **Missing synchronization (`shown`):** Unlike `spurious_page_fault()` (`xen/arch/x86/traps.c:1527-1533`), which disables interrupts with `local_irq_save(flags)` specifically so that `_get_page_type()`'s `FLUSH_TLB | FLUSH_NO_ASSIST` IPI (`xen/arch/x86/mm.c:3059-3069`) cannot complete and retype a page-table page into `PGT_writable_page` while the walk is in progress, `show_page_walk()` runs with IRQs enabled, holds no lock or page/type reference across levels, uses plain non-atomic entry reads, and executes `printk()` between reading each level and mapping the next (`vprintk_common()` at `xen/drivers/char/console.c:923` only disables IRQs inside each individual `printk()` call and restores them before returning).
- **Concurrent page-table retyping (`shown`):** While vCPU 0 is in `show_page_walk()` between reading `l4e`/`l3e` (`lines 220,232`) and reading `l3t[...]`/`l2t[...]` (`lines 232,246`), a second vCPU of the same PV64 domain (the domain is not yet marked shutting down) can unlink an unpinned L3 or empty L2 page-table page via `HYPERVISOR_mmu_update` (`mod_l4_entry`/`mod_l3_entry` -> `put_page_from_l4e`/`put_page_from_l3e` at `xen/arch/x86/mm.c:2385`), then retype that page to `PGT_writable_page` via a subsequent `HYPERVISOR_mmu_update`. Because vCPU 0 has IRQs enabled outside `vprintk_common()`, it services the `FLUSH_TLB | FLUSH_NO_ASSIST` IPI, allowing the retype to succeed. The second vCPU can then write an arbitrary 64-bit entry into the former page-table page (directly or via `case PGT_writable_page: paging_write_guest_entry()` at `xen/arch/x86/mm.c:4198-4202`) with `_PAGE_PRESENT=1`, `_PAGE_PSE=0`, and an attacker-selected `mfn`.
- **Directmap page fault and host panic (`shown`):** `mfn_valid(_mfn(mfn))` (`xen/common/pdx.c:32-44`) only verifies `mfn < max_page`, `(mfn & pfn_hole_mask) == 0`, and `test_bit(pfn_to_pdx(mfn) / PDX_GROUP_COUNT, pdx_group_valid)`. With `sizeof(struct page_info) == 32` (`xen/arch/x86/include/asm/mm.h:129-312`, `!CONFIG_BIGMEM`) and `PDX_GROUP_SHIFT == 21` (`asm/mm.h:342`), `PDX_GROUP_COUNT` is `65536` pages (256 MiB). Any non-`E820_RAM` hole (ACPI, reserved, PCI MMIO gap, or a 1–16 MiB hole removed by `destroy_xen_mappings()` at `xen/arch/x86/mm.c:330-334`) that falls inside a 256 MiB PDX group containing any `E820_RAM` satisfies `mfn_valid(_mfn(mfn)) == true`, yet has no directmap entry (`xen/arch/x86/setup.c:1371,1582-1629` maps only `E820_RAM` above `PREBUILT_MAP_LIMIT` = 2 MiB). Under Qubes' release build (`# CONFIG_DEBUG is not set`, defining `NDEBUG` at `xen/include/xen/config.h:92-93`), `map_domain_page(_mfn(mfn))` (`xen/arch/x86/domain_page.c:71-74`) returns `mfn_to_virt(mfn)` directly for all MFNs below the directmap ceiling. Dereferencing `l2t[l2_table_offset(addr)]` (`traps.c:246`) or `l1t[l1_table_offset(addr)]` (`traps.c:260`) on that unmapped directmap address raises an unhandled ring-0 `#PF` with no extable fixup, entering `do_page_fault()` `fatal:` (`xen/arch/x86/traps.c:1661-1667`) and executing `panic("FATAL PAGE FAULT")`, crashing the entire host.
- **Secondary consequence — arbitrary host/MMIO directmap read to Xen console (`inferred`):** If the forged `mfn` points to a mapped directmap page belonging to Xen or another domain (or a mapped legacy `<1 MiB` MMIO/ROM page), `show_page_walk()` reads 8 bytes at the attacker-chosen slot offset and prints them via `printk()` to the Xen console (dom0/serial only, not returned to the guest).

### Preconditions under Qubes defaults
- Requires a **PV64 domain with at least 2 vCPUs** (`CONFIG_PV=y` is enabled in Qubes `r43` `xen/.config`; `CONFIG_DEBUG` is off so `NDEBUG` is active; `CONFIG_XSM` is off).
- Requires at least one MFN below `max_page` that lies in a `pdx_group_valid` 256 MiB block and is unmapped in Xen's directmap (true on standard x86_64 bare-metal and virtualised E820 maps with ACPI/reserved/PCI holes adjacent to RAM).
- Under Qubes OS defaults, AppVMs are PVH, HVM/driver domains run with a PV64 Linux stub domain that `libxl` creates with `max_vcpus = 1`, and only dom0 (trusted) or an explicitly user-configured PV64 qube (`virt_mode=pv`, where `qubes-core-admin` defaults `vcpus=2`) runs PV64 with >= 2 vCPUs.
- **Not established:** Exact race hit rate on Qubes hardware without a lab test (each unsuccessful attempt crashes the PV64 guest when `create_bounce_frame` subsequently rejects the null handler).

### Decisive observation for a lab test
On a Qubes/Xen release hypervisor (`!CONFIG_DEBUG`) running a 2-vCPU PV64 guest, observe whether a concurrent `HYPERVISOR_mmu_update` retyping an unpinned L2 (or L3) page-table page from `PGT_l2_page_table` to `PGT_writable_page` and writing a forged present non-PSE entry pointing to an `mfn_valid` unmapped E820 hole MFN while the other vCPU executes `show_page_walk()` causes Xen to log `FATAL PAGE FAULT` at `show_page_walk` (`l2t[...]` / `l1t[...]`) and panic the host. After fixing (e.g., wrapping the walk in `local_irq_save()` before collecting the 4 entries with `l*e_read_atomic()` and printing after `local_irq_restore()`, or checking directmap/page ownership), the same concurrent sequence must only print the walk and crash the guest domain cleanly with no Xen `#PF` or panic.

### Duplicate search
- **Newest upstream tree (`ssh aws` `/srv/qubes-lab/repos/xen`, `HEAD 119f9b8f47`):** `show_page_walk()` moved verbatim to `xen/arch/x86/traps.c:320-380` in commit `16376dece8` (`x86/traps: Fold x86_64/traps.c into traps.c`); `git log -L 320,380:xen/arch/x86/traps.c` shows no fix since that move. Still vulnerable on upstream HEAD.
- **`xsa-history.tsv`:** Lists `XSA-254`, `XSA-293`, and `XSA-294` for `xen/arch/x86/x86_64/traps.c` (partial register frames, PV `CR4.FSGSBASE`, and `_toggle_guest_pt()` TLB flush); none relate to `show_page_walk()`.
- **Tracker (`/srv/qubes-lab/tracker`, `docs/submissions.md`, `JUDGE-QUEUE/`):** No prior submission, advisory, or queue item reports this bug. Earlier lane `XF44-0090` marked `r44`'s `show_page_walk` `clean` and `XF44-0120` checked it only as a static `mfn_valid()` variant without noticing the IRQ-enabled concurrent retyping race against `mfn_valid` directmap holes; `EXP-U71` only noted a non-security FRED `read_cr2()` diagnostic mismatch in `fatal_trap()`.

### Comparison with tree `r44`
Tree `r44` does not have `xen/arch/x86/x86_64/traps.c` (folded into `xen/arch/x86/traps.c`), and its `show_page_walk()` at `r44:xen/arch/x86/traps.c:320-380` has the **exact same code** line for line, with the same guest-reachable callers (`r44:xen/arch/x86/pv/traps.c:97` and `r44:xen/arch/x86/x86_64/entry.S:657`).

### Variants checked (`xenidx.py`)
Ran:
- `xenidx.py similar r43:xen/arch/x86/x86_64/traps.c:show_page_walk -k 15`
- `xenidx.py query --tree r43 "walk PV guest page tables with map_domain_page without disabling interrupts or holding page references" -k 15`

Hits checked:
- `xen/arch/x86/x86_64/mm.c:do_page_walk` (`60-110`, `similar` rank 2 / `0.8804`, `query` rank 3 / `0.8004`): walks `v->arch.guest_table` without `get_page`/`get_page_type` and is called from `show_guest_stack()` (`arch/x86/traps.c:297`) when `v != current` and `maddr_get_owner(read_cr3()) != v->domain` (where local IRQ disable does not even block TLB-flush IPIs from `v->domain`'s other vCPUs because `this_cpu` is not in `v->domain->dirty_cpumask`); however, its only reach is `vcpu_show_execution_state(v)` with `v != current`, invoked solely by dom0/serial debug keyhandler `'0'` on `hardware_domain` (unreachable by untrusted guests).
- `xen/arch/x86/traps.c:__page_fault_type` / `spurious_page_fault` (`1418-1536`, direct counterpart): wraps the CR3 walk in `local_irq_save()`/`local_irq_restore()` and uses `l*e_read_atomic()`, explicitly preventing this race.
- `xen/drivers/passthrough/amd/pci_amd_iommu.c:amd_dump_page_table_level` (`710-754`, `similar` rank 3 / `0.7694`) and `xen/drivers/passthrough/vtd/iommu.c:vtd_dump_page_table_level` (`3083-3120`, `similar` rank 4 / `0.7627`): dom0 debug keyhandlers walking Xen-managed IOMMU tables, not guest-writable PV tables.
- `xen/arch/x86/hvm/svm/nestedsvm.c:nsvm_hap_walk_L1_p2m` (`1196-1219`, rank 5), `xen/arch/x86/mm/hap/nested_hap.c:nestedhap_walk_L0_p2m` (`107-141`, rank 6), `xen/arch/x86/mm/hap/nested_ept.c:nept_walk_tables` (`139-208`, rank 8), and `xen/arch/x86/mm/guest_walk.c:map_domain_gfn` (`533-576`, `query` rank 7): translate each GFN through P2M lookups taking page references (`get_page`/`put_page`), not raw directmap MFN dereferences.
- `xen/arch/x86/mm/p2m-ept.c:ept_walk_table` (`1116-1165`, rank 10): walks Xen-managed EPT tables (not guest-writable).
- `xen/arch/x86/pv/dom0_build.c:mark_pv_pt_pages_rdonly` (`45-116`, `query` rank 12): `__init` dom0 builder only.

### Feature / mode / parameter defaults under Qubes OS
- **`CONFIG_PV` and `CONFIG_DEBUG` (Xen build config):** `CONFIG_PV=y`, `# CONFIG_DEBUG is not set` (`NDEBUG` defined) in `trees/r43/xen/.config` (identical to Qubes 4.3.2 `/boot/xen-4.19.6.config`); guest cannot change.
- **Guest `virt_mode`:** Default is `pvh` for AppVMs and `hvm` for qubes with assigned PCI devices (`qubes-core-admin/qubes/vm/qubesvm.py:261-268`); `pv` requires explicit dom0/admin configuration (`qvm-prefs <vm> virt_mode pv`); guest cannot change.
- **PV64 stub domain (`*-dm`) vCPU count:** Hardcoded to `1` in `libxl` (`xen/tools/libs/light/libxl_dm.c:2082`: `dm_config->b_info.max_vcpus = 1;`), with no `qubes-vmm-xen` or `qubes-core-libvirt` patch increasing it; guest/stubdom cannot change.
- **PV64 qube vCPU count (when `virt_mode=pv` is configured by the user):** Default `vcpus` in `qubes-core-admin` is `2` (`qubes-core-admin/qubes/vm/qubesvm.py:899-903`: `default_with_template("vcpus", 2, active=False)`); guest cannot change.

### Ratings
- **`defect: high`** — `show_page_walk()` directly violates Xen's own documented PV lockless page-walk invariant (`spurious_page_fault()` + `_get_page_type()` `FLUSH_TLB | FLUSH_NO_ASSIST`) by running with IRQs enabled and calling `printk()` between levels without locks or page/type references, enabling a multi-vCPU PV64 guest to inject an `mfn_valid` unmapped directmap hole MFN and trigger a fatal ring-0 `#PF` host panic on both `r43` (Xen 4.19.6) and `r44`/upstream HEAD.
- **`trigger under Qubes defaults: low`** — Under Qubes OS 4.3 defaults, untrusted AppVMs are PVH and HVM/driver-domain PV64 stub domains are created with `max_vcpus = 1` (`libxl_dm.c:2082`), which cannot execute the concurrent second-vCPU page-table retyping race; triggering requires a non-default PV64 qube (`virt_mode=pv`, where Qubes defaults `vcpus=2`) or a multi-vCPU stub domain.
