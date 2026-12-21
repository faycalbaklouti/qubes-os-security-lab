# XV-007B: similar code for the leads of lanes XF44-0058 to XF44-0067

For each of the 37 leads that were not refuted, I ran one `xenidx.py similar` on the function that holds the lead, and two `xenidx.py query --tree r44` runs that describe the code pattern (k = 8 each, 111 runs). The raw output is in the lane's `variants-raw.txt`, and the job list with the query texts is in `variant-jobs.json`. I read every hit not already covered by a lead of these lanes or by an earlier record. Two checks were also made by hand over the whole file: every `hvm_funcs` hook in hvm.h that is called without a NULL check, against the hooks set in svm.c and vmx.c (for X44-0067-02), and every wrapper that drops a hook's result (for X44-0067-01).

Three locations came out of this: two code-notes and one refuted candidate. No new needs-lab item.

## LEAD V-007B-01 | xen/arch/x86/hvm/vmx/vmcs.c:1016 | vmx_vmcs_switch() VMCLEARs the current VMCS and loads the next one with interrupts enabled
VERDICT V-007B-01: code-note

- Code: vmx_vmcs_switch() (vmcs.c:1011-1032) runs __vmpclear(from) at :1016 and __vmptrld(to) at :1019, and only then updates vmcs_pa and this_cpu(current_vmcs) (:1021-1023). It takes vmcs_lock, but that lock does not disable interrupts. It is called for every nested VM entry and exit (virtual_vmentry() and virtual_vmexit() through nvmx_switch_guest(), which entry.S calls before `cli`).
- Defect: between the two instructions no VMCS is current, while vmcs_pa and current_vmcs still name `from`. An interrupt handler that reads the current vCPU's VMCS passes vmx_vmcs_try_enter() (it only compares vmcs_pa with current_vmcs for current, vmcs.c:852-853), and vmread() then turns the failure into BUG() (vmx.h:323-337). The vPMU interrupt handler is such a reader (hvm_get_segment_register() at vpmu.c:273-275).
- Reach and effect: Xen stops if a PMU interrupt lands in that window. This needs nested HVM, which Qubes disables (see the vvmx.c reach note in VERIFY.md), and vPMU, which is off by default (opt_vpmu_enabled, vpmu.c:35). So it is a code-note: the same window as X44-0063-06, in the function that every nested switch uses.
- Newer code: identical in dev-qubes 119f9b8f47 and r44.

## LEAD V-007B-02 | xen/arch/x86/hvm/vmx/vmcs.c:1036 | virtual_vmcs_enter() and virtual_vmcs_exit() switch to L1's shadow VMCS with interrupts enabled
VERDICT V-007B-02: code-note

- Code: with VMCS shadowing, every get_vvmcs() and set_vvmcs() runs virtual_vmcs_enter(), which loads L1's page as the current VMCS (vmcs.c:1034-1037), and virtual_vmcs_exit(), which VMCLEARs that page and loads this_cpu(current_vmcs) again (:1039-1046). Interrupts stay enabled throughout, and current_vmcs keeps naming the vCPU's own VMCS.
- Defect: in the same way as V-007B-01, an interrupt handler that reads the current vCPU's VMCS reads L1's shadow VMCS while the shadow is current, and hits the BUG() in vmread() in the gap between the VMCLEAR at :1043 and the VMPTRLD at :1045.
- Reach and effect: needs nested HVM, VMCS shadowing hardware and vPMU, all off or unused under Qubes defaults. A wrong value in a PMU sample, or BUG() in Xen. code-note.
- Newer code: identical in dev-qubes and r44.

## LEAD V-007B-03 | xen/arch/x86/xstate.c:396 | xrstor() runs the AMD FPU-pointer scrub once and retries after a fault, like fpu_fxrstor()
VERDICT V-007B-03: refuted

- Code: xrstor() (xstate.c:382 onwards) does the X86_BUG_FPU_PTRS scrub once (:396-401) and then retries XRSTOR in a loop after a fault.
- Why refuted: unlike fpu_fxrstor() (X44-0065-01), the first retry clears xstate_bv for every requested component (stage 1, :465-466). XRSTOR then puts the x87 state in its initial configuration instead of loading it, so FIP, FDP and FOP become 0 and nothing of the previous context stays. This is the path all CPUs with XSAVE take, so the FXRSTOR defect of X44-0065-01 has no counterpart on the hardware Qubes supports.
- Newer code: identical in dev-qubes and r44.

## Searches per lead

