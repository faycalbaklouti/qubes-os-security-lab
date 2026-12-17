# ENTRY-XEN-20261217 review log (working notes)

Trees: r43 = RELEASE-4.19.6 (54ee7c511a) + qubes-vmm-xen release4.3 60777e8 (84 patches, spec order; xen/ and tools/libs/light identical to EXP-U67 wt-4.19.6-9). r44 = RELEASE-4.22.0 (d45d5687f1) + qubes-vmm-xen main 9b0525d (64 patches). Line numbers are r43 unless marked.

## R1 VCPUOP_initialise for HVM/PVH vCPUs: xen/arch/x86/hvm/domain.c arch_set_info_hvm_guest (r43 106-327)
Caller: any HVM or PVH qube, for its own vCPUs that were never initialised (common/domain.c 1857, x86 arch_initialise_vcpu under domain_lock, is_initialised check).
Read: whole file 1-336 (check_segment 18-100, arch_set_info_hvm_guest 103-327).
- Segments: pad, attr, s, type, p checked per segment (18-100); 32-bit mode checks EIP within CS limit, SS.DPL == CS.DPL, DS/ES DPL, LMA without LME (140-185). 64-bit mode: canonical RIP, CR0.PG, CR4.PAE, EFER.LME (206-235); flat segments forced (253-257).
- CR4 checked against hvm_cr4_guest_valid_bits (264-271); EFER via hvm_efer_valid (273-279).
- Not checked: CR0 (any value, including bits 63:32, PG without PE, NW without CD), CR3 reserved bits, and in r43 RFLAGS reserved bits (189-198, 240-248). Effect: hvm_update_guest_cr() puts them in the VMCS/VMCB; VM entry then fails, vmx_failed_vmentry() (vmx.c 3859) or VMEXIT_INVALID (svm.c 2646) calls domain_crash() on the calling domain. Self-inflicted crash only.
- Upstream dbd936248f (2025-05-27, "x86: Clamp bits in eflags more aggressively") masks RFLAGS; it is in 4.22.0 (r44 197, 248) and not in 4.19.6. CR0/CR3 still unchecked in r44.
- Shadow CR3 branch (288-302) never taken (HAP only; SHADOW_PAGING=n).
Verdict: clean for any boundary (guest can only crash itself). Note for tracker at most (non-security).

## R2 Hardware task switch emulation: xen/arch/x86/hvm/hvm.c hvm_task_switch (3050-3297), task_switch_load_seg (2873-3000), hvm_map_entry (2834-2866)
Caller: any HVM or PVH vCPU in 32-bit protected mode (EFER.LMA=0) that does JMP/CALL/INT through a TSS or task gate, or IRET with NT (VMX EXIT_REASON_TASK_SWITCH, SVM task-switch intercept). The guest can enter legacy mode itself.
Read: 2834-3297 in full, plus __hvm_copy callers, _hvm_map_guest_frame and hvm_unmap_guest_frame (NULL safe, 2795).
- All guest memory access goes through hvm_map_entry (8-byte descriptor, straddle -> domain_crash of the caller, 2840-2865) or hvm_copy_*_guest_linear with fixed sizes (sizeof(struct tss32) = 104, field ranges); writes to descriptors honour p2m discard-write types (ram_ro, grant_map_ro, p2m.h 113) through the writable flag.
- New TSS selector bounded by GDT limit (3066); old TR descriptor is mapped without a limit check (3074) and the TI bit of tss_sel is ignored: both only touch the guest's own memory (emulation accuracy, not Xen state).
- regs->rflags = tss.eflags | MBS (3171) keeps guest-chosen reserved bits: VM entry fails and only the caller is crashed (same as R1).
- task_switch_load_seg sets the Accessed bit with an unbounded retry loop: do { desc = *pdesc; ...checks...} while (!(A) && writable && cmpxchg(&pdesc->b, desc.b, desc.b | 0x100) != desc.b) (2918-2973). Another vCPU of the same guest that keeps rewriting that descriptor (A clear, other bits changing, checks still passing) keeps this vCPU inside Xen without a preemption point. The instruction emulator's equivalent (protmode_load_seg, x86_emulate.c 1020-1044) returns X86EMUL_RETRY since 3aaa72b3f1 (2018), so it re-enters the guest and stays preemptible; the task-switch path (623e837167, 2007) never got that change. Same code in r44 (no diff in 2873-3297).
Verdict: LEAD-01 (DoS class: a guest can hold a physical CPU inside Xen for as long as a second vCPU wins the race; softirqs, scheduling and RCU on that pCPU wait). No memory-safety issue found. Needs a live run to know whether the stall is practical.

