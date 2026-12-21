# Bug-Class Checklist: Chunk X43-0030 (`xen/arch/x86/traps.c:1406-2311`, tree `r43`)

Scope reviewed: all 906 lines and 28 functions in `xen/arch/x86/traps.c:1406-2311` (`r43`, Xen 4.19.6 + Qubes release4.3 rel 9 queue).

Note on `scope.tsv` reachability: `scope.tsv` marks `xen/arch/x86/traps.c` as class `G` ("PV exception, privileged-op, descriptor and callback handling; the stub domains of HVM qubes are PV64"). This chunk confirms PV64 stub domains reach the `#PF` (`do_page_fault`, `fixup_page_fault`, `spurious_page_fault`, `__page_fault_type`), `#NM` (`do_device_not_available`), `#DB` (`do_debug`), `#CP` (`do_entry_CP`), `activate_debugregs`, and `asm_domain_crash_synchronous` paths. In addition, driver domains (`sys-net`, `sys-usb`) with passed-through PCI devices can potentially trigger hardware PCI `SERR#` NMIs into `do_nmi` -> `pci_serr_error` -> `nmi_hwdom_report` / `trigger_nmi_continuation` / `nmi_check_continuation` / `pci_serr_nmicont`, and HVM/PVH domains can enter `do_nmi` indirectly on hardware NMI VMEXIT (`vmx.c:4132`). Conversely, 10 functions in this chunk (`do_early_page_fault`, `set_nmi_callback`, `unset_nmi_callback`, `__set_intr_gate`, `set_swint_gate`, `set_intr_gate`, `percpu_traps_init`, `init_idt_traps`, `init_ler`, `trap_init`) are boot-only `__init`, dom0/S3-only, or Xen-internal, and 1 function (`check_ist_exit`) is compiled out under `# CONFIG_DEBUG is not set`.

## a. Sizes, counts, and indices from a guest
- Checked `__page_fault_type` (`traps.c:1418-1519`): `l{4,3,2,1}_table_offset(addr)` masks each level index with `& 0x1ff` (0..511) within 4 KB page tables; `cr3 >> PAGE_SHIFT` is an unsigned shift (`unsigned long`).
- Checked `fixup_page_fault` (`traps.c:1554-1557`): checks `addr >= GDT_LDT_VIRT_START && addr < GDT_LDT_VIRT_END` before subtracting `GDT_LDT_VIRT_START`, preventing underflow or out-of-range offset into `handle_gdt_ldt_mapping_fault`.
- Checked `do_debug` (`traps.c:1997-2002`): loop index `bp` runs `0..3`; bit shifts `1u << bp`, `3u << (bp * DR_ENABLE_SIZE)` (max shift 6), and `3u << (bp * DR_CONTROL_SIZE + DR_CONTROL_SHIFT)` (max shift 28) stay within 32-bit `unsigned int`.
- Checked `do_entry_CP` (`traps.c:2047-2059`): `ec = regs->error_code` (`unsigned int`) is bounded by `ec < ARRAY_SIZE(errors) && errors[ec][0]` before indexing `errors[ec]` (`char[6][10]`, max entry `"endbranch"` = 9 chars + NUL).
- Checked `trap_init` (`traps.c:2204-2217`) and `check_ist_exit` (`traps.c:2291-2300`, not-built): `vector < X86_NR_VECTORS` (256) and `ev < X86_EXC_NUM` (32) bound table indexing and `1U << ev`.
- Leads: none.

## b. Guest-controlled array indices without `array_index_nospec()` / `evaluate_nospec()`
- Checked `__page_fault_type` (`traps.c:1452,1461,1472,1483`): `l{4,3,2,1}_table_offset(addr)` uses `& 0x1ff` bitmasking rather than a branch bounds check, so indices stay in `0..511` even speculatively.
- Checked `do_entry_CP` (`traps.c:2058-2059`): `errors[ec]` indexes a 6-entry constant string table using the hardware `#CP` error code; PV guests cannot enable user-mode CET (`MSR_U_CET` is `#GP` at `msr.c:370`), guest-mode `#CP` immediately calls `domain_crash()`, and Xen-mode `#CP` calls `panic()`.
- Checked `__set_intr_gate` / `init_idt_traps` / `trap_init` (`traps.c:2079-2231`): boot-only `__init` with constant vectors.
- Leads: none.

