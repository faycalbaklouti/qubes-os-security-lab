# XV-007B: second review of the leads of lanes XF44-0058 to XF44-0067

Source review of r44 (Xen 4.22.0 with Qubes patches, /srv/lanes/xenwave/trees/r44), compared with r43 and with dev-qubes 119f9b8f47 (/srv/qubes-lab/repos/xen). No tests and no test code. Line numbers are r44 unless stated. XV-007's lane dir was not opened.

VERDICT X44-0058-01: code-note
VERDICT X44-0058-02: code-note
VERDICT X44-0059-01: needs-lab
VERDICT X44-0060-01: duplicate X44-0035-01
VERDICT X44-0060-02: code-note
VERDICT X44-0061-01: duplicate X44-0035-01
VERDICT X44-0061-02: code-note
VERDICT X44-0062-01: code-note
VERDICT X44-0062-02: code-note
VERDICT X44-0062-03: code-note
VERDICT X44-0062-04: code-note
VERDICT X44-0062-05: code-note
VERDICT X44-0062-06: code-note
VERDICT X44-0062-07: code-note
VERDICT X44-0063-01: duplicate X44-0062-05
VERDICT X44-0063-02: duplicate X44-0062-02
VERDICT X44-0063-03: code-note
VERDICT X44-0063-04: code-note
VERDICT X44-0063-05: code-note
VERDICT X44-0063-06: code-note
VERDICT X44-0063-07: code-note
VERDICT X44-0063-08: code-note
VERDICT X44-0063-09: code-note
VERDICT X44-0063-10: code-note
VERDICT X44-0063-11: code-note
VERDICT X44-0063-12: refuted
VERDICT X44-0063-13: code-note
VERDICT X44-0064-01: needs-lab
VERDICT X44-0064-02: needs-lab
VERDICT X44-0064-03: code-note
VERDICT X44-0064-04: duplicate X44-0050-02
VERDICT X44-0064-05: needs-lab
VERDICT X44-0064-06: duplicate X44-0034-02
VERDICT X44-0064-07: code-note
VERDICT X44-0065-01: code-note
VERDICT X44-0066-01: duplicate X44-0020-01
VERDICT X44-0067-01: code-note
VERDICT X44-0067-02: code-note

