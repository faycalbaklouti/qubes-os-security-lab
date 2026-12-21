# XV-SW01 variant search for 35 leads without a recorded search

Method: for each lead, one `xenidx.py similar` run on the cited function (`-k 11`: the function itself plus ten hits) and two `query` runs that describe the defect pattern in words (`-k 10` each), on the lead's own tree (r44 for X44 leads, r43 for X43 leads), with the index in `/srv/lanes/xenwave` on aws2. X43-0019-02 got a fourth run, `similar` on `mtrr_var_range_msr_set`, where its verifier placed the defect. That makes 106 runs and 1,060 hit rows. Every hit was checked against the pattern in the source. Where the pattern turns on one call or one lock, every call site was also listed with grep or `xenidx.py callers`. Before a location was added, the ## LEAD and VERDICT lines of every R/XF* FINDINGS.md and R/XV-* VARIANTS.md and VERIFY.md were searched for it. SWEEP.tsv has the exact commands, `runs/` their raw output, and NOTES.md the per-hit reasons for all 35 leads, including the 31 with no new location.

Four new locations follow: three code-notes and one refuted candidate. None needs a lab test.

## LEAD V-SW01-01 | xen/arch/x86/cpu/vpmu_intel.c:612 | the vPMU keeps the ring-0 (OS) enable bits that a 64-bit PV guest writes to its event selects and FIXED_CTR_CTRL, so the guest's counters count Xen's own execution
VERDICT V-SW01-01: code-note

Lead searched: X44-0027-09.

Found by: the similar run for X44-0027-09 (core2_vpmu_do_wrmsr, rank 2); the finder of X44-0027 named the Intel mask in passing but recorded no lead.

Code. For a PV vCPU, Intel's core2_vpmu_do_wrmsr() refuses an event select only for bits in ARCH_CTRL_MASK, that is bits 63:32, 21 and 19 (vpmu_intel.c:73, 612-613), and FIXED_CTR_CTRL only for bits in fixed_ctrl_mask, which covers the bits above the fixed counters and the AnyThread bits (vpmu_intel.c:937-941, 581-582). The OS enable (bit 17 of an event select, bit 0 of each FIXED_CTR_CTRL field) therefore reaches the hardware (vpmu_intel.c:669-670). The shared-page path that XENPMU_flush uses checks the same masks (core2_vpmu_verify(), vpmu_intel.c:362, 378). AMD's amd_vpmu_do_wrmsr() adjusts an event select only for SVM vCPUs (GuestOnly, vpmu_amd.c:355-359) and otherwise checks only CTRL_RSVD_MASK (vpmu_amd.c:77-79, 350-352); amd_vpmu_load() with from_guest checks the same (vpmu_amd.c:236). For a VMX vCPU the OS bit is harmless, because Xen loads MSR_CORE_PERF_GLOBAL_CTRL with 0 on VM exit (vpmu_intel.c:445). A 64-bit PV guest runs its kernel and its user space in ring 3 (TF_kernel_mode is a software flag), so ring 0 is only Xen.