## c. Guest memory double fetch / `copy_from_guest` / `copy_to_guest` / `guest_handle_okay`
- Checked the entire chunk for guest-handle copies (`copy_from_guest`, `copy_to_guest`, `__copy_*`, `guest_handle_okay`): none appear in `traps.c:1406-2311`.
- Checked `__page_fault_type` (`traps.c:1451-1490`): each page-table entry is read once atomically (`l{4,3,2,1}e_read_atomic`) into a local variable, then unmapped before flag checks and PFN use. However, between reading a parent PTE (L4E or L3E) and reading the child page-table page via `map_domain_page()`, a local TLB flush inside `map_domain_page()` (when PV mapcache is active) allows a concurrent PV64 vCPU to retype and overwrite the child page-table page before `__page_fault_type` reads it.
- Leads: `X43-0030-01`.

## d. Locking, RCU, races with vCPU/domain teardown, and use-after-free
- Checked `__page_fault_type` (`traps.c:1418-1519`) and `spurious_page_fault` (`traps.c:1521-1536`) against `xen/arch/x86/domain_page.c:62-166`, `xen/arch/x86/flushtlb.c:82-112,193-233`, and `xen/arch/x86/mm.c:2764,3050-3070`: `spurious_page_fault()` disables IRQs (`local_irq_save`) to prevent TLB flush IPIs (`FLUSH_TLB | FLUSH_NO_ASSIST`) from completing while `__page_fault_type()` walks unreferenced page-table MFNs. When PV mapcache is active (`CONFIG_DEBUG=y`, or MFN > 5 TB / `mem_hotplug`), `map_domain_page()` calls `flush_tlb_local()` -> `do_tlb_flush()` -> `post_flush()`, advancing `this_cpu(tlbflush_time)` mid-walk; a concurrent PV64 vCPU in `_get_page_type()` then filters this CPU out via `tlbflush_filter()`, skips the `FLUSH_NO_ASSIST` IPI, retypes the in-flight L3/L2 page-table page to `PGT_writable_page`, and writes an arbitrary 40-bit MFN that `__page_fault_type()` maps and dereferences.
- Checked NMI paths (`pci_serr_nmicont`, `nmi_hwdom_report`, `pci_serr_error`, `io_check_error`, `unknown_nmi_error`, `do_nmi`, `nmi_check_continuation`, `trigger_nmi_continuation`, `traps.c:1705-1878`): all NMI-context code avoids locks, uses `ACCESS_ONCE(nmi_callback)`, `nmi_enter()`/`nmi_exit()`, lockless `pv_raise_nmi()`, and lockless `send_IPI_self(SPURIOUS_APIC_VECTOR)` + `apic_wait_icr_idle()`, deferring `printk()` out of NMI context under release default `opt_nmi="dom0"`.
- Checked `do_debug` (`traps.c:1918-2043`): runs on dedicated `IST_DB` stack (`entry.S:987-991,1174`) with interrupts off; verified `gprintk` (`vprintk_common` -> `rspin_lock(&console_lock)`) cannot deadlock against `copy_from_guest`/`copy_to_guest` because `console_lock` is recursive and is never held across guest copies in `console.c:622-745`.
- Checked `activate_debugregs` (`traps.c:2233-2263`): runs on `curr == current` (`paravirt_ctxt_switch_to`, `set_debugreg`), syncing `DR0-3`, `DR6`, `DR7`, and AMD `DR_MASK0-3`; `breakpoint_addr_ok` prevents `DR0-3` (even with 32-bit `DR_MASK`) from matching Xen slots 256-271 during the 4 `wrmsrl` instructions after `write_debugreg(7, ...)`.
- Leads: `X43-0030-01`.

## e. Reference counts
- Checked all 28 functions for page, domain, or grant reference operations: none take or release `get_page`/`put_page`, `get_domain`/`put_domain`, or `rcu_lock_domain_by_id`.
- Checked `map_domain_page()` / `unmap_domain_page()` pairing in `__page_fault_type` (`traps.c:1451-1485`): all four mappings are unconditionally unmapped before any conditional return or `goto leaf`.
- `__page_fault_type` omits page reference counts by design, relying on IRQ-disabled TLB-flush synchronization, which fails under active PV mapcache.
- Leads: `X43-0030-01`.

