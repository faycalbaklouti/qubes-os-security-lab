#!/usr/bin/env python3
import re
import sys

SCOPE = "/srv/lanes/EXP-U56/src/logs/scope-files.tsv"

U39 = "EXP-U39 file (read there line by line against staging fd1959f8f6f5); not repeated"

RULES = [
    (r"arch/x86/i387\.c$", "every vCPU context switch",
     "read in full: eager FPU only. vcpu_restore_fpu() XRSTORs XSTATE_ALL and sets TS only for a PV vCPU with vCR0.TS "
     "(185-186); vcpu_save_fpu() clears TS before every XSAVE (198). No path carries TS or register state to another vCPU"),
    (r"arch/x86/xstate\.c$", "HVM/PV XSETBV, context switch",
     "read in full: handle_xsetbv() XRSTORs newly enabled components from the vCPU's own area (init state), "
     "restores only the current vCPU's TS (1012-1080)"),
    (r"arch/x86/domain\.c$", "context switch, PV segments, toolstack vCPU setup",
     "read hunks: __context_switch() saves/restores FPU per vCPU; segment state now in v->arch.pv; FRED GS swap; "
     "arch_set_info_guest() rflags & X86_EFLAGS_ALL | MBS (1275, 1299); X86_EMU_VPCI only for PVH hwdom (753-809)"),
    (r"arch/x86/domctl\.c$", "dom0 domctls; device-model sub-ops",
     "read hunks: getpageframeinfo3 xsm_domctl(XSM_PRIV) (334); bind/unbind_pt_irq XSM_DM_PRIV (624, 662); "
     "ioport_mapping XSM_DM_PRIV (712) plus ioports_access_permitted(currd) under the caps lock (717-719)"),
    (r"arch/x86/hvm/svm/svm\.c$", "HVM on AMD: every VM exit",
     "read hunks: vNMI blocking via VMCB fields (502-520); SYSENTER MSRs via VMCB; guest CR2 synced at exit; bus-lock "
     "exit credits one lock; lazy FPU removed. Fixed after 4.22.0: 161ee09903 (vNMI cleanbit), 1ad773747d "
     "(VMRUN INTR_SHADOW), 4976d036b8 (v8086 IOPL check for INT n), a84650f195 (emulated CR2 write)"),
    (r"arch/x86/hvm/svm/vmcb\.c$", "HVM on AMD: VMCB construction",
     "read hunks: vnmi_enable = cpu_has_svm_vnmi (188); bus-lock intercept (73-74); SYSENTER MSR pass-through (100-102)"),
    (r"arch/x86/hvm/svm/intr\.c$", "HVM on AMD: interrupt injection",
     "read in full: vNMI pending path; NMI-IRET blocking handled by hardware when vNMI is on"),
    (r"arch/x86/hvm/svm/nestedsvm\.c$", "nested HVM only",
     "not reachable in Qubes: vmx/svm hidden from qubes (templates/libvirt/xen.xml), nested HVM off"),
    (r"arch/x86/hvm/svm/", "HVM on AMD", "read hunks: renames, X86_ET_* constants, header moves"),
    (r"arch/x86/hvm/vmx/vmx\.c$", "HVM on Intel: every VM exit",
     "read hunks: lazy FPU removed; vmx_sync_pir_to_irr() rewrite (xchg per PIR word); vmx_pi_update_irte() rc > 0 "
     "-> -EILSEQ (425-432); shadow cache-disable code moved (not built). Fixed after 4.22.0: 52d71fc560 (TDX exits)"),
    (r"arch/x86/hvm/vmx/vmcs\.c$", "HVM on Intel: VMCS construction",
     "read hunks: EPT paging-write control optional (367), cleared without EPT (1156-1157); HOST_CR0 = read_cr0() "
     "at construct time (fixed after 4.22.1 by ab1acd95f4; needs CR0.TS set in the creating vCPU)"),
    (r"arch/x86/hvm/vmx/vvmx\.c$", "nested HVM only", "not reachable in Qubes (nested HVM off)"),
    (r"arch/x86/hvm/vmx/", "HVM on Intel", "read hunks: asm-goto VMCS accessors keep BUG() on VMfail; entry.S labels"),
    (r"arch/x86/hvm/emulate\.c$", "HVM MMIO/PIO emulation",
     "read diff in full: hvmemul_phys_mmio_access() page-span, cache->space and cache->skip checks (1033-1110); "
     "linear_read()/linear_write() split at page boundaries; get/put_fpu call vcpu_save_fpu() (2513-2573). "
     "Fixed after 4.22.0: XSA-510 (RETRY from internal handlers)"),
    (r"arch/x86/hvm/hvm\.c$", "HVM: CR/MSR intercepts, HVMOPs, nested page faults",
     "read hunks: LASS only with its policy bit; r/o MMIO writes go to handle_mmio; HVM_PARAM_IDENT_PT not "
     "guest-settable (4176-4180); HVM_PARAM_ALTP2M read-only (4155); altp2m ops need a mode and nr_altp2m (4619-4632)"),
    (r"arch/x86/hvm/mmio\.c$", "HVM, only with dbgp=xhci share",
     "read in full: length/alignment checks (39, 84); granule check in subpage_mmio_write_emulate() (mm.c)"),
    (r"arch/x86/hvm/mtrr\.c$", "HVM MTRR, pinned cache attributes",
     "read hunks: type-change skipped without cache_flush_permitted while EPT still honours guest MTRRs when an "
     "IOMMU is on (p2m-ept.c 512-517): the guest's own memory types only, non-security"),
    (r"arch/x86/hvm/vlapic\.c$", "HVM: LAPIC MMIO/MSR",
     "read diff in full: lockless ESR (test_and_set_bit / xchg); APIC_VECTOR_VALID; save/restore checks"),
    (r"arch/x86/hvm/dm\.c$", "stub domain dm_op",
     "read diff in full: XSA-506 buffer-count checks present; set_mem_type array_access_nospec; relocate_memory resume"),
    (r"arch/x86/hvm/hypercall\.c$", "HVM hypercalls",
     "read in full: map_pirq for any HVM, but physdev_map_pirq() needs XSM_DM_PRIV on the target; setup_gsi "
     "(physdev.c 603) and pci_device_reset (drivers/pci/physdev.c 92) XSM_PRIV"),
    (r"arch/x86/hvm/asid\.c$", "HVM ASID set-up (host)",
     "read in full: boot-time only (per-CPU enable message, unsigned ASID count); not guest input"),
    (r"arch/x86/hvm/domain\.c$", "VCPUOP_initialise from HVM/PVH guests, toolstack vCPU set-up",
     "read in full: arch_set_info_hvm_guest() keeps only defined rflags bits plus MBS (197, 248); the shadow CR3 "
     "branch is keyed on paging_mode_shadow() (290), never taken with SHADOW_PAGING=n, as before; TSC offset set "
     "without the dropped sync flag (315)"),
    (r"arch/x86/hvm/intercept\.c$", "HVM MMIO and port I/O intercepts",
     "read in full: the hvm_io_ops complete() hook had no user in 4.19.6 and is gone from hvm_io_intercept() and "
     "hvm_mmio_internal(); hvm_mmio_internal() probes as a write for stdvga (325). Fixed after 4.22.0: XSA-549 "
     "(7d42037581, last-byte check)"),
    (r"arch/x86/hvm/(io|vioapic)\.c$", "HVM device emulation", "read in full: one include removed"),
    (r"arch/x86/hvm/ioreq\.c$", "HVM ioreq servers (stub domain device model)",
     "read in full: arch_vcpu_ioreq_completion() under CONFIG_ARCH_VCPU_IOREQ_COMPLETION, its unreachable default "
     "returns false; rdmsr_safe() pointer API (296)"),
    (r"arch/x86/hvm/irq\.c$", "HVM ISA and PCI interrupt routing",
     "read in full: ISA bounds written as < NR_ISA_IRQS (16), the same values as <= 15 (212, 234, 269, 274, 331, "
     "443, 468, 768); explicit break before default (285), no change"),
    (r"arch/x86/hvm/monitor\.c$", "vm_event monitor (introspection)",
     "not reachable in Qubes (no monitor ring is set up); read: altp2m index 0 when altp2m is off (267-268), r_pw "
     "handled like r for write faults (300)"),
    (r"arch/x86/hvm/nestedhvm\.c$", "nested HVM only",
     "not reachable in Qubes (nested HVM off); comment and using_vmx()/using_svm() only"),
    (r"arch/x86/hvm/pmtimer\.c$", "HVM ACPI PM1a port I/O",
     "read in full: a break after the last default case (188), no behaviour change"),
    (r"arch/x86/hvm/quirks\.c$", "boot parameter", "read in full: int8_t and __ro_after_init only"),
    (r"arch/x86/hvm/vpic\.c$", "HVM 8259 PIC port I/O",
     "read in full: vpic_get_priority() uses __builtin_ctz(ror8()) instead of inline asm (59), the same result for "
     "the 3-bit priority_add a guest can set (153, 208, 276, 284). ror8() shifts left by 8 - shift, which is negative "
     "(undefined in C) for 9-15; only a toolstack restore record can carry such a value, because vpic_load() doesn't "
     "check the 4-bit field, and every use masks the result with & 7 (75, 266): dom0 input, non-security. The ICW1 "
     "EOI loop is for_each_set_bit (232)"),
    (r"arch/x86/hvm/vpt\.c$", "HVM periodic timers",
     "read in full: static, fallthrough annotation, NR_ISA_IRQS rename (494)"),
    (r"arch/x86/hvm/dom0_build\.c$", "PVH dom0 only", "not reachable: Qubes dom0 is PV"),
    (r"arch/x86/hvm/vmsi\.c$", "HVM MSI-X table emulation", U39),
    (r"arch/x86/hvm/viridian/", "HVM qubes (<viridian/>)",
     "read hunks: X86_MODE_* constants, vcpu_yield(), save-record init; XSA-472/475 fixes in both versions"),
    (r"arch/x86/msr\.c$", "guest RDMSR/WRMSR",
     "read diff in full: Xen hypercall-page MSR moved from traps.c with the same PGT_writable_page check"),
    (r"arch/x86/cpuid\.c$", "guest CPUID", "read in full: hypervisor leaves moved from traps.c unchanged"),
    (r"arch/x86/cpu-policy\.c$", "guest CPUID policy",
     "read diff in full: OSXSAVE/OSPKE cleared from the raw policy (353-354); ERMS max/default (516-519, 609-613); "
     "AMX xstate sizing (220). Fixed after 4.22.0: 0f978ed374 (XSAVES hidden), XSA-525 (TSA-Fill)"),
    (r"arch/x86/lib/cpu-policy/", "toolstack policy (de)serialisation",
     "moved from xen/lib/x86 (copy_to/from_buffer identical; policy.c also compares vendor); 6 h libFuzzer per version"),
    (r"arch/x86/lib/copy-guest\.c$", "every guest-memory copy",
     "moved from usercopy.c (7370966d1c): differs from 4.19.6 only by asm_inline"),
    (r"arch/x86/lib/(clear|scrub)-page\.S$", "page clearing and scrubbing",
     "moved from arch/x86 (ebddf34aab); clear_page_cold ends with sfence on both paths; CLZERO stride from CPUID, "
     "capped at 128 (cpu/common.c 349-375)"),
    (r"arch/x86/lib/copy-page\.S$", "Xen internal", "moved from arch/x86 (ebddf34aab)"),
    (r"arch/x86/lib/copy-unsafe\.c$", "Xen internal", "moved out of usercopy.c (7370966d1c)"),
    (r"arch/x86/lib/generic-hweightl\.c$", "Xen internal", "moved arch_generic_hweightl() (b85c5260ee)"),
    (r"arch/x86/lib/mem(cpy|set)\.S$", "Xen internal",
     "moved from arch/x86 (54ad9eb26a); memcpy avoids REP MOVSB on Zen3/4 (cb3ae9445a), a speed change"),
    (r"arch/x86/x86_emulate/", "HVM/PV instruction emulation",
     "read new decode cases (SALC/UDB, CMPccXADD, AVX512-BMM, LKGS) and SWAPGS (0f01.c 187-210); 6 h libFuzzer+ASan "
     "per version. Fixed after 4.22.0: XSA-542 (VCVTPS2PH get_fpu), XSA-551 (PV addr_size), 12 correctness fixes"),
    (r"arch/x86/traps\.c$", "every exception from guests",
     "read hunks: #NM domain_crash only with vCR0.TS clear, unreachable by the TS bookkeeping (2048-2053). FRED "
     "entry_from_pv/entry_from_xen read line by line (2275-2490, 2591-2680): guest INT n checked against the guest "
     "trap table, event types not forgeable, fatal arms unreachable from PV64. The ERETU fault path has a defect: "
     "finding-01, held private for the Xen security team"),
    (r"arch/x86/traps-setup\.c$", "boot/AP bring-up",
     "read in full: FRED only on FRED CPUs, default on only for AMD (387-395); IDT DPLs match 4.19.6"),
    (r"arch/x86/x86_64/entry-fred\.S$", "every PV entry/exit under FRED",
     "read in full (73 lines): R3/R0 entry points, eretu_exit_to_guest, eretu_error_dom_crash"),
    (r"arch/x86/x86_64/entry\.S$|arch/x86/x86_64/compat/entry\.S$", "every PV entry/exit",
     "read hunks: restore_all_guest switches to eretu_exit_to_guest under FRED; nmi_exit_to_guest factored out; "
     "exception_with_ints_disabled recovery keyed on iret_to_guest (953-966)"),
    (r"arch/x86/x86_64/mm\.c$", "boot, memory hotplug", "read diff: trampoline mapping, physaddr_bitsize moved to "
     "pv/domain.c, node_present_pages on hotplug (dom0 only)"),
    (r"arch/x86/pv/emul-priv-op\.c$", "PV privileged-op emulation (stub domains)",
     "read hunks: WBINVD/WBNOINVD ignored without cache_flush_permitted (1218-1235); soft_rdtsc() for vtsc (880, 940); "
     "FRED-aware GS MSRs; vPMU MSRs only with vpmu enabled (off by default)"),
    (r"arch/x86/pv/misc-hypercalls\.c$", "PV segment-base and FPU hypercalls",
     "read diff in full: canonical check for FS/GS bases (181); FRED GS swap (198); do_fpu_taskswitch() (31-45)"),
    (r"arch/x86/pv/ro-page-fault\.c$", "PV r/o MMIO and MMCFG emulation",
     "read diff in full: handlers moved from mm.c; natural alignment and CR2 match; sub-page writes via granule bitmap"),
    (r"arch/x86/pv/mm\.c$", "PV LDT shadow mapping",
     "read diff in full: pv_map_ldt_shadow_page() maps with __PAGE_HYPERVISOR_RW, not guest PTE flags (hardening)"),
    (r"arch/x86/pv/domain\.c$", "PV domain/vCPU setup",
     "read hunks: per-domain L3 no longer pre-populated (toolstack-order bug fixed by df16b967d4, libxl unaffected); "
     "FRED toggle_guest_mode; physaddr_bitsize now d->arch.pv (289)"),
    (r"arch/x86/pv/iret\.c$", "PV IRET",
     "read diff in full: rflags & X86_EFLAGS_ALL & ~IOPL | IF | MBS (83-85, 147-148); 4.19.6 masked only IOPL and VM"),
    (r"arch/x86/pv/traps\.c$", "PV event injection",
     "read diff in full: pv_inject_callback() for FRED SYSCALL/SYSENTER uses the guest's registered callbacks; "
     "int80/int82 gates moved to gen-idt.h"),
    (r"arch/x86/pv/dom0_build\.c$", "dom0 build only", "not guest-reachable (boot)"),
    (r"arch/x86/pv/callback\.c$", "PV set_trap_table",
     "read in full: X86_NR_VECTORS renamed X86_IDT_VECTORS (256), same size (350, 396)"),
    (r"arch/x86/pv/descriptor-tables\.c$", "PV update_descriptor (GDT and LDT entries)",
     "read in full: do_update_descriptor() takes the raw 64-bit value (288-291); 0xff000000U suffix in "
     "check_descriptor() (216); same checks"),
    (r"arch/x86/pv/emulate\.c$", "PV descriptor reads for emulation",
     "read in full: get_unsafe() through a typed pointer (32-38), U suffix (47), break after domain_crash() (130); "
     "same results"),
    (r"arch/x86/pv/emul-inv-op\.c$", "PV forced invalid op",
     "read in full: signature literal split into two strings, the same five bytes (30)"),
    (r"arch/x86/pv/grant_table\.c$", "PV grant mappings", "read in full: one include added"),
    (r"arch/x86/pv/hypercall\.c$", "PV hypercall entry",
     "read in full: eax initialised for clang (24), asmlinkage, include moves"),
    (r"arch/x86/pv/", "PV paths", "read hunks: constants, includes, copy helpers with the same checks"),
    (r"arch/x86/mm\.c$", "PV MMU, memory ops",
     "read diff in full: l1_disallow_mask() now !cache_flush_permitted(d), equal to the old caps/pdevs test "
     "(iocap.h 18-23); l*e_read/l*e_write still read_atomic/write_atomic (page.h 19-35); validate_page() error path "
     "same outcomes; vcpumask_to_pcpumask() keeps the max_vcpus bound; sub-page r/o MMIO (dbgp=xhci only). "
     "After 4.22.0: XSA-516, 1014880cb6 (2019 code, PV with IOMMU = dom0 only)"),
    (r"arch/x86/mm/p2m\.c$", "HVM p2m",
     "read hunks: p2m_remove_entry() stricter; paging_mark_pfn_clean() when M2P entries are dropped (572, 1135, 1157); "
     "p2m_memory_type_changed() returns bool (135). Fixed after 4.22.0: XSA-535, 8d8d8662dd/4565af2182"),
    (r"arch/x86/mm/p2m-pod\.c$", "HVM PoD (memory < maxmem)",
     "read diff in full: has_arch_pdevs || has_arch_io_resources (341, 1405); p2m_tlb_flush_sync() before "
     "p2m_pod_cache_add() kept (660, 817, 984)"),
    (r"arch/x86/mm/p2m-ept\.c$", "HVM on Intel: EPT",
     "read hunks: paging-write bit 58, access bits moved to 59-62 (vmx.h 37-38); pw set only for access r_pw "
     "(155-161), which no Qubes setup uses (design note in SUMMARY); EMT guards unchanged (495-517)"),
    (r"arch/x86/mm/hap/hap\.c$", "HVM: HAP, dirty VRAM (stub domain)",
     "read hunks: NPT flush deferral (e1604ea827) uses the EPT rule (flush on unlock, sync flush in p2m_free_ptp); "
     "hap_track_dirty_vram() logic unchanged"),
    (r"arch/x86/mm/paging\.c$", "log-dirty", "read diff in full: clean path never allocates; continuation XSM_PRIV"),
    (r"arch/x86/mm/(altp2m|mem_access|mem_paging|mem_sharing|guest_walk|p2m-basic|p2m-pt|physmap)\.c$",
     "HVM p2m helpers", "read hunks: CONFIG_ALTP2M/VM_EVENT guards, nr_altp2m bounds; altp2m and mem_access need "
     "toolstack setup; MEM_PAGING and MEM_SHARING not built"),
    (r"arch/x86/mm/shadow/", "not built", "SHADOW_PAGING=n in the Qubes config"),
    (r"arch/x86/mm/hap/nested_hap\.c$", "nested HVM only", "not reachable in Qubes"),
    (r"arch/x86/spec_ctrl\.c$", "every guest (mitigation defaults)",
     "read diff in full: no default weakened; lazy-FPU option removed (eager forced); model switches on vfm with the "
     "same model numbers (cpufeature.h 52-63, intel-family.h). Fixed after 4.22.0: XSA-525"),
    (r"arch/x86/time\.c$", "PV/HVM time",
     "read hunks: stime2tsc() negative-delta skip; large positive delta still unsaturated (EXP-U19-ver-02)"),
    (r"arch/x86/physdev\.c$", "PHYSDEVOPs (stub domains)", "read hunks: setup_gsi XSM_PRIV (603); HVM map_pirq gated "
     "by XSM_DM_PRIV. Fixed after 4.22.0: ff96796d2e (PIRQ gating, 2017 code)"),
    (r"arch/x86/(irq|msi)\.c$", "pirq/MSI mapping", U39),
    (r"arch/x86/cpu/microcode/", "dom0 microcode loading", "not guest-reachable"),
    (r"arch/x86/cpu/mwait-idle\.c$", "host idle", "not guest-reachable"),
    (r"arch/x86/cpu/mcheck/vmce\.c$", "guest vMCE MSRs", "read: one line, equivalent with SHADOW_PAGING=n"),
    (r"arch/x86/cpu/mcheck/", "host MCE handling", "not guest-reachable"),
    (r"arch/x86/cpu/vpmu", "vPMU", "not reachable by default: vpmu off"),
    (r"arch/x86/cpu/amd\.c$", "host CPU set-up; guests see it through the policy and mitigations",
     "read commit list and mitigation hunks: AMD-SN-7052 (XSA-490) and AMD-SN-7053/FP-DSS (XSA-488) mitigations, "
     "also backported to 4.19.6 (8056c4032f, 60a2c34900); DE_CFG edits folded into amd_init_de_cfg() with the race "
     "fix (d0c75dc4c0, f49bbd301b; the XSA-515 Zenbleed fix is Qubes patch 0500 in rdevel); Zenbleed bit set once "
     "at boot (5cd1ac1575); SRSO_U/S_NO and SRSO_MSR_FIX (a1746cd443); cpuid_mask_* options dropped"),
    (r"arch/x86/cpu/intel\.c$", "host CPU set-up; guests see it through the policy and mitigations",
     "read commit list: PB-OPT support (5873740e41); ERMS hidden from Xen's own use when FAST_STRING is off; "
     "MONITOR/MWAIT errata workarounds; ARAT from the host policy; constant_tsc model list limited; model checks "
     "keyed on VFM; cpuid_mask_* dropped"),
    (r"arch/x86/cpu/common\.c$", "host CPU set-up; guests see it through the policy",
     "read commit list: host policy set up earlier; CR0.TS handling (1792bb9a99, the lazy-FPU property above); hot "
     "and cold page clearing with the CLZERO stride from CPUID (349-375); CPUID 0x80000021.ecx; per-CPU IDT"),
    (r"arch/x86/cpu/(centaur|hygon)\.c$", "host CPU set-up",
     "read in full: renames and header order; hygon.c shares the DE_CFG race fix of amd.c"),
    (r"arch/x86/cpu/intel_cacheinfo\.c$", "host CPU set-up",
     "read in full: CPUID leaf 0x2 EDX output validated (a47b44a8f0)"),
    (r"arch/x86/cpu/mtrr/", "host MTRR", "not guest-reachable"),
    (r"arch/x86/emul-i8254\.c$", "HVM PIT port I/O", "read in full: include order only"),
    (r"arch/x86/hypercall\.c$", "hypercall continuations (all guests)",
     "read in full: multicall continuation arguments bounded by ARRAY_SIZE with array_access_nospec (44-48); the "
     "sixth register slot is gone and an unknown index ends in bad_fmt, which crashes the domain (72, 88, 98-103); "
     "the format strings are Xen's own, not guest input"),
    (r"arch/x86/pci\.c$", "boot", "read in full: pci_setup() runs at boot; not guest input"),
    (r"arch/x86/vm_event\.c$", "vm_event (introspection)",
     "not reachable in Qubes (no vm_event ring); CONFIG_ALTP2M and CONFIG_VMTRACE guards"),
    (r"arch/x86/", "various", "read hunks: mechanical, toolstack-only or not guest input"),
    (r"common/memory\.c$", "XENMEM_* from all guests and stub domains",
     "read diff in full: deferred scrub with stash clean (170-224, 340-396); add_to_physmap backward overlap clean. "
     "Fixed after 4.22.0: XSA-535 (guest_remove_page order), XSA-511"),
    (r"common/page_alloc\.c$", "page allocation and scrubbing",
     "read diff in full: need_scrub pages scrubbed unless MEMF_no_scrub; MEMF_keep_scrub pages not assigned before "
     "scrub (1108-1145, 2712-2734); dying domains' pages scrubbed. Fixed after 4.22.0: XSA-511 (old code)"),
    (r"common/domain\.c$", "domain lifecycle, VCPUOPs",
     "read hunks: domain state bitmap (XSM_XS_PRIV, VIRQ_DOM_EXC handler only); stash refused at first unpause "
     "(1721-1731); struct allocators moved to common code (324-360). Fixed after 4.22.0: 1fd2880714 (runstate NULL)"),
    (r"common/domctl\.c$", "domctls (dom0; device-model sub-ops)",
     "read diff in full: every sub-op handled before xsm_domctl() has its own XSM check (376-590)"),
    (r"common/event_channel\.c$", "EVTCHNOPs from all guests",
     "read diff in full: global VIRQs bindable only by their handler (-EBUSY); XSA-496 fix present"),
    (r"common/grant_table\.c$", "GNTTABOPs from all guests",
     "read diff in full: cache_flush not built on x86; set_version fix unreachable with max_version=1; xvmalloc. "
     "Fixed after 4.22.0: XSA-517, XSA-523 (Qubes patches 0501/0502 in rdevel)"),
    (r"common/kernel\.c$", "XENVER from all guests",
     "read diff in full: new *2 sub-ops; commandline2 needs XSM_PRIV like commandline (dummy.h 752-776); 64 KiB cap"),
    (r"common/compat/", "compat hypercalls (32-bit HVM)", "read diff in full: mechanical"),
    (r"common/domid\.c$", "toolstack",
     "not guest-reachable: new domain ID allocator for XEN_DOMCTL_createdomain (XSM_PRIV)"),
    (r"common/sched/core\.c$", "SCHEDOPs from all guests, scheduler domctls",
     "read hunks: watchdog id in the low bits of the page-aligned struct domain (BUILD_BUG_ONs); "
     "vcpu_runstate_get() under a sequence counter; exec-state barriers moved; the XSM scheduler_op hook dropped "
     "(3ba374d388: its dummy version was XSM_HOOK, which allows everything, and the domctl stays gated by "
     "xsm_domctl() with XSM_PRIV); getvcpuaffinity return value"),
    (r"common/sched/credit2\.c$", "default scheduler",
     "read diff in full: includes, a local cpu_nr_siblings() helper, burn_credits() made static, CONFIG_SYSCTL "
     "guards; the csched2_runtime() fix (ae648e9f80) is in 4.19.6 too (2400a17c67)"),
    (r"common/sched/credit\.c$", "credit scheduler (not the default)",
     "read diff in full: csched_tick() returns early when its per-CPU data is gone, for the race with a scheduler "
     "switch (dca917bff4); CONFIG_SYSCTL guards"),
    (r"common/sched/null\.c$", "null scheduler (not the default)",
     "read in full: header comment only; the failed-creation fix (54fe207f29) is in 4.19.6 too (f6b37861bc)"),
    (r"common/sched/rt\.c$", "RTDS scheduler (not the default; dom0 sets its parameters)",
     "read diff in full: budget refill with extratime, replq assert, priority_level wraparound, putinfo period and "
     "budget checks (eec1a570c0)"),
    (r"common/sched/cpupool\.c$", "cpupool sysctl (dom0)", "not guest-reachable: sysctl wrapping, warning fix"),
    (r"common/multicall\.c$", "multicall from all guests",
     "read in full: nr_calls is unsigned long (d2bbb0d455), but the continuation still passes the remaining count "
     "with the 'i' format (124), so a count above 2^32 is cut to 32 bits at the first preemption: the caller's own "
     "batch only, for counts the commit calls bogus; non-security, no note"),
    (r"common/rangeset\.c$", "iomem and ioport permission sets",
     "read in full: new rangeset_subtract() (400-410), used only by the dom0 IOMMU identity-map set-up "
     "(drivers/passthrough/x86/iommu.c 507)"),
    (r"common/bitmap\.c$", "domctl and sysctl bitmaps (dom0)",
     "read diff in full: bitmap_to_xenctl_bitmap() copies straight from the bitmap on little-endian, all but the "
     "last byte, then the masked last byte read inside the bitmap (cba90ddee0 fixes the over-read of the interim "
     "version); the only callers are domctls and sysctls (dom0)"),
    (r"common/(sysctl|hypfs|spinlock|symbols|keyhandler|core_parking)\.c$",
     "dom0 sysctl, hypfs, platform ops, debug keys",
     "read commit list: dom0-only interfaces (XSM_PRIV at entry with the dummy XSM); hook removals, the "
     "xensyms_read() end-symbol fix (d301d718a4), lock profiling and getdomaininfo checks"),
    (r"common/vm_event\.c$", "vm_event domctl (dom0)",
     "not reachable in Qubes (no vm_event ring); invalid-domain check added (6a884750f3)"),
    (r"common/ioreq\.c$", "stub domain ioreq servers",
     "read hunks: mechanical. Fixed after 4.22.0: 00e7dfe520 (server not set up, old code, stub-domain DMOP)"),
    (r"common/pdx\.c$", "boot-time PDX setup",
     "not guest-reachable; merge bug fixed in staging c161c11875 (compression disabled with a warning)"),
    (r"common/", "common helpers",
     "read commit list: internal helpers, boot-time code or decompressors; no guest input"),
    (r"drivers/vpci/", "PVH dom0 only", "not reachable from domUs: X86_EMU_VPCI is PVH-hwdom only (domain.c 753-809)"),
    (r"drivers/pci/physdev\.c$", "PHYSDEVOP_pci_device_reset", "read in full: xsm_resource_setup_pci(XSM_PRIV) (92)"),
    (r"drivers/pci/", "PCI core", "read diff in full: capability walks TTL-bounded; extended caps need ext_cfg"),
    (r"drivers/passthrough/(pci|msi|vtd/(iommu|intremap|qinval|quirks)|amd/(iommu_intr|iommu_map|pci_amd_iommu|"
     r"iommu_cmd)|x86/(hvm|iommu))\.c$", "passthrough", U39),
    (r"drivers/passthrough/amd/", "host IOMMU setup (ACPI)",
     "not guest-reachable at runtime. Fixed after 4.22.0: XSA-524 (device table size), 574bb7cc05 (IVMD read/write "
     "swap, 2011 code, no 4.19 backport)"),
    (r"drivers/passthrough/vtd/", "host IOMMU setup", "read hunks: mechanical"),
    (r"drivers/passthrough/(ats|iommu)\.c$", "IOMMU core", "read diff in full: equivalent ATS enable; keyhandler moved"),
    (r"drivers/char/console\.c$", "console_io", "gate unchanged: dummy xsm_console_io() is_console or XSM_PRIV"),
    (r"drivers/", "drivers", "read hunks: host-side or mechanical"),
    (r"(include|xsm)/", "headers, XSM", "read where the code above uses them"),
]