| Lead | Hits read beyond the lead itself | Result |
|---|---|---|
| X44-0058-01 | vcpu_block(), do_poll(), pi_wakeup_interrupt(), vmx_pi_desc_fixup() | Same PI blocking chain; SVM sets no vcpu_block hook. No new location |
| X44-0058-02 | vmx_pi_do_resume(), vmx_pi_desc_fixup(); core parking and RCU offline hits are unrelated list users | None |
| X44-0059-01 | vmx_restore_cr0_cr3(), hap_update_cr3(), paging_ga_to_gfn_cr3(), the p2m-pod.c hits | No other CR3-derived lookup with P2M_ALLOC under the paging lock; SVM loads no PDPTRs. X44-0117R-01 is the same defect from hap.c |
| X44-0060-01, X44-0061-01 | svm_get_insn_len(), svm_nextrip_insn_length(), svm_get_task_switch_insn_len(), svm_inject_event(), pv_inject_event() | Already searched for X43-0017-01 in XV-028 VARIANTS.md:46 ("No other source of an unchecked instruction length"); same functions here |
| X44-0060-02 | svm_invlpg(), __invvpid(), vpid_sync_all(), nvmx_handle_invvpid() | Same result as XV-008 VARIANTS.md:35 for X44-0069-01 |
| X44-0061-02 | svm_vmenter_helper(), ept_tlb_flush(), the altp2m invalidate masks | SVM flushes everything on VMRUN when ASIDs are off; the altp2m masks sit in the same skipped block, so the lead already covers them |
| X44-0062-01 | nsvm_vcpu_destroy(), nvmx_cpu_dead(), nvmx_domain_relinquish_resources() | A VMCB has no VMCLEAR state; the relinquish path reaches the same wrong-CPU VMCLEAR through nvmx_purge_vvmcs() (same defect) |
| X44-0062-02, X44-0063-02, X44-0063-09 | every decode_vmx_inst() caller; x86_emulate decode hits are unrelated | All callers are listed in VERIFY.md |
| X44-0062-03 | nvmx_update_virtual_apic_address(), vmx_install_vlapic_mapping() | The first is part of the lead; the second uses Xen's own page |
| X44-0062-04 | nvmx_update_exit_control(), nvmx_update_entry_control(), nvmx_update_pin_control() | Already marked lead in the XF44-0062 ledger |
| X44-0062-05, X44-0063-01 | nvmx_clear_vmcs_pointer(), __clear_current_vvmcs(), nvmx_handle_vmclear() | Covered by the lead |
| X44-0062-06 | vvmcs_to_shadow(), shadow_to_vvmcs(), vmx_vmcs_switch(), virtual_vmcs_exit() | Every shadow access goes through virtual_vmcs_enter(), the lead's BUG site; the interrupt windows are V-007B-01 and V-007B-02 |
| X44-0062-07, X44-0063-03 | the MSR-exit case of nvmx_n2_vmexit_handler(), update_msrbitmap() | The MSR-exit case checks msrbitmap and crashes only the guest (vvmx.c:2503-2516); update_msrbitmap() returns on NULL. Only the two I/O-bitmap uses lack a check (the two leads) |
| X44-0063-04 | virtual_vmcs_vmread_safe(), virtual_vmcs_vmwrite_safe() | Same u32 encoding, covered |
| X44-0063-05, X44-0063-07 | vmx_create_vmcs(), nsvm_vcpu_vmrun() | Nested SVM keeps no launched list. None |
| X44-0063-06 | vmx_vmcs_switch(), virtual_vmcs_enter()/exit() | V-007B-01, V-007B-02 |
| X44-0063-08 | vmx_failed_vmentry(), vmx_vmentry_failure() | None |
| X44-0063-10 | nvmx_handle_invvpid() | Its descriptor is not checked either (L1-internal, noted in SPOTCHECK.tsv). None new |
| X44-0063-11 | nvmx_set_cr_read_shadow(), nvmx_get_tsc_offset() | Both correct (the second checks the control) |
| X44-0063-13 | nsvm_hap_walk_L1_p2m(), nestedhvm_hap_nested_page_fault() | Nested SVM is behind the same nested-HVM gate; not read further |
| X44-0064-01 | vioapic_read(), vioapic_read_indirect(), pit_ioport_read() | The vIOAPIC reads change nothing; the PIT read takes pit->lock (emul-i8254.c:344) |
| X44-0064-02 | vioapic_reset(), rtc_reset(), pit_reset(), pmtimer_reset(), hpet_reset() | vioapic_reset() is X44-0050-03 (XV-006, needs-lab); pit_reset() locks; rtc_reset() only calls destroy_periodic_time(), which locks, and sets two fields the vRTC callbacks do not use; pmtimer_reset() zeroes one counter |
| X44-0064-03 | pt_irq_masked() | Indexes vpic[pt->irq >> 3] only for PTSRC_isa timers on tm_list, where create_periodic_time() enforces irq < 16. None |
| X44-0064-04 | pt_adjust_vcpu(), hvm_migrate_timers() | Same lock set as X44-0050-02 and X44-0034-01 |
| X44-0064-05 | pt_resume(), pt_adjust_vcpu(), pt_restore_timer() | pt_adjust_vcpu() adds to the list under the pt_migrate write lock, which excludes pt_resume(); pt_restore_timer() adds nothing. The PIT, vRTC and vHPET cases are all in the lead |
| X44-0064-06, X44-0064-07 | is_pt_irq(), pt_irq_fired(), pt_intr_post() | Covered |
| X44-0065-01 | xrstor(), fpu_xrstor(), vcpu_restore_fpu() | V-007B-03 (refuted) |
| X44-0066-01 | hap_p2m_ga_to_gfn_real_mode(), paging_ga_to_gfn_cr3(), ept_lvl_table_offset() | The nested EPT index uses 512 entries correctly; XV-002 V-002-01/02 list the other 32-bit callers |
| X44-0067-01 | all hvm.h wrappers | Only altp2m_vcpu_emulate_ve() drops a hook's result and returns true |
| X44-0067-02 | all hvm.h wrappers against the svm.c and vmx.c tables | Only pi_update_irte is called without a NULL check while one vendor (SVM) leaves it unset |