## f. Error paths leaving state half-updated
- Checked `do_page_fault` (`traps.c:1598-1671`): reads CR2 before `local_irq_enable()`, preserves IRQ-off regions via `regs->flags & X86_EFLAGS_IF`, caches `error_code` before `fixup_page_fault()`, and either recovers via `fixup_page_fault`/`spurious_page_fault`/`extable_fixup`, panics on fatal Xen faults, or injects guest `#PF`.
- Checked `do_device_not_available` (`traps.c:1880-1914`): clears virtual `curr->arch.pv.ctrlreg[0] & X86_CR0_TS` only when injecting `#NM` (lines 1904-1908), matching the PV ABI.
- Checked `do_debug` (`traps.c:1918-2043`): resets hardware `DR6` to `X86_DR6_DEFAULT` immediately (line 1945) and reinstates LBR if `cpu_has_xen_lbr` (line 1949); in `!guest_mode` does not modify `v->arch.dr6`; in `guest_mode` merges `dr6 ^ X86_DR6_DEFAULT` into `v->arch.dr6` and injects `#DB`.
- Checked `asm_domain_crash_synchronous` (`traps.c:2265-2288`): unconditionally runs `clac()`, crashes `current->domain`, and loops `do_softirq()` (never returning).
- Leads: none.

## g. Hypercall continuations and preemption
- Checked all 28 functions: none are hypercall handlers or contain guest-bounded loops or hypercall continuations. `asm_domain_crash_synchronous` calls `do_softirq()` in an infinite loop only after `__domain_crash(current->domain)` has raised `SCHEDULE_SOFTIRQ` to deschedule the vCPU permanently.
- Leads: none.

## h. `ASSERT()`-only checks, `BUG()`, `BUG_ON()`, `domain_crash()`, and `panic()` paths
- Checked `do_page_fault` (`traps.c:1609,1619,1637,1649,1664`): `ASSERT(!local_irq_is_enabled())` holds on IDT interrupt gate entry; `PFEC_shstk` fatal path is unreachable from guests (`MSR_U_CET` blocked at `msr.c:370`); `PFEC_reserved_bit` and unhandled Xen-mode `#PF` fatal paths are normally unreachable from PV guests, EXCEPT via `LEAD X43-0030-01` where an attacker-supplied `mfn_evil` (with bits >= `paddr_bits` into `MAPCACHE_L1ENT`, or in an unmapped directmap hole on >5 TB release builds) triggers `PFEC_reserved_bit` or unrecovered Xen `#PF` -> `panic("FATAL PAGE FAULT")`.
- Checked `do_early_page_fault` (`traps.c:1686,1701`): `BUG_ON(smp_processor_id() != 0)` and `fatal_trap()` are in `__init` early-boot code discarded before guests exist.
- Checked `pci_serr_error` / `io_check_error` / `unknown_nmi_error` (`traps.c:1748,1763,1784`): `fatal_trap()` runs only when `opt_nmi="fatal"`, whereas Qubes release builds (`NDEBUG`) default `opt_nmi="dom0"` (`traps.c:85`).
- Checked `do_device_not_available` (`traps.c:1894,1898,1912`): `!guest_mode` `#NM` cannot be triggered by guests (Xen is built `-mno-sse -mno-mmx` and clears TS before XSAVE/FXSAVE).
- Checked `do_debug` (`traps.c:1972,2004`): `WARN()` at 1972 is unreachable because `XEN_SYSCALL_MASK` clears `TF`, IDT gates clear `TF`, and `sysenter_entry..sysenter_eflags_saved` clears `TF` at `sysenter_eflags_saved`; `ASSERT_UNREACHABLE()` at 2004 is unreachable because `breakpoint_addr_ok` blocks Xen VAs and Intel/AMD hardware clears non-matching `DR6.B0-B3` on Xen-context `#DB`s (XSA-265 / `debug.c:20`).
- Checked `do_entry_CP` (`traps.c:2070-2076`): `guest_mode` isolates via `domain_crash()`; Xen `#CP` panics (unreachable from guests since `MSR_U_CET` is 0 and blocked).
- Checked `asm_domain_crash_synchronous` (`traps.c:2284`): intentionally crashes only the misbehaving PV guest on an invalid bounce frame.
- Checked `check_ist_exit` (`traps.c:2299`): compiled out (`# CONFIG_DEBUG is not set`).
- Leads: `X43-0030-01`.