Reach. vpmu=1 on the Xen command line (off by default; Qubes doesn't set it, vpmu.c:35-36) and a PV domain that calls XENPMU_init (XSM_HOOK) and then writes the PMU MSRs (pv/emul-priv-op.c:1194-1213) or the shared page. Qubes' stub domains are PV64.

Effect. While the guest's counters are loaded, they count events of Xen's ring-0 execution: hypercalls, exception handling, interrupts and softirqs, including work done for other domains. This is the same effect as X44-0027-09 by a different route (privilege-level bits for PV instead of HostOnly for SVM). It is a code-note for the same reason: only dom0's administrator can turn the vPMU on, and the vPMU isn't security supported (SUPPORT.md, XSA-163).

Other trees. Same masks in r43 (vpmu_intel.c:72, 361, 377, 615; vpmu_amd.c:233, 348) and in dev-qubes 119f9b8f47 (vpmu_intel.c:73, 378, 612; vpmu_amd.c:355).

Duplicates. No lead or variant in R/XF*, R/XV-* names this; X44-0028-04 (core2_vpmu_verify skips the IPC/ARCH event filters) is a different check in the same function.

## LEAD V-SW01-02 | xen/arch/x86/hvm/hvm.c:4702 | HVMOP_altp2m_vcpu_enable_notify and disable_notify on a sibling vCPU pause it through vmx_vmcs_enter() without hypercall_deadlock_mutex, so two vCPUs naming each other spin forever
VERDICT V-SW01-02: code-note

Lead searched: X44-0027-10.

Found by: the callers run that I added to the two pause queries for X44-0027-10 (xenidx.py callers r44:vcpu_pause and r44:vmx_vmcs_enter), after the queries ranked vcpu_pause(), vcpu_pause_nosync() and domain_pause_except_self() first.

Code. HVMOP_altp2m_vcpu_enable_notify takes a vcpu_id from the caller and runs altp2m_vcpu_enable_ve() on d->vcpu[vcpu_id] (hvm.c:4683-4703); disable_notify does the same with altp2m_vcpu_disable_ve() (hvm.c:4706-4725). Both end in altp2m_vcpu_update_vmfunc_ve(), that is vmx_vcpu_update_vmfunc_ve() (altp2m.c:97, 119; vmx.c:2472-2483), which calls vmx_vmcs_enter(v). For v != current, vmx_vmcs_try_enter() calls vcpu_pause(v) (vmcs.c:861-866), which spins in vcpu_sleep_sync() until v stops running. Nothing takes d->hypercall_deadlock_mutex first, unlike map_guest_area() (domain.c:1896-1905) and domain_pause_except_self() (domain.c:1748-1753). If two vCPUs of one domain each call enable_notify (or disable_notify) for the other, both raise the other's pause count and both wait forever for the other to stop, the same deadlock as X44-0027-10.

Reach. Xen booted with altp2m on an Intel CPU with VMFUNC and #VE (cpu_has_vmx_virt_exceptions, hvm.c:4694), the toolstack setting HVM_PARAM_ALTP2M to limited or mixed, altp2m active for the domain (hvm.c:4611-4617), and at least two vCPUs. In limited and mixed mode the guest itself may call enable_notify (XSM_TARGET, xsm/dummy.h:569-576), and in mixed mode also disable_notify. Qubes sets none of this (the altp2m reach note under X43-0020-02, XV-029).

Effect. Two physical CPUs spin in Xen with no softirq processing, so RCU and anything else that needs those CPUs stalls: a host hang caused by a guest. It is a code-note because only dom0's administrator can enable altp2m, the same reasoning as X44-0027-10.

Other trees. Same in r43 (hvm.c:4732-4734, vmx.c:2397, vmcs.c:864) and dev-qubes 119f9b8f47 (hvm.c:4715-4717, vmcs.c:866).

Duplicates. X44-0038-04 and V-015-03 cover the same two cases for a different defect (d->vcpu[] indexed without domain_vcpu(), and the wrong union member on disable); no lead or variant names the pause.

## LEAD V-SW01-03 | xen/drivers/vpci/vpci.c:500 | vpci_read() and vpci_write() look up dom_xen's PCI device list holding only the hardware domain's pci_lock, while pci_remove_device() unlinks and frees a dom_xen device under dom_xen's pci_lock
VERDICT V-SW01-03: code-note

Lead searched: X44-0160-03.

Found by: the similar run for X44-0160-03 (translate_virtual_device, rank 5, next to vpci_read and vpci_write) and the walk of every pci_get_pdev() caller; the finder of X44-0160 called this lookup safe "only because dom_xen->pdev_list is mutated only during __init", which the code below contradicts.

Code. For the hardware domain, vpci_read() and vpci_write() take d->pci_lock (read at vpci.c:495, write at 619) and, when the device isn't the hardware domain's, call pci_get_pdev(dom_xen, sbdf) (500, 624), which walks dom_xen->pdev_list (pci.c:573). The comment says "If this is hwdom and the device is assigned to DomXEN, acquiring hwdom's pci_lock is sufficient" (vpci.c:492-493, 613-614). But dom_xen's list also changes at run time: pci_remove_device() (PHYSDEVOP_pci_device_remove, xsm_resource_unplug_pci XSM_PRIV, pci.c:840) unlinks a device from pdev->domain->pdev_list under pdev->domain->pci_lock, which for a hidden or read-only device (pci_hide_device() and pci_ro_device() give it to dom_xen, pci.c:469-524: PCI serial ports, the EHCI and xHCI debug ports) is dom_xen's lock, and then frees it (pci.c:875-885). Neither side takes the other's lock, so one dom0 vCPU's config-space access can walk the list while another dom0 vCPU removes and frees a hidden device.

Reach. Only a PVH hardware domain uses vPCI (X86_EMU_VPCI, has_vpci()), and both sides are dom0's own operations. Qubes runs a PV dom0, so the path isn't used there.

Effect. A list walk over a device being unlinked and freed: a use-after-free in Xen that only dom0 can cause, a code-note.

Other trees. Same in r43 (vpci.c:458, 576; pci.c:887-890) and dev-qubes 119f9b8f47 (vpci.c:500, 624; pci.c:877-880).

Duplicates. No lead or variant names this lookup; X44-0160-02 (pci_check_disable_device) and X44-0310-03 (vpci_process_pending) are other use-after-free races with pci_remove_device().

## LEAD V-SW01-04 | xen/common/memory.c:1641 | XENMEM_maximum_ram_page returns the host's max_page to every guest without an XSM check (raised by the finder of X44-0162-02, never judged)
VERDICT V-SW01-04: refuted

Lead searched: X44-0162-02.

Found by: the second query for X44-0162-02 (do_memory_op, rank 7), following the finder's note that XENMEM_maximum_ram_page "also returns host max_page without XSM check".

Code. do_memory_op() returns max_page for XENMEM_maximum_ram_page with no check (memory.c:1641-1646), and hvm_memory_op() filters only XENMEM_machphys_mapping for HVM and PVH guests (hvm/hypercall.c:22-38), so every qube can read it.

Why refuted. This is the documented public interface, not a missing check: xen/include/public/memory.h:127-132 says it "Returns the maximum machine frame number of mapped RAM in this system. This command always succeeds". It returns one coarse number about the host, the amount of RAM, and nothing about devices, other domains or specific physical ranges, unlike the RMRR, IVMD and SBDF data of X44-0159-02 and X44-0162-02 or the M2P MFNs of X44-0007-01 and X44-0129-01. No confidentiality, integrity or isolation break follows from it under the Qubes threat model.

Other trees. Same in r43 and dev-qubes (interface unchanged).