### X44-0058-01 | xen/arch/x86/hvm/vmx/vmx.c:121 | the per-CPU PI blocking list can get the same vCPU twice
- Verdict: code-note
- Code: vmx_vcpu_block() (vmx.c:101-133) links v->arch.hvm.vmx.pi_blocking.list into the per-CPU list. The cmpxchg at :111 detects that the vCPU is already on a list, but only ASSERT(old_lock == NULL) at :119 acts on it, and that is compiled out in release builds, so list_add_tail at :121 runs anyway. Only vmx_pi_do_resume() from vmx_vmenter_helper() (:4944-4945) takes the vCPU off the list again.
- Defect: do_poll() (common/sched/core.c:1449-1521) calls arch_vcpu_block() at :1468 and then can leave through its out path (:1516-1520) without descheduling: when an event is pending (:1487), a polled port is pending (:1496-1501), or the copy of the port array faults (:1493, -EFAULT; guest_handle_okay() at :1461 doesn't check HVM handles). vcpu_block() (:1421-1441) does the same when local_events_need_delivery() is true. In a multicall (multicall.c:54-110; hypercall-defs.c:245 and :267 give hvm64 both multicall and sched_op), the next entry runs without a VM entry in between. The only check between entries is hypercall_preempt_check() (multicall.c:56, sched.h:954-957: pending softirq or local_events_need_delivery()), and the -EFAULT path sets neither. So a second SCHEDOP_poll calls vmx_vcpu_block() again and links the node a second time. If the node is the tail, it ends up pointing to itself; otherwise the entries after it drop out of forward traversal.
- Effect: the per-CPU list is corrupted. The next traversal by pi_wakeup_interrupt() or vmx_pi_desc_fixup(), or the list_del() at :187, can loop forever or follow a poisoned pointer. That would hang or crash Xen, for the whole host.
- Reach: the hook is set only by vmx_pi_hooks_assign() (vmx.c:315-349). It returns at :319 unless iommu_intpost is set (drivers/passthrough/x86/iommu.c:58, default false, set only by the iommu=intpost option), and VT-d calls it only when a PCI device is assigned to an HVM domain (vtd/iommu.c:2765-2766). The Qubes Xen command line (qubes-anaconda qubesos.conf:56) has no iommu option, and no Qubes repository sets intpost. Under Qubes defaults the hook is never installed, and arch_vcpu_block() (hvm.h:815-819) does nothing. With iommu=intpost set in dom0, an HVM driver domain with a passed-through device (sys-net, sys-usb) could reach it. That is a dom0 choice of a non-default option, so it is a code-note, not needs-lab.
- Newer code: the same in dev-qubes 119f9b8f47 (vmx.c:95-270 and do_poll identical) and in r43. No XSA in xsa-history.tsv touches this code.

### X44-0058-02 | xen/arch/x86/hvm/vmx/vmx.c:184 | unblock can unlink a vCPU that CPU offlining has moved to another CPU's list
- Verdict: code-note
- Code: vmx_pi_unblock_vcpu() (vmx.c:156-192) reads the lock pointer at :169, takes that lock at :178, and at :184-189 unlinks the entry if the pointer is still non-NULL. ASSERT() at :186 checks that it is still the same lock, but release builds don't compile it in.
- Defect: vmx_pi_desc_fixup() (:201-269) runs from the CPU_DEAD/CPU_UP_CANCELED notifier. It takes the dead CPU's lock and the new CPU's lock, moves the entry to the new CPU's list, and sets pi_blocking.lock = new_lock (:258-260). If that happens between :169 and :178, the unblock path holds only the old CPU's lock, sees a non-NULL pointer, and list_del()s an entry that now sits on the new CPU's list without holding the new CPU's lock. A concurrent vmx_vcpu_block() or pi_wakeup_interrupt() on the new CPU's list can then corrupt that list. The comment at :180-183 handles only removal (NULL), not a move.
- Effect: the per-CPU list is corrupted, so Xen could hang or crash later. The window is a few instructions wide.
- Reach: vmx_pi_desc_fixup() returns at :209 without iommu_intpost, and vmx_pi_do_resume() runs only when the PI hooks are installed (:4944), which also needs iommu_intpost (X44-0058-01). It also needs dom0 to take a physical CPU offline while a vCPU blocked on that CPU resumes elsewhere. During S3 the domains are paused first, so only an explicit dom0 CPU offline (sysctl CPU hotplug) opens the window. That is dom0 plus a non-default option, so it is a code-note.
- Newer code: the same in dev-qubes and r43.

### X44-0059-01 | xen/arch/x86/hvm/vmx/vmx.c:1641 | hap_update_paging_modes() pre-fetches a different GFN from the one vmx_load_pdptrs() then looks up
- Verdict: needs-lab
- Code: hap_update_paging_modes() (mm/hap/hap.c:780-812) computes cr3_gfn from the full 64-bit guest_cr[3] (:783) and calls get_gfn() at :790 before paging_lock() at :791. The comment at :786-789 says this keeps the p2m work for the CR3 page out from under the paging lock, because vmx_load_pdptrs() will use that GFN. vmx_load_pdptrs() (vmx.c:1639-1683) instead truncates CR3 to uint32_t at :1641 and calls get_page_from_gfn(..., P2M_ALLOC) at :1650 on the low 32 bits. It runs under the paging lock: hap_update_cr3() at :807 -> hvm_update_guest_cr3() -> vmx_update_guest_cr(v, 3).
- Defect: in PAE mode, CR3 bits 63:32 are ignored by the CPU (SDM table 4-7), so the truncation at :1641 is right, but the pre-fetch at hap.c:783 is not truncated the same way. The two GFNs differ when guest_cr[3] has bits above 31 set while the vCPU is in PAE paging without long mode. A guest can get there: CR3 is set above 4 GiB in long mode (hvm_set_cr3() only refuses bits above maxphysaddr, hvm.c:2413), long mode is left by clearing CR0.PG, and PAE paging is turned on again without a CR3 write. With unrestricted guest, each exit copies the 64-bit GUEST_CR3 into guest_cr[3] (vmx.c:4204-4206), and hvm_mov_to_cr() takes the full 64-bit register (hvm.c:2180) for an intercepted write.
- Effect: the pre-fetch then doesn't cover the page that vmx_load_pdptrs() looks up. If that page is an unpopulated populate-on-demand entry, ept_get_entry() calls p2m_pod_demand_populate(), which takes pod_lock (p2m-pod.c:1174, order 48) while this CPU holds paging_lock (order 64). _check_lock_level() (mm-locks.h:61-69) then prints "mm locking order violation: 64 > 48" and calls BUG(), in release builds too. That stops Xen and the whole host. Without PoD, the lookup finds a RAM page or crashes only the guest (:1651-1660), so the effect stays in the guest.
- Reach: any HVM or PVH guest kernel on Intel with EPT controls CR0, CR3, CR4 and EFER. PoD is on when libxl builds a non-PV domain with target memory below max (libxl_create.c:1226). Qubes builds it that way when maxmem is non-zero and memory hotplug isn't used (qubes-core-admin templates/libvirt/xen.xml:10-19): an HVM qube without PCI devices that announces qrexec and meminfo-writer (qubesvm.py:2397-2429, is_memory_balancing_possible()), or a PVH qube whose kernel doesn't advertise memory hotplug (qubesvm.py:2472-2497). Default PVH AppVMs with a dom0 kernel that supports hotplug, and sys-net/sys-usb (PCI, so no balancing), don't use PoD.
- What a test should observe: in a PoD HVM qube on Intel, a kernel module leaves long mode with CR3 above 4 GiB, keeping CR3, and turns PAE paging on, with CR3's low 32 bits naming a page the guest never touched. On the Xen console, either "mm locking order violation: 64 > 48" followed by a BUG at mm-locks.h:68 (host down), or a clean PAE switch (then something not seen here prevents it). The same test without PoD should show no Xen message.
- Newer code: the same in dev-qubes 119f9b8f47 (vmx.c:1639-1651, hap.c:780-792) and in r43 (vmx.c:1598, hap.c:772). No XSA in xsa-history.tsv covers it.
- Earlier reports: lane XF44-0117-R (started after XF44-0059) reports the same defect from the hap.c side as X44-0117R-01 (hap.c:783). It has no verifier verdict yet. One test covers both, so they should be one item.


### X44-0060-01 | xen/arch/x86/hvm/vmx/vmx.c:3209 | a zero instruction length from XEN_DMOP_inject_event reaches the BUG_ON in get_instruction_length()
- Verdict: duplicate X44-0035-01
- Code: inject_event() (hvm/dm.c:302-323) checks only the vCPU id and the busy flag, then stores the device model's type, insn_len, error_code and cr2 unchanged. hvm_do_resume() (hvm.c:540-548) passes them to hvm_inject_event() (hvm.c:1767-1805), whose checks are ASSERT()s, and vmx_inject_event() writes insn_len into VM_ENTRY_INSTRUCTION_LEN for every type >= X86_ET_SW_INT (vmx.c:2127-2128).
- Defect: with type 4, 5 or 6 and insn_len 0, a CPU that allows zero-length injection (IA32_VMX_MISC bit 30) enters the guest. If the vCPU runs 32-bit protected mode and the IDT entry for that vector is a task gate, delivery exits with EXIT_REASON_TASK_SWITCH, source 3 and an IDT-vectoring type above 3. The exit handler (vmx.c:4554-4562) then calls get_instruction_length(), and the exit length holds the injected 0 (Xen states this copy itself at vvmx.c:2406-2413). BUG_ON((len < 1) || ...) at vmx.c:3209 is active in release builds. On a CPU without bit 30 the VM entry fails and vmx_vmentry_failure() (vmcs.c:1836-1849) crashes only the guest.
- Reach: the device-model stub domain of an HVM qube; dm_op() allows it through xsm_dm_op(XSM_DM_PRIV) because its target is the HVM domain (dummy policy, no XSM in the build). The guest mode and the IDT are guest state, so this needs the guest and its stub domain together, for example a guest that first takes over its own QEMU.
- Effect: Xen stops (host down) on CPUs with bit 30; guest crash on others.
- Newer code: identical in dev-qubes 119f9b8f47 (dm.c:302-323, vmx.c:3204-3210, :4539-4557) and in r43 (vmx.c:3087).
- Earlier reports: the same chain is X44-0035-01 (lane XF44-0035, verified needs-lab by XV-004 VERIFY.md:151-154, with the test description) and X43-0017-01 for r43 (XV-028: duplicate X44-0035-01); the missing DMOP validation itself is EXP-U19-05 in the tracker (proof xenproject__xen__hvm-s3-vioapic-dmop-hardening), whose patch does not check insn_len. My own reading agrees with needs-lab for X44-0035-01. No new lab item.

### X44-0060-02 | xen/arch/x86/hvm/vmx/vmx.c:3255 | vmx_invlpg() can send INVVPID with VPID 0
- Verdict: code-note
- Code: vmx_invlpg() (vmx.c:3253-3257) tests only the host capability cpu_has_vmx_vpid, then vpid_sync_vcpu_gva() (vmx.h:455-477) issues INVVPID of type individual-address (or single-context) with v->arch.hvm.n1asid.asid. __invvpid() (vmx.h:425-445) turns any VMfail into BUG().
- Defect: both INVVPID types fail for VPID 0 (SDM INVVPID pseudo-code), and nothing checks for 0. n1asid.asid is 0 in two cases: hvm_asid_handle_vmenter() sets 0 when ASIDs are disabled (asid.c:111-112, 137-139), and with VPID present that happens only with the boot option asid=0 (asid.c:17-18, 57); and a vCPU that has not yet passed through vmx_vmenter_helper() still has the zeroed value. In entry.S, vmx_realmode() (:195-198) runs before vmx_vmenter_helper() (:108) only when real-mode emulation is needed, which on current Intel CPUs needs unrestricted_guest=0 (vmcs.c:40-41, 342) or a CPU without unrestricted guest.
- Reach: paging_invlpg() (mm.c:6580-6593; hap_invlpg() returns 1 at hap.c:708-719) -> hvm_invlpg() -> vmx_invlpg(), from emulated INVLPG or INVPCID (hvmemul_tlb_op()) in any HVM or PVH guest. Under Qubes defaults (asid and unrestricted guest on, no such options on the Xen command line) every vCPU gets a non-zero VPID at its first VM entry, and the allocator restarts at 1 (asid.c:119-128), so the line is never reached with 0.
- Effect when reached: BUG() in Xen, host down. It needs dom0's boot options (asid=0 or unrestricted_guest=0) or pre-Westmere hardware, so code-note.
- Newer code: identical in dev-qubes (vmx.c:3253-3257) and r43 (vmx.c:3145-3149).
- Earlier reports: XV-008 verified X44-0069-01 (lane XF44-0069) as a duplicate of this lead and rated it code-note; XV-029 X43-0024-01 is the r43 copy. Same verdict here.

### X44-0061-01 | xen/arch/x86/hvm/vmx/vmx.c:4562 | the task-switch exit calls get_instruction_length() for an injected zero-length software event
- Verdict: duplicate X44-0035-01
- The same chain as X44-0060-01, seen from the caller at vmx.c:4554-4562 instead of the BUG_ON at :3209. One fix covers both (reject or substitute a zero insn_len for software events in inject_event(), or stop the task-switch path from asserting a non-zero length). Same verdict and the same earlier records: X44-0035-01 (XV-004 needs-lab), EXP-U19-05.

### X44-0061-02 | xen/arch/x86/hvm/vmx/vmx.c:4947 | without VPID the VM-entry helper skips the deferred INVEPT
- Verdict: code-note
- Code: vmx_vmenter_helper() (vmx.c:4930-5022) jumps from :4947-4948 (if !cpu_has_vmx_vpid) to out: at :5022, past the HAP block at :4980-5020 that clears this CPU's bit in ept->invalidate and issues INVEPT.
- Defect: EPT invalidation is deferred to that block. ept_sync_domain_prepare() only sets ept->invalidate (p2m-ept.c:1239-1260) and ept_sync_domain_mask() sends an empty IPI (:1262-1266, comment "Invalidation will be done in vmx_vmenter_helper()"). The other INVEPT calls are at CPU bring-up (vmcs.c:784) and in nested INVEPT emulation (vvmx.c:2030). So with EPT on and VPID off, Xen never invalidates EPT-derived translations after a p2m change. VM entries and exits without VPID flush linear and combined mappings but not guest-physical mappings (SDM vol. 3C, operations that invalidate cached mappings), so the CPU may keep using a guest-physical mapping after Xen removed or changed the p2m entry.
- Reach: cpu_has_vmx_vpid is false only with the boot option vpid=0 (vmcs.c:37-38, 340-341), or on a CPU or outer hypervisor that offers EPT without VPID or without INVVPID all-context (vmcs.c:404-409). Intel CPUs with EPT have VPID, and Qubes sets no vpid option (qubes-anaconda qubesos.conf:56), so the branch is not taken under Qubes defaults.
- Effect when reached: after a p2m entry of an HVM or PVH guest is removed or changed (decrease_reservation, grant unmap, type change), a guest vCPU may still reach the old host frame through a cached translation until the cache drops it. That frame may already belong to Xen or another domain, so the effect would cross domains. Because it needs dom0 to set vpid=0 (or Xen to run nested under a hypervisor without VPID), it is a code-note; it is still worth a plain Xen bug report, since vpid=0 is a documented option. The fix is to take the EPT block out of the VPID-only part of the function.
- Newer code: identical in dev-qubes (vmx.c:4944-4945) and r43 (vmx.c:4837-4838).
- Earlier reports: none found in the tracker (grep for cpu_has_vmx_vpid, vpid=0, vmx_invlpg) or in the XV-0* and XF44 lane records (XV-008 and XV-029 mention cpu_has_vmx_vpid only for vmx_invlpg).

## Reach of every vvmx.c lead (X44-0062-*, X44-0063-*)
Every vvmx.c path needs a domain created with nested HVM. nvmx_handle_vmx_insn() raises #UD unless CR4.VMXE is set and nestedhvm_enabled(d) (vvmx.c:2071-2079), and CR4.VMXE is accepted only when the guest's CPUID policy has VMX (hvm.c:1011). nvmx_msr_read_intercept() returns 0 without nested HVM (vvmx.c:2168-2169). The L2 exit handler and the L2 page walk run only for a vCPU in L2 mode. nestedhvm_vcpu_initialise() runs only when nestedhvm_enabled() (hvm.c:1650); nvmx_vcpu_destroy() also runs for other vCPUs (hvm.c:1698) but finds nothing to do on a zeroed vCPU. Qubes disables nested HVM for every non-PV qube: qubes-core-admin templates/libvirt/xen.xml:23-34 turns off vmx and svm in the guest CPU ("disable nested HVM"), libxl defaults nested_hvm to false (libxl_create.c:468), and no Qubes repository sets it. Upstream lists nested HVM as Experimental (SUPPORT.md:860-867, no security support). So a real defect in vvmx.c is a code-note at most: dom0 would have to create the domain with nested HVM. dev-qubes 119f9b8f47 changes vvmx.c in five small hunks (an include, X86_ET_INTR rename, INVVPID type 3, a #PF condition, SEAMCALL/TDCALL exits); none touches the code of these leads unless a verdict says so, and r43 has the same code.

### X44-0062-01 | xen/arch/x86/hvm/vmx/vvmx.c:159 | the L2 VMCS is VMCLEARed on the wrong CPU and freed at vCPU destroy
- Verdict: code-note
- Code: nvmx_vcpu_destroy() (vvmx.c:144-184) switches vmcs_pa back to the L1 VMCS (:155-156), runs __vmpclear(nv_n2vmcx_pa) on the CPU that runs the destroy (:158-163), and frees the page. hvm_vcpu_destroy() calls it (hvm.c:1698) before vmx_vcpu_destroy() (hvm.c:1703), whose vmx_clear_vmcs() IPIs the vCPU's last CPU but now clears the L1 VMCS.
- Defect: a vCPU last descheduled in L2 mode has the L2 VMCS active and current on its last CPU (vmx_ctxt_switch_from() does not clear it). That CPU never VMCLEARs it, and its per-CPU current_vmcs keeps the freed address. VMCLEAR on another CPU does not flush that CPU's VMCS cache, so the freed page can later receive stale VMCS data, and the stale current_vmcs can be loaded again by virtual_vmcs_exit() (vmcs.c:1039-1046).
- Effect: possible writes into a freed and reused page, or a VMPTRLD failure that ends in BUG(). Nested HVM only, so code-note.

### X44-0062-02 | xen/arch/x86/hvm/vmx/vvmx.c:435 | decode_vmx_inst() reads the memory operand with the address size, not the operand size
- Verdict: code-note
- Code: decode_vmx_inst() (vvmx.c:395-469) sets size = 1 << (addr_size + 1), that is 2, 4 or 8 bytes from the address-size field (:431), and copies that many bytes into *poperandS (:448-456) and into decode->len (:459).
- Defect: the address size (mode or 0x67 prefix) is not the operand size. VMXON, VMPTRLD and VMCLEAR take 64-bit operands in every mode, VMWRITE 32 or 64 bits by mode, INVEPT and INVVPID 128-bit descriptors. With a shorter address size the rest of the caller's variable is not written. The VMXON, VMPTRLD and VMCLEAR callers start from 0 (vvmx.c:1537, 1765, 1868), so they only get a wrong value. nvmx_handle_vmwrite()'s `operand` (:1971) and nvmx_handle_invept()'s `eptp` (:2015) are not initialised, so they keep stale Xen stack bytes. For VMWRITE those bytes go into the virtual VMCS (set_vvmcs_safe(), :1985), where L1 can read them back with VMREAD.
- Effect: wrong operands inside L1, and up to 6 bytes of Xen stack copied into L1-readable state. Nested HVM only, so code-note.

### X44-0062-03 | xen/arch/x86/hvm/vmx/vvmx.c:717 | the L2 APIC-access and virtual-APIC pages are not checked and lose their reference at once
- Verdict: code-note
- Code: nvmx_update_apic_access_address() (vvmx.c:705-724) and nvmx_update_virtual_apic_address() (:726-744) look up the L1-chosen GFN with get_page_from_gfn(..., P2M_ALLOC), check the result only with ASSERT(), write page_to_maddr() into the L2 VMCS, and put_page() right away.
- Defect: in release builds a NULL page gives a bogus machine address (the VM entry then fails and L1 is crashed). Nothing checks that the page is ordinary writable RAM of L1: a read-only page, or a grant mapping (get_page_from_gfn() takes a reference on the granting domain's page), is accepted too. The reference is dropped while the CPU keeps using the address. The CPU writes the virtual-APIC page (TPR shadow at offset 0x80) while L2 runs, so after L1 balloons the page out or the grant is unmapped, that write lands in a page L1 no longer owns.
- Effect: CPU writes into a page outside L1's ownership or write rights. Nested HVM only, so code-note.

### X44-0062-04 | xen/arch/x86/hvm/vmx/vvmx.c:652 | L1's secondary and pin-based controls reach the L2 VMCS unmasked
- Verdict: code-note
- Code: nvmx_update_secondary_exec_control() (vvmx.c:641-660) and nvmx_update_pin_control() (:662-674) remove APIC virtualisation, VMCS shadowing and posted interrupts only from Xen's own bits, check L1's value with ASSERT() only, and OR L1's value into the L2 VMCS. L1 is offered only five secondary 1-settings (vvmx.c:2270-2277) and no posted interrupts (:2227-2234). VMCS_LINK_POINTER is in vmcs_gstate_field[] (:879), so L1's raw guest-physical value is copied into the L2 VMCS (load_shadow_guest_state(), :1074).
- Defect: release builds accept control bits Xen does not offer or emulate. With the shadowing bit set by L1, the CPU treats L1's guest-physical link pointer as a host-physical shadow VMCS address (VM-entry check and L2 VMREAD/VMWRITE).
- Effect: undefined L2 behaviour, and hardware accesses to a host address that L1 chose. Nested HVM only, so code-note.

### X44-0062-05 | xen/arch/x86/hvm/vmx/vvmx.c:842 | purging the virtual VMCS leaves VMCS shadowing on with the old link pointer
- Verdict: code-note
- Code: nvmx_purge_vvmcs() (vvmx.c:836-852) unmaps nv_vvmcx, which drops Xen's page reference, and zeroes vmcs_shadow_maddr. Only VMCLEAR of the current VMCS calls nvmx_clear_vmcs_pointer() first (:1888-1893). VMXOFF (:1583-1592) and a VMPTRLD that switches pointer and then fails (:1784-1820) leave SECONDARY_EXEC_ENABLE_VMCS_SHADOWING and VMCS_LINK_POINTER (set at :1170-1178) in the L1 VMCS.
- Defect: L1 keeps running with hardware VMCS shadowing that points at a frame Xen no longer holds. L1's VMREAD and VMWRITE of fields that the bitmaps let through then go to that frame, even after VMXOFF, and even after L1 has given the page back and Xen has reused it.
- Effect: hardware reads and writes of a freed or reused frame. Nested HVM only, so code-note.

VMCS shadowing hardware is needed for X44-0062-05/06 and X44-0063-01 (cpu_has_vmx_vmcs_shadowing).

### X44-0062-06 | xen/arch/x86/hvm/vmx/vvmx.c:1166 | the shadow VMCS is L1's own page, and a failed VMPTRLD of it is a BUG()
- Verdict: code-note
- Code: with VMCS shadowing, nvmx_handle_vmptrld() uses L1's page itself as the shadow VMCS (vmcs_shadow_maddr, vvmx.c:1806-1808; nvmx_set_vmcs_pointer(), :1166-1179). Every get_vvmcs()/set_vvmcs() then runs virtual_vmcs_enter(), which does __vmptrld(vmcs_shadow_maddr) (vmcs.c:1034-1037), and virtual_vmcs_exit() VMCLEARs it again (:1039-1046). __vmptrld() turns VMfail into BUG() (vmx.h:295-307).
- Defect: the revision identifier is checked only once, at VMPTRLD emulation (vvmx.c:1797-1803). The page stays writable L1 RAM, so another L1 vCPU can change its first 4 bytes between two accesses. VMPTRLD then fails with an incorrect revision identifier.
- Effect: BUG() in Xen, host down, from an L1 guest. Nested HVM and VMCS shadowing hardware only, so code-note.

### X44-0062-07 | xen/arch/x86/hvm/vmx/vvmx.c:553 | the I/O bitmap pointer can be NULL when the exec controls are read a second time
- Verdict: code-note
- Code: nvmx_vmresume() (vvmx.c:1651-1679) reads L1's CPU_BASED_VM_EXEC_CONTROL once (:1658) and maps the I/O and MSR bitmaps only if their bits are set then. nvmx_update_exec_control() (:592-638), called on the way into L2, reads the field again (:599) and, if CPU_BASED_ACTIVATE_IO_BITMAP is set now, calls _shadow_io_bitmap() (:546-556), which dereferences nvmx->iobitmap[0] with no NULL check.
- Defect: without VMCS shadowing get_vvmcs() reads the mapped L1 page, and with shadowing it reads L1's page through VMPTRLD (X44-0062-06). Either way another L1 vCPU can set the bit between the two reads.
- Effect: NULL pointer read in Xen (fatal page fault, host down). With the MSR bit, update_msrbitmap() (:558-590) returns early when msrbitmap is NULL and L2 runs with the L1 MSR bitmap from the fork. Nested HVM only, so code-note.

### X44-0063-01 | xen/arch/x86/hvm/vmx/vvmx.c:1588 | VMXOFF and a failed VMPTRLD purge the virtual VMCS but leave shadowing on
- Verdict: duplicate X44-0062-05
- The same defect as X44-0062-05, seen from the VMXOFF call at vvmx.c:1588 and the VMPTRLD purge at :1785. One fix (clear the shadowing state in nvmx_purge_vvmcs()) covers both.

### X44-0063-02 | xen/arch/x86/hvm/vmx/vvmx.c:1971 | VMWRITE stores stale Xen stack bytes
- Verdict: duplicate X44-0062-02
- The consumer side of X44-0062-02: `operand` (vvmx.c:1971) is not initialised, and a 16- or 32-bit address size fills only part of it (decode_vmx_inst(), :431, :448-456). set_vvmcs_safe() then stores the stale bytes (:1985). Same fix as X44-0062-02 (read the architectural operand size) or zero `operand`.

### X44-0063-09 | xen/arch/x86/hvm/vmx/vvmx.c:1845 | VMPTRST and VMREAD write decode.len bytes, and VMPTRST first reads its destination
- Verdict: code-note
- Code: nvmx_handle_vmptrst() (vvmx.c:1836-1859) passes &gpa to decode_vmx_inst(), which reads the destination (:448-456), then writes decode.len bytes. nvmx_handle_vmread() writes decode.len bytes to memory (:1950).
- Defect: decode.len is the address size (X44-0062-02), so a 64-bit VMPTRST with a 32-bit address writes 4 of its 8 bytes, and VMREAD writes the wrong width. The extra read of the VMPTRST destination can fault where hardware would not.
- Effect: wrong results and faults inside L1 only. Nested HVM only, so code-note.

### X44-0063-10 | xen/arch/x86/hvm/vmx/vvmx.c:2030 | INVEPT emulation: partly uninitialised descriptor, no reserved-bit check, all-context INVEPT on the host CPU
- Verdict: code-note
- Code: nvmx_handle_invept() (vvmx.c:2012-2038) reads the descriptor through decode_vmx_inst() into the uninitialised `eptp` (:2015, :2018) and checks neither the descriptor's upper 64 bits nor the size. For the all-context type it runs p2m_flush_nestedp2m() and __invept(INVEPT_ALL_CONTEXT, 0) (:2029-2030).
- Defect: with a short address size, eptp keeps stale stack bits, so np2m_flush_base() may flush the wrong nested p2m or none; that only affects L1's own L2 translations. The all-context INVEPT flushes the local CPU's EPT translations for all domains, which costs other domains refills but cannot break them.
- Effect: wrong flush inside L1, a performance cost for others. Nested HVM only, so code-note.

### X44-0063-03 | xen/arch/x86/hvm/vmx/vvmx.c:2530 | the L2 I/O exit uses iobitmap[] without a NULL check
- Verdict: code-note
- Code: the EXIT_REASON_IO_INSTRUCTION case of nvmx_n2_vmexit_handler() (vvmx.c:2519-2538) reads L1's exec controls again and, if CPU_BASED_ACTIVATE_IO_BITMAP is set, indexes nvmx->iobitmap[port >> 15]. The bitmaps are mapped only by nvmx_vmresume(), from its own read of the same field (:1658-1665).
- Defect: the same root as X44-0062-07. If the bit was clear at VMRESUME, nothing is mapped; another L1 vCPU can set it in the virtual VMCS while L2 runs, and the next L2 I/O exit reads through a NULL pointer. A fix for X44-0062-07 must cover this site too (for example by keeping the controls read at VM entry).
- Effect: fatal page fault in Xen, host down. Nested HVM only, so code-note.

### X44-0063-04 | xen/arch/x86/hvm/vmx/vvmx.c:1986 | VMWRITE truncates the field encoding, and the bitmap check uses the untruncated value
- Verdict: code-note
- Code: nvmx_handle_vmwrite() reads the encoding as u64 (vvmx.c:1984) and passes it to set_vvmcs_safe(), whose encoding parameter is u32 (vvmx.h:147-176). The switch that unmaps a changed I/O or MSR bitmap compares the full 64-bit value (:1990-2001). nvmx_handle_vmread() also passes the 64-bit register to get_vvmcs_safe() (:1942).
- Defect: on hardware, VMREAD and VMWRITE fail for an encoding with bits 63:32 set. Here such an encoding reads or writes the field named by the low 32 bits, and for IO_BITMAP_A/B or MSR_BITMAP the old mapping stays in use.
- Effect: L2 keeps the bitmaps L1 replaced, so L1's own intercepts are wrong. Inside L1 only. Nested HVM only, so code-note.

### X44-0063-05 | xen/arch/x86/hvm/vmx/vvmx.c:1623 | the launched-VMCS list grows without a limit
- Verdict: code-note
- Code: set_vvmcs_launched() (vvmx.c:1617-1631) adds an xzalloc()ed node for every VMCS frame that L1 VMLAUNCHes. Nodes are removed only by VMCLEAR of that frame (clear_vvmcs_launched()) or at vCPU destroy (:165-171). vvmcs_launched() (:1596-1615) walks the whole list on every VMLAUNCH.
- Defect: no limit, and the memory is not charged to the domain. An L1 vCPU that VMLAUNCHes many different frames without VMCLEAR adds one node per frame, up to one per page of its memory, and each VMLAUNCH then walks a list of that length.
- Effect: Xen heap use outside the domain's allocation (tens of MiB per vCPU for a few GiB of memory) and long non-preemptible walks. Nested HVM only, so code-note.

### X44-0063-06 | xen/arch/x86/hvm/vmx/vvmx.c:1573 | VMXON emulation reloads the current VMCS with interrupts on
- Verdict: code-note
- Code: nvmx_handle_vmxon() (vvmx.c:1566-1577) runs __vmpclear(), copy_domain_page() and __vmptrld() on the current VMCS with interrupts enabled, while vmcs_pa and this_cpu(current_vmcs) still name it.
- Defect: the missing vmcs_lock is not a defect; a remote access pauses the vCPU before it touches the VMCS (vmx_vmcs_try_enter(), vmcs.c:844-866). The interrupt window matters only for an interrupt handler that reads the current vCPU's VMCS. The vPMU handler does (hvm_get_segment_register() at vpmu.c:273-275; vmx_vmcs_enter() on current only compares vmcs_pa with current_vmcs, vmcs.c:852-853), and vmread() turns the failure into BUG() (vmx.h:323-337). vmx_vmcs_switch(), used by every nested entry and exit, has the same window (vmcs.c:1011-1032).
- Effect: BUG() in Xen if a PMU interrupt arrives inside the window. It needs nested HVM and vPMU, both off by default (opt_vpmu_enabled, vpmu.c:35), so code-note.

### X44-0063-07 | xen/arch/x86/hvm/vmx/vvmx.c:1751 | a failed launched-list allocation leaves the L2 entry pending
- Verdict: code-note
- Code: nvmx_handle_vmlaunch() (vvmx.c:1717-1758) calls nvmx_vmresume(), which sets nv_vmentry_pending = 1 (:1672), and only then set_vvmcs_launched(). If that allocation fails it returns X86EMUL_UNHANDLEABLE (:1750-1754) without clearing the flag. vmx_vmexit_handler() then only skips update_guest_eip() (vmx.c:4670-4671).
- Defect: the L2 entry still happens, but the VMCS is not on the launched list, so a second VMLAUNCH of it succeeds and a VMRESUME fails.
- Effect: inconsistent emulation inside L1, only when the Xen heap is exhausted. Nested HVM only, so code-note.

### X44-0063-08 | xen/arch/x86/hvm/vmx/vvmx.c:2480 | a failed L2 VM entry crashes L1 instead of being reflected to it
- Verdict: code-note
- Code: vmx_vmexit_handler() passes the full exit reason to nvmx_n2_vmexit_handler() (vmx.c:4306-4309), before its own failed-entry check (:4312-4313). A failed entry has bit 31 set plus a basic reason (33, 34 or 41), so `case VMX_EXIT_REASONS_FAILED_VMENTRY` (vvmx.c:2480, the value 0x80000000 alone) never matches. The default case prints "Unhandled nested vmexit" and crashes the domain (:2760-2763).
- Defect: the case label is dead, and L1 is crashed for an L2 state that L1 chose, where hardware would deliver a VM-entry-failure exit to L1.
- Effect: L1 crashes itself, nothing beyond. Nested HVM only, so code-note.

### X44-0063-11 | xen/arch/x86/hvm/vmx/vvmx.c:2738 | L2 LMSW clears CR0 bits above bit 3, and L2 RDTSC adds TSC_OFFSET unconditionally
- Verdict: code-note
- Code: for LMSW (vvmx.c:2723-2740) the new virtual GUEST_CR0 is (guest_cr0 & cr0_gh_mask) | (val & ~cr0_gh_mask), where val holds only PE, MP, EM and TS. For RDTSC/RDTSCP (:2578-2590) Xen returns hvm_get_guest_tsc() + TSC_OFFSET.
- Defect: every CR0 bit above bit 3 that L1 does not own (PG, WP, NE and so on) is cleared in the virtual VMCS, and PE can be cleared, which LMSW cannot do. The CLTS case (:2716-2718) keeps the other bits. The next VM entry loads the value (hvm_set_cr0(get_vvmcs(v, GUEST_CR0)) at :1098). The RDTSC case adds TSC_OFFSET even when L1 did not enable CPU_BASED_USE_TSC_OFFSETING, which nvmx_get_tsc_offset() (:854-862) checks.
- Effect: wrong L2 CR0 and TSC values, inside L1 only. Nested HVM only, so code-note.

### X44-0063-12 | xen/arch/x86/hvm/vmx/vvmx.c:2214 | L1 sees host bits of VMX_BASIC[63:32] and VMX_MISC
- Verdict: refuted
- Code: nvmx_msr_read_intercept() returns the host's upper 32 bits of VMX_BASIC with the L1 revision id (vvmx.c:2209-2224), and VMX_MISC without CR3 targets and activity states (:2321-2324).
- Why refuted: these are CPU capability values, not data of Xen or another domain, so nothing leaks across a boundary, and L1 needs the VMCS size and memory type from VMX_BASIC. VMWRITE to read-only fields (VMX_MISC bit 29) matches the hardware when the shadow path is used (set_vvmcs_real_safe(), :356-360), and the plain path accepts every write anyway (:343-354). A few advertised features are not emulated (for example dual-monitor SMM, VMX_BASIC bit 49); that is an L1-internal emulation gap of nested HVM, which Qubes does not enable.

### X44-0063-13 | xen/arch/x86/hvm/vmx/vvmx.c:2355 | the L1 p2m walk from emulation uses an unrelated exit qualification and stores it
- Verdict: code-note
- Code: nvmx_hap_walk_L1_p2m() (vvmx.c:2340-2381) starts from the current EXIT_QUALIFICATION and, on a violation or misconfiguration, stores the computed reason and qualification in nvmx->ept (:2363-2368). It is called for real L2 EPT exits (nested_hap.c:163) and also from paging_gva_to_gfn() during emulation (p2m.c:1662), where EXIT_QUALIFICATION belongs to whatever exit is being handled. sync_vvmcs_ro() puts the stored values into L1's exit fields for every reflected EPT violation (:1287-1291).
- Defect: a reflected EPT violation whose L1 walk succeeded but whose L0 walk asked for injection (nested_hap.c:176-180) does not refresh nvmx->ept, so L1 can receive values left by an earlier walk, including one from the emulation path.
- Effect: wrong exit information given to L1, inside L1 only. Nested HVM only, so code-note.

### X44-0064-01 | xen/arch/x86/hvm/vpic.c:337 | the poll read clears a shared bitfield byte without irq_lock
- Verdict: needs-lab
- Code: vpic_intercept_pic_io() (vpic.c:347-367) calls vpic_ioport_read() without the vPIC lock. vpic_ioport_read() (:333-345) tests vpic->poll and stores poll = 0, then calls vpic_intack(), which takes the lock (:158-182). poll is a 1-bit field in the same byte as readsel_isr, auto_eoi, rotate_on_auto_eoi, special_fully_nested_mode, special_mask_mode and is_master (public/arch-x86/hvm/save.h:314-333).
- Defect: the unlocked store is a read-modify-write of that whole byte. It can undo a concurrent locked write from another vCPU of the same guest, for example OCW3 setting special_mask_mode (vpic.c:238-241), after that writer has already recomputed int_output under the lock (vpic_update_int_output() at the end of vpic_ioport_write(), :325). vpic_intack() trusts int_output: if it is set, it requires vpic_get_highest_priority_irq() to find an IRQ, with BUG_ON(irq < 0) at :168 and :175, active in release builds. Example state, all set by the guest: IRQ0 in service and masked, IRQ3 pending and unmasked. With special mask mode on, IRQ3 is deliverable and int_output becomes 1; with special mask mode reverted to off by the stale byte, no IRQ is deliverable while int_output stays 1. The racing reader then calls vpic_intack() itself.
- Reach: any HVM guest with the emulated PIC and at least two vCPUs (Qubes HVM qubes such as sys-net and sys-usb have the vPIC; PVH guests have no vPIC, has_vpic()). Port I/O to 0x20/0x21/0xa0/0xa1 is handled inside Xen.
- Effect: BUG() in Xen, host down. The window is a few instructions wide, and the guest can retry it without limit.
- What a test should observe: in a 2-vCPU HVM test domain, vCPU A loops on OCW3 writes that toggle special mask mode while vCPU B loops on poll-mode reads, with the IRQ state above. On the Xen console: "Xen BUG at vpic.c:168" (or :175 on the slave). Control: the same loops with the poll store done under the lock show no message.
- Newer code: the same functions in dev-qubes 119f9b8f47 (only an #include differs in vpic.c) and in r43.
- Earlier reports: none found in the tracker or the verifier lanes.

### X44-0064-02 | xen/arch/x86/hvm/vpic.c:491 | the S3 reset rewrites the vPIC without irq_lock while locked updates can run
- Verdict: needs-lab
- Code: hvm_s3_suspend() (hvm.c:4040-4080) pauses the domain and calls vpic_reset(), which clears both vPICs with memset() and then sets is_master and elcr of the master (vpic.c:482-498), without the irq_lock that every other vPIC update holds. In the 4.22 release build (GCC 13.3, EXP-U67 builds/xen-stable-4.22-release/xen-syms, objdump observation) this is `movq $0x0,0x2d8(%rdi)` followed by `mov %ax,0x2dd(%rdi)` (0x440: is_master and elcr); the 4.19.6 release build has the same two stores.
- Defect: domain_pause() does not stop vPIC updates that come from other pCPUs under irq_lock: ISA IRQ assertions from the vRTC timers, passed-through INTx, the event-channel callback IRQ, and the device model's XEN_DMOP_set_isa_irq_level. Two results are possible. (1) An update that computed int_output = 1 from the old state and stores it after the memset leaves int_output set with IRR cleared; the next vpic_intack() then fails BUG_ON(irq < 0) (vpic.c:168), for example when the resumed guest enables ExtINT delivery before it reprograms the PIC. (2) An update that reads the master between the two stores sees is_master == 0 and takes the slave branch of vpic_update_int_output(), `(--vpic)->irr |= 1 << 2` (:121-125). For the master that is the 8 bytes before vpic[0], which is the d->arch.hvm.irq pointer (asm/hvm/domain.h:71-72), and the function then recurses on that memory.
- Reach: HVM_PARAM_ACPI_S_STATE is refused to the guest itself (hvm.c:4176-4181) and set by the device model, the stub domain (hvm.c:4273-4278), for example when the guest enters S3 through the emulated ACPI. The stub domain is a guest-supplied source under the brief.
- Effect: BUG() in Xen, or a corrupted d->arch.hvm.irq pointer that Xen later dereferences; either way it crosses into Xen. Both windows are narrow (case 2 is a single store), so only a test can show whether they are hit.
- What a test should observe: an HVM test domain whose device model repeats S3 suspend and resume while ISA IRQs are asserted from another pCPU (vRTC alarm interrupts, or a second device-model vCPU issuing XEN_DMOP_set_isa_irq_level). After each resume, the guest enables ExtINT delivery before it touches the PIC. Look for "Xen BUG at vpic.c:168", or a fault in the hvm_irq code after a resume; a control run with vpic_reset() under irq_lock should show neither.
- Newer code: vpic_reset(), vpic_intack() and vpic_update_int_output() are the same in dev-qubes and r43.
- Earlier reports: XV-006 VARIANTS.md V-006-01 (the same spot, found from vioapic_reset) rated it code-note, reasoning that the vPIC holds no pointers and a torn reset only leaves wrong vPIC registers. That misses the release-build BUG_ON in vpic_intack() and the is_master window, so I rate it needs-lab; V-006-01 and X44-0064-02 are one item.

### X44-0064-03 | xen/arch/x86/hvm/vpt.c:80 | pt_irq_vector() indexes vpic[] with a GSI of 20-23
- Verdict: code-note
- Code: for an interrupt acknowledged from the PIC, pt_irq_vector() (vpt.c:68-95) returns vpic[isa_irq >> 3].irq_base + (isa_irq & 7). is_pt_irq() (:431-445) calls it for every timer with pending_intr_nr and irq_issued, whatever its source, and pt_intr_post() (:447-474) runs it on every non-vector interrupt injection. A vHPET timer in non-legacy mode is PTSRC_ioapic with pt->irq set to its route, 20-23 (hpet.c:287-292).
- Defect: isa_irq >> 3 is 2 for those timers, one past vpic[1]. vpic[2] overlaps the next field of struct hvm_domain, the d->arch.hvm.vioapic pointer (asm/hvm/domain.h:72-73), so irq_base reads byte 3 of that pointer. The result is only compared with the injected vector.
- Effect: a PIC interrupt can be credited to the wrong timer of the same guest. The read stays inside struct hvm_domain and writes nothing; at most a guest could learn a few bits of that Xen heap pointer by trying PIC vectors. The effect stays in the guest, so code-note.
- Newer code: the same in dev-qubes and r43.
- Earlier reports: XV-004 VARIANTS.md:33 points to this lead and adds nothing.

### X44-0064-04 | xen/arch/x86/hvm/vpt.c:628 | irq_lock and the vRTC/vHPET locks are taken in both orders
- Verdict: duplicate X44-0050-02
- My reading of r44: vioapic_write_redirent() takes irq_lock and, for GSI 0, calls vlapic_adjust_i8259_target() before unlocking. When the chosen vCPU changes, that calls pt_adjust_global_vcpu_target() (vlapic.c:1313-1331), which takes the vPIT lock, vrtc.lock and the vhpet write lock (vpt.c:611-637). rtc_update_irq() runs with vrtc.lock held (rtc.c:62-79) and takes irq_lock in hvm_isa_irq_assert()/deassert() (irq.c:204-240). Two vCPUs of one HVM guest can drive both paths, and spinlocks have no timeout, so two pCPUs can wait for each other forever.
- Earlier records: X44-0050-02 (XV-006, needs-lab, the vRTC and vHPET pairs, with a test description) and X44-0034-01 (XV-004, needs-lab, the vHPET pair). My reading agrees with needs-lab. One test covers all three.

### X44-0064-05 | xen/arch/x86/hvm/vpt.c:571 | pt_resume() can put a timer back on tm_list while create_periodic_time() is re-adding it
- Verdict: needs-lab
- Code: create_periodic_time() (vpt.c:489-558) calls destroy_periodic_time(), which takes pt_lock, unlinks the timer, clears on_list and pending_intr_nr, drops the lock, and only then calls kill_timer() (:560-578; the comment says pt_timer_fn() can run until kill_timer() returns). create_periodic_time() then takes the pt_migrate write lock and finally sets on_list = 1 and list_add()s the timer without checking whether it is already linked (:552-556). pt_timer_fn() (:266-279) increments pending_intr_nr under pt_lock. pt_resume() (:639-652) re-adds a timer that has pending_intr_nr set and on_list clear, under pt_lock only. pt_may_unmask_irq() calls it for the vPIT, vRTC and vHPET timers without their device locks (:654-673), for example after a vPIC unmask (vpic.c:329-330) or an RTE unmask.
- Defect: when pt_timer_fn() runs in the gap after destroy_periodic_time() drops pt_lock, pending_intr_nr becomes 1 with on_list 0. A pt_resume() from another vCPU in the gap before create_periodic_time() takes the pt_migrate write lock then links the timer, and create_periodic_time() links it a second time. A second list_add() of the node that is already head->next leaves it pointing to itself (next and prev both the node).
- Reach: any HVM guest with the emulated PIT, vRTC or vHPET and several vCPUs. One vCPU reprograms the timer (PIT, RTC or HPET writes reach create_periodic_time() under the device lock) just as it expires, and another vCPU unmasks an interrupt line, which reaches pt_resume().
- Effect: pt_update_irq() on the timer's vCPU then loops forever in list_for_each_entry_safe() with tm_lock held (vpt.c:324-347). That pCPU never leaves Xen, and other CPUs that need this tm_lock spin too: the host loses CPUs, and the domain cannot be destroyed. The window is narrow and needs timing, so only a test can show whether it is hit.
- What a test should observe: a 3-vCPU HVM test domain: vCPU 0 re-writes PIT channel 0 (or the RTC rate) at the moment the previous period expires, vCPU 1 loops on unmasking IRQ0 in the vPIC IMR, and the timer targets vCPU 2. Failure: vCPU 2 stops, and the 'd' debug key shows its pCPU inside pt_update_irq(); or the watchdog, if enabled, reports a stuck CPU. Control: with create_periodic_time() skipping list_add() when on_list is already set, no hang.
- Newer code: the same in dev-qubes (ad987b59ba only adds the generation counter) and in r43.
- Earlier reports: none found in the tracker or the verifier lanes. The published HPET proof (X44-0034-05, EXP-U4-03) is a different race.

### X44-0064-06 | xen/arch/x86/hvm/vpt.c:364 | pt_update_irq() reads ->source after dropping the lock
- Verdict: duplicate X44-0034-02
- My reading of r44: irq and level are read under pt_vcpu_lock, and earliest_pt->source after the unlock (vpt.c:356-364). hpet_set_timer() rewrites source when the guest toggles legacy routing (hpet.c:287-292), so a race can run the PTSRC_isa branch with a route of 20-23. The helpers stay in bounds: hvm_isa_irq_assert()/deassert() only ASSERT() the range (irq.c:212, 234), but isa_irq.i has 64 bits of storage, hvm_isa_irq_to_gsi() returns 20-23 as a valid GSI, and vpic_irq_positive_edge() picks vpic[!!(irq & 8)], so vpic[0] (vpic.c:515). The effect is a wrong line state inside the guest.
- Earlier record: X44-0034-02 (XV-004, code-note). Same verdict. Debug builds would stop at the ASSERT(); Qubes ships release builds.

### X44-0064-07 | xen/arch/x86/hvm/vpt.c:412 | the level-timer completion in pt_update_irq() matches a re-armed timer by address
- Verdict: code-note
- Code: for a level-triggered PTSRC_ioapic timer, pt_update_irq() drops tm_lock, asserts the line, takes the lock again and looks for earliest_pt on tm_list by pointer only (vpt.c:400-425), then calls pt_irq_fired() and the callback.
- Defect: if another vCPU re-arms the same timer object in the gap (an HPET write calls create_periodic_time() on h->pt[tn]), the address matches the new timer. pt_irq_fired() then unlinks the new one-shot timer and clears its pending count (:281-312), so the armed timer is lost until a pt_resume() re-adds it. The list stays consistent, because the node is on the list when it is unlinked.
- Effect: a lost or late HPET interrupt and a spurious callback, inside the guest only, so code-note.
- Newer code: fixed in dev-qubes 119f9b8f47 by ad987b59ba ("x86/vpt: Validate timer object with generation number", Tu Dinh, reviewed by Jan Beulich, 29 Oct 2026). r43 has the r44 code.

### X44-0065-01 | xen/arch/x86/i387.c:50 | the FXRSTOR fault retry skips the AMD FPU-pointer scrub
- Verdict: code-note
- Code: fpu_fxrstor() (i387.c:39-100) runs the X86_BUG_FPU_PTRS scrub (fnclex, ffree, fildl) once, and only when the saved FSW has no unmasked exception pending (:50-55). If FXRSTOR then faults on a corrupted block, the .fixup code zeroes the block and jumps back to the FXRSTOR instruction only (label 1, :66-79 and :83-96), not to the scrub.
- Defect: when the original block had an exception pending, there was no scrub, and the retry with a zeroed block (FSW 0, so nothing pending) leaves FIP, FDP and FOP as the last x87 user of this pCPU left them, which on these AMD CPUs FXRSTOR does not reload. That is the XSA-52/XSA-172 leak the scrub exists to prevent.
- Reach: fpu_fxrstor() runs only on CPUs without XSAVE (i387.c:179-182, 200); every CPU that Qubes 4.3 supports has XSAVE and takes fpu_xrstor(). X86_BUG_FPU_PTRS is set only for AMD CPUs (amd.c:1111). A block that makes FXRSTOR fault comes only from the toolstack (HVM context load) or from a PV guest's own VCPUOP_initialise (the comment at :57-61); HVM and PVH qubes cannot supply one. So it is a code-note: real, but not reachable under Qubes defaults on supported hardware.
- Effect if reached: the vCPU can read another context's last x87 instruction and data pointers.
- Newer code: i387.c is identical in dev-qubes 119f9b8f47; r43 has the same function.
- Earlier reports: X43-0022-01 is the r43 copy; XV-029 rated it code-note from its own reading. Same verdict here. xrstor() in xstate.c has a similar scrub-once-then-retry shape; see VARIANTS.md.

### X44-0066-01 | xen/arch/x86/include/asm/guest_pt.h:174 | the PAE L3 index is masked with 511 instead of 3
- Verdict: duplicate X44-0020-01
- My reading of r44: the GUEST_PAGING_LEVELS == 3 block sets GUEST_L3_PAGETABLE_ENTRIES to 4 (guest_pt.h:88-90) but defines guest_l3_table_offset(a) as l3_table_offset(a), ((a) >> 30) & 511 (:174). guest_walk_tables() reads ((guest_l3e_t *)top_map)[guest_l3_table_offset(va)] (guest_walk.c:221-225), where top_map is the mapped CR3 frame plus (cr3 & 0xfe0) (hap/guest_walk.c:76-78). Xen's own copies step linear addresses in 64-bit arithmetic: __hvm_copy() does addr += count and hvm_translate_get_page() passes addr unchanged to paging_gva_to_gfn(). So a copy for a 32-bit PAE vCPU that crosses 4 GiB (a hypercall buffer near the top of the address space, for example the SCHEDOP_poll port array of X44-0020-01) walks with an L3 index of 4 or more. With the PDPT at offset 0xfe0, index 4 reads the first 8 bytes of the next machine frame through the directmap (map_domain_page() returns the directmap address for HVM vCPUs).
- Effect: another owner's 8 bytes are used as a PDPTE for the walk, or a fatal page fault in Xen if that frame is not mapped. Reachable by any HVM or PVH guest that runs 32-bit PAE code, under Qubes defaults.
- Earlier record: X44-0020-01 (XV-002, needs-lab) is this defect through compat_poll(), and XV-002's V-002-02 already points to X44-0066-01. XV-002's own note says refusal fallbacks on Gemini completed X44-0020-01, so this reading is the first Claude-family check of it, and I agree with needs-lab. The fix is one line (mask with GUEST_L3_PAGETABLE_ENTRIES - 1, or wrap 32-bit linear addresses); one test covers both IDs.

### X44-0067-01 | xen/arch/x86/include/asm/hvm/hvm.h:736 | altp2m_vcpu_emulate_ve() ignores the hook's result and reports success
- Verdict: code-note
- Code: the wrapper calls hvm_funcs.altp2m_vcpu_emulate_ve through alternative_vcall(), which discards the return value, and returns true (hvm.h:732-740). vmx_vcpu_emulate_ve() returns false when no #VE info page is registered or when the guest has not cleared the previous #VE (semaphore set) (vmx.c:2529-2560). hvm_hap_nested_page_fault() treats true as handled and skips p2m_mem_access_check() (hvm.c:1964-1978).
- Defect: in those two cases the EPT violation is neither turned into a #VE nor passed on to the mem_access check, so the vCPU re-executes and faults again, and a monitor never sees the event.
- Reach: only for a domain whose toolstack enabled altp2m (CONFIG_ALTP2M=y in the build, EXP-U67 .config:43, but no Qubes repository mentions altp2m), and only on CPUs without hardware #VE (!cpu_has_vmx_virt_exceptions, hvm.c:1964). Effect: the guest's own vCPU loops on the fault; Xen returns to the guest each time, so nothing beyond the guest. code-note.
- Newer code: the same wrapper in dev-qubes and r43.

### X44-0067-02 | xen/arch/x86/include/asm/hvm/hvm.h:839 | hvm_pi_update_irte() calls a hook that SVM never sets
- Verdict: code-note
- Code: hvm_pi_update_irte() calls hvm_funcs.pi_update_irte without a NULL check (hvm.h:836-840). Only VMX sets the hook (vmx.c:3150-3156, 3193). The passthrough code calls the wrapper whenever iommu_intpost is set (passthrough/x86/hvm.c:386 on MSI bind, :684 on unbind).
- Defect: iommu_intpost is cleared when interrupt remapping is off or the IOMMU is off (passthrough/iommu.c:584-587, 662), by VT-d (vtd/iommu.c:2691, 2751), and by VMX setup without posted interrupts (vmcs.c:476). On AMD with interrupt remapping on, iommu=intpost stays set, and binding an MSI for a passed-through device then calls through a NULL hook.
- Reach: needs dom0's non-default iommu=intpost boot option on an AMD host (Qubes sets no iommu option, qubes-anaconda qubesos.conf:56), and the bind comes from the toolstack or device model setting up an MSI. Effect: Xen stops, host down. Dom0 configuration only, so code-note.
- Newer code: dev-qubes changes the signature (no vector argument) and calls the unbind side only when gmsi.posted is set (passthrough/x86/hvm.c:391-393, 692-693), but the bind side and the missing NULL check are the same.
