# EXP-U56 review log (working notes, internal)

Trees: 4.19.6 = 54ee7c511ae7, 4.22.0 = d45d5687f144; line numbers are in the 4.22.0 tree unless marked.
Diffs read from /srv/lanes/EXP-U56/src/diffs/*.diff (git diff RELEASE-4.19.6 RELEASE-4.22.0).

## Scope facts

- Effective config (olddefconfig on qubes-vmm-xen main `config`): new ALTP2M=y, VIRIDIAN=y, VMTRACE=y,
  PDX_OFFSET_COMPRESSION=y, VM_EVENT=y (MEM_ACCESS renamed), EVTCHN_FIFO=y, SYSCTL=y, PM_OP=y; XENOPROF gone
  (upstream 69e8aaf9cc "xen: Drop xenoprofile support"), so EXP-U26-01 is moot on 4.22.
- vPCI: unreachable from domUs. `emulation_flags_ok()` arch/x86/domain.c:753-809 allows X86_EMU_VPCI only for
  CAP_HVM|CAP_HWDOM (PVH dom0). Qubes dom0 is PV.
- FRED: `traps_init()` traps-setup.c:387-395: off unless CPU has FRED; default on only for AMD (`opt_fred = vendor
  == AMD && !pv_shim`). Intel default off. No FRED hardware in our labs: source review only.
- SVM vNMI: `construct_vmcb()` svm/vmcb.c:188 `vnmi_enable = cpu_has_svm_vnmi` -> default on Zen4+.
- SVM bus lock intercept: vmcb.c:73-74 on if cpu_has_svm_bus_lock.
- Qubes libvirt template (qubes-core-admin templates/libvirt/xen.xml): `<viridian/>` on every non-PV qube,
  host-passthrough CPU with vmx/svm disabled (no nested HVM), hpet not set (libxl default on for HVM).

## Verdicts so far

| Area | Verdict | Guard / reason |
|---|---|---|
| Lazy FPU removal (511ab162ef, 3356d685db, dba44e0512, 4b9851c645, 7eb3d8420d, 1792bb9a99) | clean for cross-domain state; HOST_CR0 TS bug fixed later | context switch: `__context_switch()` domain.c sets xcr0 then `vcpu_restore_fpu()` i387.c XRSTOR with XSTATE_ALL under xcr0_accum; `_vcpu_save_fpu` always XSAVE (no lazy skip); newly enabled xstate components: `handle_xsetbv()` xstate.c ~1002 XRSTORs `mask = new_bv & ~xcr0_accum & ~FP_SSE` from the vCPU area (XSTATE_BV clear -> init state), so another vCPU's stale register contents are not exposed. Bug: construct_vmcs() wrote HOST_CR0 = read_cr0() which can have TS set when called from PV context -> fixed by ab1acd95f4 (stable-4.22, after 4.22.1, "VMX: don't have TS set in HOST_CR0", OSS-Scanner). Effect per commit: Xen code (emulator) expects TS clear -> #NM in Xen. Not in rdevel 4.22.0-1.18. |
| hvmemul MMIO cache rework (23d60dbb04, e5339bb689, 672894a11f, 86e14fe17f) | clean | hvmemul_phys_mmio_access() emulate.c:1033-1110: page-span, `offset + size > cache->space`, `offset < cache->skip` checks; linear_read/linear_write split at page boundary before cache use; hvmemul_linear_mmio_access() rejects size+offset > PAGE_SIZE. |
| hvmemul_cmpxchg MMIO fallback now linear_write() | clean | same split/caching as linear_write. |
| hvm_emulate_one_mmio removal (PVH dom0 only) | n/a | hwdom only. |
| vlapic ESR lockless rework (b28b590d4a, 1ecc4effa7) | clean | `vlapic_error()` test_and_set_bit on pending_esr; RECVILL fold breaks recursion (APIC_VECTOR_VALID); APIC_ESR write uses xchg. |
| lapic save/restore check hooks | clean (toolstack input) | lapic_check_hidden rejects EN=0 EXTD=1. |
| dm_op (stub domain) | clean in 4.22.0 | XSA-506 nr_bufs checks present (0bb5c62e39, also 875c1baf3a in 4.19.6). relocate_memory continuation now uses xatp.idx/gpfn (7acc7dd36b). set_mem_type uses array_access_nospec. |
| HVM physdev map_pirq unconditional (035baa203b) | clean for domUs | physdev_map_pirq -> xsm_map_domain_pirq(XSM_DM_PRIV, d): DOMID_SELF fails for a domU (not its own DM); HVM/PVH qubes are never DMs in Qubes. Related stable-4.22 fix ff96796d2e (PIRQ gating for HVM without PIRQ) fixes 2017 code, also in 4.19.6. |
| cpu-policy library move to arch/x86/lib/cpu-policy | code move | diffed: copy_to/from_buffer identical; policy.c now also compares vendor. |
| guest_rdmsr_xen/wrmsr_xen moved to msr.c | code move | same get_page_from_gfn + get_page_type(PGT_writable_page) check as 4.19.6 traps.c:1027. |
| cpuid_hypervisor_leaves moved to cpuid.c | code move | |
| New CPUID bits (LASS 's', CMPCCXADD 'a', AVX512_BMM 'a', ...) | clean | LASS added to hvm_cr4_guest_valid_bits only when policy has it ('s' = not default). |
| SVM vNMI (86a203ab8d) | candidate checked: clean except cleanbit bug fixed by 161ee09903 (stable-4.22 after 4.22.1) | svm_intr_assist treats nmi_iret block as none when vNMI; svm_get/set_interrupt_shadow map NMI blocking to vnmi_blocking. 161ee09903: vNMI fields are covered by the TPR cleanbit (APM 3.46), 4.22.0 wrote them without clearing the cleanbit -> NMI injection/blocking may be lost or stale (guest-internal reliability). |
| SVM bus lock intercept | clean | VMEXIT_BUS_LOCK credits one lock (bus_lock_count = 1) and re-executes. |
| SVM SYSENTER MSRs now pass-through, cross-vendor #UD emulation removed (fc30191a6a, e39e473188) | clean | MSR bitmap: vmcb.c:100-102; save/restore via VMCB fields. |
| SVM guest CR2 synced on every VMExit (3e6bca616b) | clean | svm_vmexit_handler. |
| VMRUN INTR_SHADOW corruption (c989ff614f in 4.22.0, also b067751570 in 4.19.6) | fixed after 4.22.0 by 1ad773747d | affects both; FRED-guest relevant per commit. |
| hvm_hap_nested_page_fault r/o MMIO write -> handle_mmio (8f36bde2b2) | clean | write to mmio_ro_ranges page via p2m_mmio_direct is emulated (msixtbl / subpage handler / DM / discard), never written to hardware except subpage_mmio_write_emulate's writable granules. |
| hvm/mmio.c subpage r/o handler | clean | len/alignment checks mmio.c:39, :84; ro_elems bit test in subpage_mmio_write_emulate mm.c:5119. Only active with dbgp=xhci share. |
| memory_type_changed() rework (2d779cabdd, 3125ca0da2, 50bbacacb8, d63b2c60f7) | non-security note | p2m_memory_type_changed() now skipped when !cache_flush_permitted(d) even if IOMMU enabled, while epte_get_entry_emt() p2m-ept.c:512-517 still uses guest MTRRs when is_iommu_enabled(d). Only affects the guest's own memory types (conflict resolves to WB). |
| FRED entry (entry_from_pv/entry_from_xen, entry-fred.S) | source review only | |
| IDT generation (gen-idt.h) | clean | DPL3 only for #BP, #OF, int80 (PV), same as 4.19.6 pv_trap_init + set_swint_gate. |

| Deferred scrub of populate_physmap pages (83a784a15b + fixes 009401506e, 3652268543) | clean in 4.22.0 | memory.c:340-396: MEMF_no_scrub|MEMF_keep_scrub only while !creation_finished; pages kept unassigned (page_alloc.c:2723-2734 skips assign_page) until scrubbed, then assign_page(); stash handed to one caller under page_alloc_lock (memory.c:170-224); anonymous free of a stash -> free_heap_pages(scrub=1) (page_alloc.c free_domheap_pages else-branch); domain_unpause_by_systemcontroller() domain.c:1721-1731 refuses to start with a stash; relinquish frees it (domain.c:709). R4.3 4.19.6 does not have deferred scrub (stable-4.19 52f3b7c6f8 reverted by 360813e9e8 before 4.19.6). |
| Lockless domctls (Jan Beulich 2026-06 series) | clean | common/domctl.c:376-590: every sub-op dispatched before xsm_domctl() has its own XSM check: iomem/ioport/irq/gsi_permission XSM_PRIV; memory_mapping, ioport_mapping, bind/unbind_pt_irq XSM_DM_PRIV + caller iomem/ioport/irq permission; getpageframeinfo3 xsm_domctl(XSM_PRIV) arch domctl.c:126; get_device_group XSM_PRIV pci.c:1776; getdomaininfo/get_domain_state XSM_XS_PRIV; vm_event GET_VERSION returns a constant only (vm_event.c:599-603). dummy xsm_domctl() ASSERT_UNREACHABLE()s for the hoisted cmds (include/xsm/dummy.h:151-172). Permission updates and mappings serialise on caps_lock via iocaps_double_lock(). |
| arch_set_info_guest register copy (9f892f84c279) | fixed in 4.22.0 | r8-r15 restored by cherry-pick of bedbc17d84 before 4.22.0 (domain.c, domctl.c in 4.22.0 tree). |
| Per-domain L3 (fcf91ce9de66) | toolstack-only regression, fixed in stable-4.22 df16b967d4 | needs an L4 promoted before XEN_DOMCTL_max_vcpus; libxl unaffected per commit. |
| PDX offset compression merge (c5c45bcbd6a1) | boot-time, not guest-reachable; fix c161c11875 in staging only | effect per commit: compression disabled with a warning, no mistranslation. |
| PV: pv_map_ldt_shadow_page uses __PAGE_HYPERVISOR_RW instead of guest PTE flags | hardening, clean | pv/mm.c. |
| PV: mmio_ro_emulated_write subpage support | clean | natural alignment + cr2 match, ro_elems check. |
| PV: segment selectors moved from cpu_user_regs to v->arch.pv.{ds,es,fs,gs} | clean | load_segments/save_segments/arch_set_info_guest/failsafe frames all updated. |
| PV: FRED GS handling (toggle_guest_mode, set_segment_base, MSR GS) | source only | consistent (reg == GS_BASE) ^ opt_fred pattern. |
| VMX: asm goto accessors (fc3db01db6), vmread() | clean | BUG() on VMfail preserved; vmwrite_safe reports both failure kinds. |
| VMX: vmx_sync_pir_to_irr rewrite (e6dfe4250c) | clean | xchg per PIR word, lock or into irr[i*4] (16-byte IRR stride). |
| VMX: shadow cache-disable code moved into vmx.c | not built (SHADOW_PAGING=n) | |


| Emulator fuzz timeouts (8 artifacts by 03:30Z) | not reproducible | each artifact re-run alone (-runs=1, 30 s cap) completes instantly with rc 0 on both 4.19.6 and 4.22.0 builds: load-induced (host load ~24, libFuzzer -timeout=10). Logs: aws3 /srv/qubes-lab/runs/EXP-U56/fuzz/triage/. |
| Event channels: global VIRQ binding restricted to the handler (eba922abdb, 980822c5ed, bb1accab69), VIRQ_DOM_EXC state bitmap (f94360a7fe) | clean | evtchn_bind_virq() event_channel.c: -EBUSY unless get_global_virq_handler(virq)==d; XSA-496 fix present in 4.22.0 (2bb6ed064d); get_domain_state needs XSM_XS_PRIV and the VIRQ_DOM_EXC handler. |
| Grant tables | clean | GNTTABOP_cache_flush not built on x86 (CONFIG_HAS_GRANT_CACHE_FLUSH Arm-only) -> XSA-519/520 n/a to R4.4; gnttab_set_version TOCTOU fix (c0e548d920) unreachable with Qubes max_version=1 (patch 1015); xvmalloc conversions. |
| XENMAPSPACE_gmfn_range overlap (7acc7dd36b) | clean | backward processing in xenmem_add_to_physmap(): resume offsets, IOTLB flush range and DMOP resume values verified. |
| console_io | unchanged gate | dummy xsm_console_io(): is_console or XSM_PRIV; VERBOSE_DEBUG=n. |
| Runstate NULL registration (fixed in stable-4.22 1fd2880714) | guest-internal | write to the guest's own address 0. |
| stime2tsc() large positive delta (JUDGE-QUEUE item EXP-U19-ver-02, held 14 Dec, not sent; corrected 15 Dec 04:30Z, earlier text here wrongly said mailed) | unchanged in 4.22.0 and staging e1b61f9f54 | 4fb768fc38 only skips the negative-delta path; time.c stime2tsc() still returns local_tsc + scale_delta(delta) without saturation. |
| XSAVES hidden by default (stable-4.22 0f978ed374) | non-security | MSR_XSS bits never settable; Hyper-V nested compat. |
| TDX exit reasons (stable-4.22 52d71fc560) | non-security | guest crashes itself on SEAMCALL/TDCALL in kernel mode on TDX-capable hosts. |


| AMD NPT deferred P2M TLB flush (e1604ea827, 2026-03-23, new since 4.19.6) | design note, no new site found | hap.c hap_write_p2m_entry_post() sets need_flush when defer_flush; p2m_unlock -> p2m_unlock_and_tlb_flush() (mm-locks.h:320-326, p2m.c:272-292); p2m_free_ptp() flushes synchronously; PoD paths call p2m_tlb_flush_sync() before p2m_pod_cache_add() (p2m-pod.c:660, :817, :984). AMD hosts now have the same "drop the page reference only after the deferred flush" rule that EPT had; known violations are the XSA-535 sites (in 4.22.1, missing from rdevel 4.22.0-1.18 = EXP-U16 finding-01). |
| hap_track_dirty_vram (stubdom via XEN_DMOP_track_dirty_vram) | clean | struct renamed hap_dirty_vram, p2m_log_dirty_range() moved to p2m.c under p2m_lock; logic unchanged. |
| p2m_remove_entry stricter check | clean | non-RAM types must be holes with INVALID_MFN. |

### stable-4.22 after RELEASE-4.22.0 that rdevel 4.22.0-1.18 lacks (x86/common only)

rdevel carries 0500-xsa515.patch and 0501/0502 (XSA-523) only. Missing XSA fixes: 509, 510, 511, 516, 517 (501 fallout), 518, 519/520 (cache_flush, not built on x86 in 4.22),
524, 525, 535, 542, 543, 548, 549, 550, 551. Qubes XSA page (EXP-U16 evidence) rates 524, 525, 535, 543 "Yes" (QSB-123/125/126) and the rest "No" for R4.3.
Non-XSA fixes for code new in 4.20-4.22 that guests reach: ab1acd95f4 (VMX HOST_CR0.TS after lazy-FPU removal; needs the creating vCPU to have CR0.TS set, which a Linux PV dom0 does not), 161ee09903 (SVM vNMI cleanbit, guest-internal NMI loss),
1ad773747d (VMRUN INTR_SHADOW; also in 4.19.6 code). 8d8d8662dd (special p2m entries; stubdom-triggerable; per commit, 4.22 release builds do not free early once XSA-535 refs are in; tracker xsa-542-551-mapping.md already lists it as "related class to 00a, not in stable-4.19").



## Verified 15 Dec 03:40-04:20Z (after context compaction; writing skills re-read only at 04:16Z, see NOTES.md)

| Area | Verdict | Guard / reason (4.22.0 lines) |
|---|---|---|
| PV #NM: do_device_not_available() now domain_crash()es on #NM with vCR0.TS clear (traps.c:2048-2053) | clean | hardware TS only set by stts() in vcpu_restore_fpu() for a PV vCPU with vCR0.TS (i387.c:185-186) and by do_fpu_taskswitch() for current (misc-hypercalls.c:31-45); vcpu_save_fpu() clts() before every XSAVE at switch-out (i387.c:198); xstate.c 1012-1080 restore only current's own TS. No path carries TS into another vCPU. Only stale-TS case is VMX HOST_CR0 (ab1acd95f4). |
| l1_disallow_mask() now !cache_flush_permitted(d) (mm.c diff) | clean, equivalent | x86 cache_flush_permitted(d) = iomem caps or ioport caps or has_arch_pdevs (iocap.h:18-23, 8333e358e4) = the old inline condition. |
| l*e_read/l*e_write renames (2ba11c33b5) | clean | still read_atomic()/write_atomic() (page.h:19-35). |
| validate_page() error path restructure | clean | same outcomes: not old_guest_table -> type_info=0; else ASSERT + get_page_light + PGT_partial; -ERESTART same. |
| vcpumask_to_pcpumask() for_each_set_bit | clean | macro iterates a copy __v (bitops.h:301-305); body's vcpu_id += bias harmless; max_vcpus bound kept. |
| XENVER_*2 sub-ops (kernel.c xenver_varbuf_op) | clean | commandline2 falls to default XSM_PRIV in dummy xsm_xen_version() (dummy.h:752-776); extraversion2/capabilities2/changeset2 XSM_HOOK like old forms; 64 KiB cap; length checked against user len. |
| pv/iret.c | clean (hardening) | rflags & X86_EFLAGS_ALL & ~IOPL | IF | MBS (83-85, compat 147-148); 4.19.6 masked only IOPL|VM. |
| arch_set_info_guest rflags | clean | (rflags & X86_EFLAGS_ALL) | MBS (domain.c:1275, 1299). |
| arch domctl gates | clean | getpageframeinfo3 xsm_domctl(XSM_PRIV) 334; bind/unbind_pt_irq XSM_DM_PRIV 624/662; ioport_mapping XSM_DM_PRIV 712 + ioports_access_permitted(currd) 719 under iocaps_double_lock 717. |
| vmx_pi_update_irte() | clean | rc > 0 -> ASSERT_UNREACHABLE + -EILSEQ (vmx.c:425-432). |
| HVM params | clean | HVM_PARAM_IDENT_PT not guest-settable (hvm.c:4176-4180 -> -EPERM for self); HVM_PARAM_ALTP2M read-only -EEXIST (4155); altp2m ops need mode != disabled and nr_altp2m (4619-4632). |
| PV cache_op (WBINVD/WBNOINVD) | clean | ignored unless cache_flush_permitted (emul-priv-op.c:1218-1235). |
| SWAPGS emulation (0f01.c:187-210) | clean | read/write_msr GS_BASE/SHADOW_GS_BASE; unreachable write failure -> #DF to same guest. |
| alloc_heap_pages() scrub rework | clean | no MEMF_no_scrub -> every need_scrub page scrubbed; MEMF_no_scrub alone clears flag (4.19.6 semantics); MEMF_keep_scrub keeps flag and alloc_domheap_pages() skips assign_page() (page_alloc.c:1108-1145, 2712-2734). clear_page_cold: MOVNTI or CLZERO loop + sfence (lib/clear-page.S); CLZERO stride from CPUID.1:EBX[15:8]*8 capped 128 (cpu/common.c:349-375). LLC colouring not on x86. |
| spec_ctrl.c | no default weakened | lazy-FPU option removed (eager forced, 70a6abd2cd); model lists switch on boot_cpu_data.vfm = union over model/family/vendor (cpufeature.h:52-63); INTEL_* = IFM(6, same model numbers) for all 23 constants used; identify_cpu (setup.c:2050) before init_speculation_mitigations (2088). Knights cases removed -> default "assume vulnerable". |
| EPT paging-write (ff10aa9d8f, new since 4.19.6) | design note, not reachable in Qubes | pw set only for access p2m_access_r_pw (p2m-ept.c:155-161), applied after the type with no type check; host-p2m path of set_mem_access() has no type filter (mem_access.c:288-296), altp2m views only copy ram_rw (altp2m.c:187). Reachable via XENMEM_access_op (XSM_DM_PRIV + vm_event monitor ring) or HVMOP_altp2m_set_mem_access view 0 (= host p2m, mem_access.c:314-322; mixed mode XSM_TARGET = the guest itself, external = DM). Effect per source: on CPUs with EPT paging-write, guest page walks could set A/D bits in a gfn whose type is read-only (grant_map_ro, ram_ro, r/o mmio_direct). Not reachable in Qubes (no altp2m mode, no monitor ring); altp2m Tech Preview, VMI "not security supported" (SUPPORT.md 425-431, 805-807). Not demonstrated. |
| sched/core.c, credit, credit2 | clean | watchdog id in low bits of page-aligned struct domain (BUILD_BUG_ONs); seqcount runstate helper; barrier fixes; SYSCTL guards; credit tick race fix. |
| passthrough ats.c, iommu.c, drivers/pci/pci.c | clean | equivalent ATS enable path; keyhandler moved; capability walks TTL-bounded; ext caps need pdev->ext_cfg. |
| mm/paging.c | clean | clean-bit path never allocates; continuation XSM_PRIV (dom0 only). |
| vmce.c | equivalent | !paging_mode_hap -> paging_mode_shadow (SHADOW_PAGING=n). |
| domid.c | toolstack only | 2d50650607/23e2479ff9 domain ID allocator for XEN_DOMCTL_createdomain. |
| lib/copy-guest.c | code move | 7370966d1c split of usercopy.c; diff vs 4.19.6 usercopy.c only asm_inline. |

### stable-4.22 after 4.22.0 (checked against origin/stable-4.19 by subject)

- Every XSA fix after 4.22.0 has a stable-4.19 backport except XSA-519/520 and 437/519 (Arm or GNTTAB_cache_flush, not built on x86), XSA-514 (C xenstored live update) and 1014880cb6 (XSA-291/299 follow-up, Fixes c40b33d72630 from 2019, _get_page_type IOMMU failure path; PV domains with IOMMU mappings = dom0 only in Qubes). So rdevel's missing XSAs are shared with R4.3 and rated there.
- XSA-511 7c95e794d9 (TLB flush before scrub, Fixes 24f1a58d1954): old code, backported to 4.19 (6dd278418c).
- Non-XSA fixes with no stable-4.19 backport: 00e7dfe520 ioreq servers not set up (old code, stub-domain DMOP), ab1acd95f4, 161ee09903, 1ad773747d, 8d8d8662dd/4565af2182, 4976d036b8, 574bb7cc05 (IVMD r/w swap, Fixes e941abd7cab1 2011, old code), ff96796d2e, 1fd2880714, 0f978ed374, 52d71fc560, 2c73a56c35, a84650f195, 8d6db324a9, 739dd1b824, df16b967d4.

### Fuzzing incident

All four fork-mode campaigns stopped 03:20:32-03:21:09Z after about 1,925-1,960 s: libFuzzer temp files under /tmp were removed from outside ("No such file or directory: /tmp/libFuzzerTemp.FuzzWithFork1767766.dir/C62", "MERGE: failed to parse the control file"). systemd-tmpfiles-clean last ran 14 Dec 14:33. Restarted 03:40:21Z from the saved corpora with TMPDIR inside each run dir for the remaining seconds (19,640-19,677 s). First-segment logs kept as meta-seg1.txt / fuzz-seg1.log.

### XTF on the shared dom0 lab (4.19.6-7, boot_id bc0c5942-3438-4f30-a797-90a308f0e0b7)

Run 1 (04:04:44-04:04:55Z, categories functional,utility,special): 11 SUCCESS (pv64), 52 CREATE-FAILED: HVM "device model did not start: -3" (no QEMU in Qubes dom0), pv32pae "cannot (re-)build domain" (CONFIG_PV32=n). Run 2 boots the HVM binaries as PVH (they carry XEN_ELFNOTE_PHYS32_ENTRY). XSA and in-development categories only in private labs (host-crash risk on a shared lab).



## FRED line-by-line (15 Dec 04:35-05:00Z)

| Area | Verdict | Guard / reason |
|---|---|---|
| entry_from_pv() (traps.c 2275-2490) | clean | guest INT n (type SW_INT) checked with permit_softint() against the guest trap table, else #GP with IDT error code after rewinding insnlen; vectors 3/4 follow IDT DPL3 behaviour; NMI/EXT_INTR/#DF/#MC dispatched by hardware event type; fatal arms only for vectors a PV64 guest can't raise (TS, CSO, VE, VC, HV, SX, reserved) or nested delivery; emulated SYSCALL rewrites CS before guest_kernel_mode() but that rests on TF_kernel_mode |
| entry_from_xen() (2591-2680) | clean | same dispatch for ring-0 events |
| handle_eretu_event() (2491-2587) | recovery choice clean; event-data copy reversed = finding-01 | #GP(0) with bad metadata or SL != 0 -> eretu_error_dom_crash (guest only); guest #GP/#NP/#SS/#PF -> entry_FRED_R3 with the guest frame. Line 2578 copies cpu_regs_fred_info(gregs) INTO the fault frame; cpu_info->_fred (per CPU, outside CTXT_SWITCH_STACK_BYTES, never written by software) keeps the last ring-3 event data; handle_PF(regs, fi->edata) at 2358 then uses it. IDT path reads %cr2 (1810). |
| entry-fred.S | read in full | 73 lines |

XTF probe tests/pv-ldt-return (PV64): SUCCESS on 4.19.6-7 IDT (phase 1 #PF cr2 0x110000 = LDT address, phase 2 no fault). No FRED host (aws3/aws4/e2e1 Xeon 6975P-C, aws2 EPYC Genoa, perf2bm/perf3bm Xeon E-2386G).


| FRED PV GS bases (domain.c load_segments 1792-1860, save_segments 1969-2000; pv/domain.c toggle_guest_mode 515-570; pv/misc-hypercalls.c 170-260; pv/emul-priv-op.c 930, 1070-1085) | clean | under FRED the active guest GS is MSR_SHADOW_GS_BASE while in Xen; every path swaps by !(kernel) ^ opt_fred or (reg == GS_BASE) ^ opt_fred consistently; WRMSR SHADOW_GS_BASE still caches gs_base_user as in 4.19.6 |
| finding-01 variants | none found | only #PF uses fi->edata on the ERETU recovery path; #DB at ERETU is handled in Xen context with its own frame; ring-0 and higher-SL events never write cpu_info->_fred |