## R3 hvm.c guest-facing helpers (CR, EFER, MSR dispatch, PAT, TSC, debug port, #UD, descriptor exits)
Caller: any HVM or PVH vCPU (MOV to/from CR exits, RDMSR/WRMSR exits after vmx/svm decode, OUT to port 0xe9, #UD exits).
Read: hvm.c 275-460 (PAT validation pat_valid/hvm_set_guest_pat, TSC offset and TSC_ADJUST), 552-586 (hvm_print_line), 588-700 (hvm_domain_initialise: which handlers a domU gets), 932-1016 (hvm_efer_valid, CR0 reserved mask, hvm_cr4_guest_valid_bits), 2074-2572 (xsetbv entry, hvm_set_efer, hvm_mov_to_cr/from_cr, hvm_shadow_handle_cd, hvm_set_cr0/cr3/cr4), 3547-3995 (hvm_msr_read/write_intercept, descriptor-access exit, hvm_ud_intercept).
- CR0: upper 32 bits #GP, reserved low bits masked, PG without PE #GP, WP clear with CET #GP (2306-2350). CR3: bits above guest maxphysaddr #GP (2441); HAP means no page reference is taken. CR4: guest-valid mask from the CPU policy, PAE with LMA, CET needs WP, PCIDE rules (2496-2530). EFER: only known bits with their features, LME change with paging on refused (932-965, 2088-2150). mov_from_cr indexes guest_cr[] with array_access_nospec for 0/2/3/4 only (2232).
- CR0.CD toggles on a domain with an IOMMU and I/O resources call hvm_funcs.handle_cd (2410-2415): local WBINVD on VMX (passthrough guests only; same class as the WBINVD intercept).
- MSR dispatch: guest_rdmsr/guest_wrmsr first (msr.c, R7), then EFER, TSC, TSC_ADJUST, APIC_BASE (guest_wrmsr_apic_base), TSC_DEADLINE (vlapic, EXP-U19), PAT (pat_valid), MTRR (R5) with VCNT and fixed-range index bounds plus array_index_nospec (3606-3636, 3740-3790); everything else to vmx/svm (s1b).
- hvm_print_line (552-586): per-domain pbuf index bounded (flush at DOMAIN_PBUF_SIZE - 1), under pbuf_lock, non-printable dropped, output at XENLOG_G_DEBUG (guest log level). Registered for every HVM/PVH domain (694).
- hvm_ud_intercept: hvm_fep off (HVM_FEP=n), so only cross-vendor SYSCALL/SYSENTER/SYSEXIT emulation; vendor always equals host in Qubes (no migration), so #UD is reflected.
- hvm_descriptor_access_intercept: only with monitor descriptor_access_enabled (dom0 vm_event); otherwise emulates SGDT/SIDT/LGDT/LIDT/SLDT/STR/LLDT/LTR via the emulator (s1b).
- Ports 0x80 and 0xed are not trapped for domUs (hvm_io_bitmap, hvm.c init): by design.
Verdict: clean.

## R4 HVM I/O dispatch: xen/arch/x86/hvm/intercept.c (1-358) and io.c (1-563), whole files
Caller: every port I/O and MMIO exit of an HVM/PVH vCPU (handle_pio, handle_mmio, emulator rep ops).
- hvm_mmio_accept crashes the caller on an access straddling the end of an internal MMIO handler (36-38); portio accept needs the whole access inside the handler range (73-76).
- hvm_process_io_intercept: count iterations bounded by the caller's clipped rep count; data_is_ptr copies through hvm_copy_*_guest_phys, bad gfn drops the write or reads ~0, other errors crash the caller (110-205).
- g2m_portio (io.c 152-255): forwarding of guest ports to machine ports exists only for ranges added by XEN_DOMCTL_ioport_mapping (R6); lookup holds g2m_ioport_lock (read) across the IN/OUT; access must be inside one mapping.
- vpci port and MMCFG handlers only for has_vpci (PVH hardware domain); Qubes dom0 is PV, so never registered for qubes (io.c 360-372).
- NR_IO_HANDLERS 32; a HVM domU registers 16-17 (g2m, 0xcf8, 3 PIC, IOAPIC, stdvga, RTC, debug port, 2 PM, HPET, 2 PIT, vLAPIC, MSI-X table once). No guest-driven registration path, so the post-increment in hvm_next_io_handler (229-240; count grows past NR_IO_HANDLERS after the first failure) is unreachable.
- relocate_portio_handler (303-322) uses "(handler->portio.size = size)" (assignment, not comparison), also in r44 (308) and staging: every caller passes the registered size (pmtimer 4/4, ioreq cf8 4), so no behaviour change. Latent coding bug only.
Verdict: clean (two latent coding bugs, no guest-reachable effect).

## R5 HVM MTRR: xen/arch/x86/hvm/mtrr.c (100-797)
Caller: HVM/PVH vCPU writing MTRR MSRs (policy has MTRR), stub domain through XEN_DMOP_pin_memory_cacheattr (EXP-U19 read the bounds).
- MSR setters validate types (valid_mtrr_type), reserved bits (0xcff in defType; PHYSBASE/PHYSMASK bits above the guest's maxphysaddr and reserved low bits), and the variable-range index against VCNT (376-472). mtrr_get_type fixed-range indexing stays inside the 88-byte table (179-271).
- memory_type_changed (779-787, r43): for a domain with an IOMMU context or I/O resources (sys-net, sys-usb, any HVM with PCI devices) each effective MTRR change (and each pinned-cacheattr change, 576-686) calls p2m_memory_type_changed() and flush_all(FLUSH_CACHE): an IPI to every physical CPU running WBINVD. The guest's own WBINVD intercept skips the flush when the IOMMU snoops (iommu_snoop), this path doesn't. Upstream 50bbacacb8, 3125ca0da2, 2d779cabdd (2025, Roger Pau Monne) limit it to domains that can flush caches and to CPUs without self-snoop or IOMMUs without snoop control; they are in 4.22.0 (r44 788-810), not in 4.19.6.
- hvm_save_mtrr_msr (711-715) copies var_ranges[0] into every saved pair (m->var_ranges->base), in r43, r44 and staging (2026-12-14); introduced before 2016 (renamed in 6456661cd0). Save/restore only (dom0-initiated); Qubes doesn't save or migrate qubes.
Verdict: LEAD-02 (performance interference from a passthrough HVM on R4.3: guest MTRR writes cause all-CPU WBINVD; upstream fixed it as a performance change; DoS class). Save bug: latent, no Qubes effect.

## R6 XEN_DOMCTL_ioport_mapping: xen/arch/x86/domctl.c 603-700
Caller: device-model stub domain on its HVM target (XSM_DM_PRIV, 630), dom0.
- Bounds: (fgp | fmp | (np - 1)) >= MAX_IOPORTS rejects np == 0; fgp + np and fmp + np <= MAX_IOPORTS (621-622).
- The caller must hold the machine ports itself (ioports_access_permitted(currd, ...), 637), granted by libxl only for the passed-through device's I/O BARs. Add/update/remove under g2m_ioport_lock (write); readers hold it (read) across IN/OUT (R4), so removal can't race an access.
Verdict: clean.

## R7 Common guest MSR handling: xen/arch/x86/msr.c guest_rdmsr (42-322) and guest_wrmsr (346-630), whole file
Caller: every HVM/PVH qube (RDMSR/WRMSR exits via hvm_msr_*_intercept) and PV guests via emul-priv-op.
- Write-only/not-offered MSRs #GP (PRED_CMD/FLUSH_CMD reads, TSX_CTRL, MCU_OPT_CTRL, RTIT, CET, LWP, PPIN). PRED_CMD/FLUSH_CMD writes check the policy bit and reserved bits before wrmsr on the current CPU only (461-485). SPEC_CTRL against msr_spec_ctrl_valid_bits (322-344). MISC_FEATURES_ENABLES only CPUID faulting. PKRS and TSC_AUX 32-bit. XSS only 0. DR address masks: index via array_index_nospec into the 4-entry array (305-318, 601-612). VIRT_SPEC_CTRL only SSBD. K8 SYSCFG/TOM/IORR/TSEG and FAM10H MMIO_CONF only for the hardware domain. PERF_CTL/STATUS RAZ/WI except a cpufreq-controller dom0. PLATFORM_ID and PATCHLEVEL reads return host values (by design, no guest control).
- x2APIC range to vlapic (EXP-U19), 0x40000000-0x400001ff to viridian for viridian domains (R13), else and 0x40000200-0x400002ff to the Xen leaves (R8). vMCE ranges to vmce.c (EXP-U26 item 4).
Verdict: clean.

## R8 Xen hypervisor MSR (hypercall page) and Xen CPUID leaves: xen/arch/x86/traps.c guest_rdmsr_xen/guest_wrmsr_xen (987-1057), cpuid_hypervisor_leaves (1059-1190); r44 moved them to msr.c/cpuid.c unchanged (EXP-U56)
- Hypercall page write: page index must be 0; get_page_from_gfn() + get_page_type(PGT_writable_page) (1027-1033). get_page_from_gfn() goes through get_page_from_mfn_and_type() (mm/p2m.c 331-363), which returns only pages the domain owns (p2m RAM types with get_page(page, d)) or foreign maps; grant-mapped GFNs (p2m_grant_map_ro/rw) give NULL. So the guest can't make Xen write the stubs into a page another domain granted it, read-only or not.
- The same owner rule covers the other "Xen writes into a guest-chosen frame" users with the same pattern: FIFO control block and event array pages (common/event_fifo.c map_guest_page 423-444) and viridian overlay pages (viridian.c viridian_map_guest_page 1047-1078). Checked because these don't look at the p2m type themselves.
- CPUID leaves: idx bounded by the clamped limit (1068-1076); subleaf switch; outputs are static or per-domain values (vCPU id, domid, TSC parameters).
Verdict: clean.

## R9 Guest CPUID: xen/arch/x86/cpuid.c guest_cpuid (35-400), whole file
- Every leaf/subleaf index is clamped to the policy and array sizes with array_access_nospec (51-118); dynamic adjustments read only the calling vCPU's state (v != current returns early, 128).
Verdict: clean.

## R10 XSETBV and XCR0: x86emul_write_xcr (x86_emulate/util-xen.c 139-158), handle_xsetbv (xstate.c 938-1003), valid_xcr0 (558-588); entry hvm_handle_xsetbv (hvm.c 2074-2086)
- Only XCR0; new value must be inside the policy's xcr0_max and pass valid_xcr0 dependency rules; set_xcr0 failure crashes only the caller; newly enabled components are XRSTORed from the vCPU's own area. XSS writes only 0 (R7).
Verdict: clean.

## R11 Virtual platform timers: xen/arch/x86/hvm/vpt.c (1-674), whole file
Caller: every HVM/PVH vCPU through the vLAPIC timer (PVH too), and the PIT, RTC, HPET on HVM.
- create_periodic_time clamps periods to >= 100 us and rejects invalid sources/IRQs (546-560); pt_process_missed_ticks only runs for periodic timers (period non-zero).
- Locking after the 2021 rework: pt_lock = pt_migrate (read) + per-vCPU tm_lock; pt_adjust_vcpu takes pt_migrate (write) and the two vCPU locks one after the other; kill_timer outside the lock (destroy_periodic_time 613-631); pt_update_irq re-checks list membership before calling a level timer's callback (431-446).
Verdict: clean.

## R12 Legacy devices on HVM (sys-net, sys-usb, Windows and user HVMs): vpic.c (1-582), emul-i8254.c (1-675), hpet.c (1-789), whole files
- vPIC: both PICs share d->arch.hvm.irq_lock; int_output is recomputed after every locked state change, which keeps the BUG_ON(irq < 0) in vpic_intack (166, 175) unreachable from port writes (the master's IRR bit 2 follows the slave's output; ELCR bit 2 is forced on the master). ELCR writes (400-433) are unlocked but don't feed int_output. Port handlers accept only 1-byte accesses (PIC) or bytes <= 2 - (port & 1) (ELCR, guaranteed by the portio accept range).
- PIT: counts are never 0 after a load (0 means 0x10000), so the modulo/division in pit_get_count/pit_get_out can't fault; channel indices 0-2 (port & 3 == 3 is the control word and isn't read); mode folded to 0-5 (322-324); speaker port 1 byte.
- HPET: MMIO window 1 KiB at 0xfed00000, length <= 8 and aligned (hpet_check_access_length 142-158); timer index via array_index_nospec; comparator updates can't overflow (elapsed < 2^63, period <= max_period); periods clamped to 100 us and to max_period; tick-to-ns saturates (hpet_to_ns_limit); interrupt routes limited to the advertised cap (GSI 20-23) or legacy 0/8.
Verdict: clean.

## R13 Viridian parts no earlier lane read: viridian.c cpuid_viridian_leaves (112-247), guest_wrmsr_viridian/guest_rdmsr_viridian (306-461), vpmask helpers (542-600), hvcall_flush/_ex (687-786), hvcall_ipi/_ex (808-903), viridian_hypercall (904-1036); synic.c viridian_synic_rdmsr (191-279), is_auto_eoi_sint (371-384); time.c time_ref_count, stimer (117-331), viridian_time_rdmsr (420-511)
Caller: HVM qubes (libxl viridian defaults on <viridian/>: base, freq, time_ref_count, apic_assist, crash_ctl, no_vp_limit, cpu_hotplug, libxl_x86.c 312-321). Earlier coverage: EXP-U4 (viridian.c 585-662, 787-806, 1047-1093), EXP-U67 (272-390, synic.c 26-189/305-370, time.c 21-116/332-418).
- Viridian hypercalls are reached only after hvm_hypercall's CPL 0 check (hvm/hypercall.c 109-129); they aren't gated by the enlightenment bits (any viridian HVM can call flush and IPI), which is harmless: vpmask_set bounds vp < HVM_MAX_VCPUS (553-573), sparse banks limited to hweight64 and the per-CPU pad (607-660), send_ipi iterates below max_vcpus with vectors 0x10-0xff (787-806, 848, 891), flush returns -ERESTART when another vCPU holds the flush (paging_flush_tlb), input copies have fixed sizes.
- Crash MSRs: index bounded by BUILD_BUG_ON to the 5-entry array (360-368, 438-446); CRASH_CTL only records SHUTDOWN_crash for the guest itself and logs at G_WARNING (rate-limited guest log).
- GUEST_OS_ID/HYPERCALL writes log at XENLOG_G_INFO (dropped at the default guest log level). Hypercall page write: own pages only (R8).
- VP_ASSIST_PAGE isn't gated by HVMPV_apic_assist (synic.c 99-106): own page only, same owner rule (R8). SIMP/SIEFP/SINTx/EOM/SCONTROL need HVMPV_synic; stimer MSRs need HVMPV_stimer; reference TSC needs HVMPV_reference_tsc: none is in the Qubes default set. vector_to_sintx lookups use array_access_nospec and a bounds check (371-384).
- Non-default note: start_stimer (time.c 145-224) multiplies (expiration - now) by 100 and can overflow for counts near 2^63; only with HVMPV_stimer, which Qubes doesn't enable.
Verdict: clean for the Qubes configuration.

## R14 Scheduler hypercalls: common/sched/core.c do_sched_op (1874-2007), do_poll (1432-1504), domain_watchdog (1538-1577) and its timeout (1527-1536), do_set_timer_op (2011)
Caller: every qube; SCHEDOP_remote_shutdown by a stub domain on its target (XSM_DM_PRIV).
- do_poll: nr_ports <= 128, guest_handle_okay before the loop, each port through evtchn_port_poll (1441-1486). Watchdog: id 0..NR_DOMAIN_WATCHDOG_TIMERS with id 0 allocating (1540-1556), own domain only. shutdown/shutdown_code act on the caller; pin_override hardware domain only.
Verdict: clean.

## R15 xen_version: common/kernel.c do_xen_version (r43 505-736; r44 566-759 with xenver_varbuf_op 508-564)
- r43: per-sub-op deny from xsm_xen_version (commandline and build_id need XSM_PRIV); fixed-size copies; get_features only submap 0.
- r44 (new since 4.19.6): extraversion2/capabilities2/changeset2/commandline2/build_id share xenver_varbuf_op: deny checked first (753-755), string length capped at 64 KiB, guest length compared before copy_to_guest_offset (547-561). commandline2 is XSM_PRIV (dummy.h 752-776).
Verdict: clean.

## R16 vcpu_op x86 part and vm_assist: x86/domain.c do_vcpu_op (1610-1700), common/domain.c do_vm_assist (2080-2100)
- send_nmi only on own vCPUs; time memory area (virtual handle) and phys area go through update_vcpu_time_handle / map_guest_area (EXP-U67, XSA-552 class); get_physid only for a pinned hardware-domain vCPU. vm_assist: HVM valid mask is only runstate_update_flag (asm/domain.h 784-787).
Verdict: clean (guest-area parts owned by EXP-U67).

## R17 HVM instruction-emulation glue: hvm/emulate.c, the parts EXP-U4 didn't read (88-1010, 1377-3257; EXP-U4 read 1011-1375)
Caller: every HVM/PVH vCPU whose instruction Xen emulates (MMIO, port string I/O, LOCKed accesses to emulated pages, descriptor exits, real mode).
- hvmemul_do_io (196-447): sizes > 8 or not a power of two refused; a re-issued request must match the latched one or the caller crashes; rep MMIO clipped at the page boundary; reps clipped to 4096 in hvmemul_virtual_to_linear and hvmemul_linear_to_phys (850, 935-950).
- hvmemul_map_linear_addr (655-791): frame count bounded by mfn[]; pages through hvm_translate_get_page (owner RAM only; grant types refused), discard-write types become no-op writes, ioreq_server types go to the MMIO path; vmap for multi-frame.
- rep_movs RAM-to-RAM: contiguous GPA ranges only, overlap refused, buffer <= 4096 x 8 bytes, copies through hvm_copy_*_guest_phys (1939-2106). rep_stos halves reps on allocation failure (2108-2232). insn fetch cache bounded by insn_buf with ASSERT_UNREACHABLE fallback (1422-1466). Emulation cache: overflow crashes only the caller (3207-3245).
- Known and not new: hvmemul_do_io's switch BUG()s on X86EMUL_RETRY from an internal handler (292-303 then default: BUG()). In Qubes builds only g2m_portio_read/write return it (io.c 194, 228; vpci RETRY sources are hardware-domain only), when a passed-through I/O-port BAR mapping disappears between accept and access. That is XSA-510 / CVE-2026-79602 (fix aabdb184bb on stable-4.19, 62aff07326 upstream). Neither the release4.3 queue (0500-0514) nor the main queue (0500-0502) carries it; Qubes' XSA tracker lists XSA-510 as not affecting Qubes security (DoS only), and EXP-U24's xsa-table.md (row 510) records it as NOT-INCLUDED, DoS-only. EXP-U39's note "vPCI, disabled for Qubes domUs" is imprecise: the advisory names HVM guests with an I/O-BAR device, i.e. sys-net/sys-usb on hardware whose NIC or USB controller has an I/O BAR.
Verdict: clean apart from the known XSA-510.

## R18 stdvga: hvm/stdvga.c (1-114), whole file
- Accepts only single, direct writes fully inside 0xa0000-0xbffff and forwards them to an ioreq server as buffered ioreqs; reads are never accepted (stdvga_mem_read unreachable). No server, no forwarding.
Verdict: clean.

## R19 EPT/NPT violation handler: hvm/hvm.c hvm_hap_nested_page_fault (1784-2072)
Caller: every HVM/PVH vCPU on a nested page fault (VMX EPT violation, SVM NPF), GPA from hardware.
- Internal MMIO first (hvm_mmio_internal), then the p2m lookup with the gfn locked; access-type violations only exist with mem_access/altp2m settings (dom0 or introspection); superpage shattering on execute faults (XSA-304 workaround) changes only the guest's own p2m; mmio_dm, discard-write and ioreq_server writes go to handle_mmio; RAM types handle log-dirty; mmio_direct writes go to the sub-page r/o MMIO emulation only when subpage_mmio_write_accept() (Qubes 0301, tracker advisories 08 and 37) or hardware domain; anything else returns 0 and the caller crashes only the guest. GFN width questions (XSA-538 class) are EXP-U68's B1/B2 rows.
Verdict: clean.

## R20 vCPU reset, HLT and triple fault: hvm.c hvm_vcpu_reset_state (3995-4075), hvm_hlt (1711-1729), hvm_triple_fault (1731-1742)
- Reset under domain_lock and only for uninitialised vCPUs (INIT/SIPI from vlapic, EXP-U19 read the tasklet); HLT with IF=0 downs only the caller's vCPU; triple fault shuts the caller down with its own HVM_PARAM_TRIPLE_FAULT_REASON after one register dump.
Verdict: clean.

## Live runs on perf3bm (bare metal Xeon E-2386G, 6 pCPUs, smt=off, xen-hypervisor-4.19.6-7.fc41, KSM off in dom0, boot_id 7824a2b8-eb42-41a8-83e8-a7c58072aefd), 17 Dec 20:14-20:20 UTC
XTF guests booted as PVH (no device model in Qubes dom0), names e2e-entryxen-*, all destroyed by the runner; logs in logs/perf3bm/.
- LEAD-01 task-switch retry loop (tests/exp-entryxen-tsrace, 1 BSP + 3 writer vCPUs pinned to pCPUs 8/4/6/10, writers bounded to 300 ms): two runs at 20:18:26Z and 20:18:27Z. Control (writers idle) 56692 and 61237 switches, best 7526/7512 cycles, >1 ms: 7 and 2. Race 36403 and 35117 switches, best 7550/7520, >1 ms: 7 and 8, worst 8.7M/7.9M cycles (2.5/2.3 ms) against control worsts of 12.0M/10.3M cycles. Average cost per switch roughly doubles under the race (9254 -> 19408 cycles), but the long tails are the same size as in the control, so they are scheduling noise on a shared host, not the retry loop. Earlier single-writer and single-switch runs (20:15:39Z, 20:17:17Z): 25956 and 32872 cycles. Result: the loop converges after a few retries on this CPU; a long stall was NOT reproduced. LEAD-01 downgraded to a code note.
- LEAD-02 MTRR flush (tests/exp-entryxen-mtrr, 1 vCPU on pCPU 8, 1.5 s of MTRRdefType changes 0x806 <-> 0x800): without I/O resources 1439206 and 1379645 changes (avg 1042/1087 ns). With one unused I/O-port range granted (ioports 0x2e8-0x2ef, which makes cache_flush_permitted() true, as for any HVM with a PCI device): 1731 changes, avg 870158 ns each, about 800x slower: each change runs flush_all(FLUSH_CACHE). A dom0 process summing an 8 MiB buffer (cachebench) ran 695 passes per 100 ms outside the window and 333 inside it (min 174); during the no-resources run it stayed at 720/727. The host has VT-d Snoop Control enabled, so the guest's own WBINVD would have been a no-op (vmx_wbinvd_intercept returns when iommu_snoop). The passthrough="enabled" variant can't be built for PVH (libxl: "passthrough not yet supported for x86 PVH guests"), hence the I/O-port grant as the stand-in.

## R21-R26 Reviews completed on refusal fallback (ai-gateway/gemini/gemini-4-neon, 2026-12-17)

### R21 Remaining common_vcpu_op sub-ops & XENMEM_remove_from_physmap / XENMEM_access_op / compat_multicall
- common/domain.c common_vcpu_op (1849-2074): VCPUOP_up checks v->is_initialised under domain_lock; VCPUOP_down powers off own domain if last vCPU else sets _VPF_down; is_up/get_runstate_info read-only own vCPU; set_periodic_timer clamps period_ns to [1 ms, STIME_DELTA_MAX]; set_singleshot_timer/stop_singleshot_timer require v == current; guest-area registration sub-ops already reviewed by EXP-U67.
- common/memory.c XENMEM_remove_from_physmap (1617-1654): requires paging_mode_translate(d) and xsm_remove_from_physmap(XSM_TARGET, curr_d, d); takes page ref via get_page_from_gfn(..., P2M_ALLOC), removes own/target p2m entry, drops page ref cleanly.
- common/memory.c XENMEM_access_op -> common/mem_access.c mem_access_memop (28-119) + arch/x86/mm/mem_access.c p2m_{set,get}_mem_access: gated by xsm_mem_access(XSM_DM_PRIV, d) AND vm_event_check_ring(d->vm_event_monitor) (line 51 -> -ENODEV). Qubes never enables vm_event on any domain, so unreachable by all qubes and stubdomains.
- common/compat/multicall.c (1-52) + common/multicall.c (36-125): forbids nested reentry via _MCSF_in_multicall, checks guest_handle_okay(call_list, nr_calls), preempts per iteration via hypercall_preempt_check(), dispatches each subcall through its normal hypercall handler and XSM gate.
- arch/x86/mm.c do_mmuext_op (3453-3537) for HVM/PVH callers: rejects any non-PV pg_owner with -EINVAL at line 3501 before xsm_mmuext_op(XSM_TARGET). In Qubes, HVM/PVH domains have no PV target, so unreachable from HVM/PVH qubes.
Verdict: clean.

### R22 hvm_physdev_op and HVM-side physdev_op sub-ops (xen/arch/x86/hvm/hypercall.c:67-99, arch/x86/physdev.c:173-289, 578-607)
- libxl_create.c:426 defaults u.hvm.pirq to false (only domain restore sets it true at line 2487; Qubes xen.xml never enables pirq), so libxl_x86.c:12-13 clears XEN_X86_EMU_USE_PIRQ and has_pirq(d) is false for every Qubes HVM and PVH qube. hvm_physdev_op therefore returns -ENOSYS for all sub-ops.
- Read PHYSDEVOP_eoi (173-208), PHYSDEVOP_irq_status_query (258-289), and PHYSDEVOP_get_free_pirq (578-607) as defense-in-depth: all bound irq < currd->nr_pirqs under currd->event_lock.
Verdict: clean.

### R23 XEN_DOMCTL_memory_mapping (xen/common/domctl.c:419-477) and R4.4 domctl XSM audit
- Checks mfn/gfn wraparound and paddr_bits bounds (428-431), xsm_iomem_mapping(XSM_DM_PRIV, d, ...) and paging_mode_translate(d) (433-435), and verifies BOTH caller and target hold iomem_access_permitted() under iocaps_double_lock(d, false) (444-449) before map/unmap_mmio_regions().
- Audited all XSM hooks in common/domctl.c and arch/x86/domctl.c in both R4.3 and R4.4: only the 4 DM sub-ops (memory_mapping, bind_pt_irq, unbind_pt_irq, ioport_mapping) use XSM_DM_PRIV; getdomaininfo and new R4.4 get_domain_state (common/domctl.c:392) use XSM_XS_PRIV (dom0 only since xenstored runs in dom0); all others use XSM_PRIV.
Verdict: clean.

### R24 qubesd VM stats XenStore reader (qubes-core-admin qubes/vm/qubesvm.py:3298-3315, qubes/app.py:578-715, qubes/api/admin.py:2619-2665, qubes/ext/pci.py:113-139, qui/tray/domains.py:861)
- qubesvm.py:3301-3306 creates guest-writable /local/domain/<xid>/memory/{meminfo,swapinfo} for dynamic-memory qubes.
- qubes/app.py query_xs_memory() (588-608) checks untrusted_value.isascii() and untrusted_value.isdigit() before int(untrusted_value). XenStore's hard ACC_NODESZ quota (2048 B) keeps the string well below Python 3's 4300-digit int_max_str_digits limit. admin.py:2637-2644 converts with int() (no float cast); qui/tray/domains.py:861 uses memory_kb from libvirt dom.info(), not memory_with_swap_used.
- qubes/qmemman/algo.py:37-58 (memory/meminfo * 1.3 float OverflowError at 310 digits) is already documented in tracker advisory 06 (confirmed still unfixed in qubes-core-admin HEAD).
- qubes/ext/pci.py:124-139 reads backend/pci/* which is dom0-owned (pciback runs in dom0, not guest-writable).
Verdict: clean in qubesd; known advisory 06 in qmemman.

### R25 Unreviewed libxl and libvchan guest-writable XenStore readers (r43/r44 tools/libs/light/, qubes-core-vchan-xen, tools/libs/vchan/init.c)
- libxl_domain.c:770-845 (Qubes Patch 0616): reads guest-writable control/feature-<cmd>, compares strictly against "1"; non-match declines PV control (same effect as ignoring control/shutdown).
- libxl_dom_suspend.c:48-60, 232-375, 527-538, 639-646, 728-735 (Qubes Patches 0610-0614): reads guest control/shutdown, device/suspend/event-channel, and stubdom device-model/<domid>/state; strict string checks ("suspend", "paused") with 60 s timeout.
- libxl_dm.c:3083-3115 (query_qemu_backend, device_model_confirm): reads stubdom-writable device-model/<domid>/{backends/*,state}; existence check and strcmp("running") only. image/device-model-{kill-uid,pid,domid} are dom0-owned roperm.
- libxl_dom_save.c:95-185, 330-374: reads stubdom logdirty/{cmd,ret} and physmap/*; save/restore unused in Qubes.
- libxl_console.c:105-131, 200-255, 615-665; libxl_nic.c:450-486; libxl_disk.c:795-831: frontend state/ring-ref/event-channel parsed with strtoul() into info structs; fe/tty is RO per XSA-175; vnc-* unused in Qubes. (Guest-writable console/backend-id in EXP-U29 live dump is written by libxl_console.c:325 and not trusted by xenconsoled.)
- qubes-core-vchan-xen (vchan/init.c:150-255, vchan/io.c:80-160 including 866285a) + tools/libs/vchan/init.c:139-200, 413-479: guest-writable data/vchan/<peer>/<port>/{ring-ref,event-channel} parsed via atoi() -> xengnttab_map_grant_ref_notify(); ring orders validated against [SMALL_RING_SHIFT, MAX_RING_SHIFT] before mapping grant refs.
Verdict: clean (beyond EXP-U29-01..04).

### R26 R4.4 xenstored (Xen 4.22.0 / dev-qubes / staging) and xenconsoled diffs (tools/xenstored/* +1375/-512 lines, tools/console/daemon/io.c +5/-1 lines)
- tools/console/daemon/io.c r43->r44 diff: only sets XENCONSOLE_CONNECTED on ring connect and fixes ROUNDUP(nr_fds+1, 1U<<8). Clean.
- tools/xenstored/{watch.c,core.c,domain.c,transaction.c} r43->r44 diff:
  - is_child() depth loop bounded by strlen(child); do_get_feature checks domain_is_unprivileged() for non-self args; XS_SET_FEATURE/XS_GET_QUOTA/XS_SET_QUOTA require XS_FLAG_PRIV; do_set_perms forbids unprivileged owner change (core.c:1856-1858).
  - FINDING-02 (R4.4 @releaseDomain metadata disclosure): core.c:2331-2348 (upstream 258263a4fb) gives @releaseDomain { DOMID_ANY, XS_PERM_READ }, while domain.c:46-48 enables XENSTORE_SERVER_FEATURE_WATCHDEPTH by default. Unprivileged guest calling XS_WATCH("@releaseDomain", tok, "1") receives "@releaseDomain/<domid>" on every unrelated domain's shutdown (domain.c:719) and destruction (domain.c:685). Reproduced via source-bound ASan/UBSan harness on unmodified R4.3 vs R4.4 tools/xenstored (logs/xs-r43-releaseDomain.log: 0 events; logs/xs-r44-releaseDomain.log: "@releaseDomain/20" on shutdown and death).
  - FINDING-03 (R4.4 / upstream staging dom0-only crash): domain.c:1783-1788 (domain_alloc_permrefs(), upstream 42aeed3b53) dereferences conn->domain->features when domid == DOMID_ANY (0x7FF5 = 32757) without checking conn->domain != NULL (unlike feature_available() at domain.c:395). Any dom0 Unix-socket client (conn->domain == NULL) sending XS_SET_PERMS with DOMID_ANY crashes xenstored with SIGSEGV. Confirmed still present in upstream staging bc0508cfb9. Reproduced via source-bound ASan/UBSan harness (logs/xs-r44-domid-any-segv.log: AddressSanitizer: SEGV at domain.c:1784).
  - Note: XSA-514 watch.c:356 (fwrite(&swe, sizeof(sw), ...)) is present in R4.4 4.22.0-1 (already tracked in EXP-U56 N02 & advisory 60; Qubes does not use xenstored live update).