## i. Uninitialised data copied to a guest
- Checked all 28 functions: none copy kernel stack or heap structures to guest memory; exception delivery uses `pv_inject_page_fault`, `pv_inject_hw_exception`, and `pv_inject_DB`, which populate fixed `trap_bounce` fields and `v->arch.dr6`.
- Leads: none.

## j. 32-bit compat translation; PV/HVM/PVH differences; state of other vCPUs
- Checked `CONFIG_PV32`: unset in Qubes `r43` `xen/.config`, disabling `pagefault_by_memadd()`/`handle_memadd_fault()` (`traps.c:1548-1549`), `boot_compat_gdt` (`traps.c:2154-2155,2224-2226`), and `compat_create_bounce_frame`.
- Checked PV vs HVM/PVH: HVM/PVH guest traps VMEXIT to VMX/SVM handlers and do not hit host IDT `#PF`/`#NM`/`#DB`/`#CP`; only PV64 guests (and Xen itself) hit those host IDT vectors. `do_nmi` runs on hardware NMI during VMX via `vmx.c:4132` (read-only `regs`).
- Checked cross-vCPU state: `__page_fault_type` walks page tables shared with other vCPUs of the same PV64 domain; under active PV mapcache, a concurrent vCPU can trigger or exploit a local mapcache `flush_tlb_local()` to retype a page-table page mid-walk (`LEAD X43-0030-01`).
- Leads: `X43-0030-01`.

## k. XSM checks
- Checked all 28 functions: none implement hypercalls, domctls, or sysctls requiring `xsm_*` checks. `set_nmi_callback` / `unset_nmi_callback` (`traps.c:1840-1852`) are internal helpers whose only hypercall-reachable caller (`oprofile/nmi_int.c:219,226`) is gated by `xsm_profile()` and `current->domain == xenoprof_primary_profiler` (dom0 only) in `xen/common/xenoprof.c:734-742,836`.
- Leads: none.

## l. Chunk's own XSA history (`xsa-history.tsv`)
- Reviewed all 15 XSAs listed for `xen/arch/x86/traps.c` in `xsa-history.tsv`: `XSA-7` (`73db9f65daca`, non-canonical callbacks), `XSA-45` (`e2e6b7b627fe`, preemptible `new_guest_cr3`), `XSA-54` (`365c95f7de78`, `XSETBV` check), `XSA-67` (`0771faba1637`, 64-bit `OUTS` segment descriptor check), `XSA-193` (`f3fa3abf3e61`, canonical FS/GS base MSRs), `XSA-254` (Meltdown/XPTI), `XSA-260` (`75d6828bc214` / `5d37af364d` / `f7d457524c`, `#DB` IST, MovSS/SYSENTER TF handling, DR6 reset), `XSA-265` (`17bf51297220`, `#DB` faulting condition checks in `do_debug`), `XSA-273` / `XSA-293` / `XSA-298` / `XSA-305` / `XSA-320` (PV trap/FPU/speculative/extable fixes), `XSA-444` (`5d54282f984b`, AMD `DR_MASK` context-switch asymmetry in `activate_debugregs`), and `XSA-451` (`91f5f7a91549`, shadow-stack accounting in `fixup_exception_return`).
- Re-checked the fixed sites inside lines 1406-2311:
  - `do_debug` (XSA-260, XSA-265): confirmed `IST_DB` is enabled in `enable_each_ist` (`processor.h:366`), `DR6` is read and reset to `X86_DR6_DEFAULT` immediately, `SYSENTER` `EFLAGS.TF` window (`sysenter_entry..sysenter_eflags_saved`) covers `ENDBR64`, `setssbsy`, and stack pushes through `pushfq`, and `DR7` enabled+execute check avoids sticky `DR6.GD` crash.
  - `activate_debugregs` (XSA-444): confirmed `MSR_AMD64_DR{0..3}_ADDRESS_MASK` are unconditionally synced from `curr->arch.msrs->dr_mask[]` whenever `boot_cpu_has(X86_FEATURE_DBEXT)` holds, matching `svm.c:359-364`.
  - `spurious_page_fault` / `__page_fault_type` (related to commit `5b718d24e8` / `54e3d5e0fb`, `FLUSH_NO_ASSIST` IPI protection for `spurious_page_fault()`): found that `map_domain_page()`'s own `flush_tlb_local()` under active PV mapcache breaks the exact same IRQ-off / IPI-synchronization invariant that `FLUSH_NO_ASSIST` was introduced to preserve.
- Leads: `X43-0030-01`.