def classify(path):
    rel = path[len("xen/"):] if path.startswith("xen/") else path
    for rx, reach, verdict in RULES:
        if re.search(rx, rel):
            return reach, verdict
    return None, None


CLASSES = [
    ("full", ("read in full", "read diff in full")),
    ("hunks", ("read hunks", "read commit list", "read new decode", "read:", "read diff:", "gate unchanged",
               "read where")),
    ("not reachable", ("not ",)),
    ("EXP-U39", ("EXP-U39",)),
    ("moves and new helpers", ("moved", "new ")),
]


def verdict_class(verdict):
    for name, prefixes in CLASSES:
        if verdict.startswith(prefixes):
            return name
    return "UNCOUNTED"


def main():
    rows, missing = [], []
    counts = {}
    for line in open(SCOPE):
        f, a, r = line.rstrip("\n").split("\t")
        reach, verdict = classify(f)
        if reach is None:
            missing.append(f)
            continue
        rows.append(f"| `{f}` | +{a} / -{r} | {reach} | {verdict} |")
        cls = verdict_class(verdict)
        counts[cls] = counts.get(cls, 0) + 1
    sys.stderr.write("CLASSES: " + ", ".join(f"{k} {v}" for k, v in counts.items()) + "\n")
    if missing:
        sys.stderr.write("UNCLASSIFIED:\n" + "\n".join(missing) + "\n")
    print("| File | Lines | Reached from | Verdict (4.22.0 line numbers) |")
    print("|---|---|---|---|")
    print("\n".join(rows))


if __name__ == "__main__":
    main()
