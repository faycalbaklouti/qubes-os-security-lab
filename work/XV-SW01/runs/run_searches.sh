#!/bin/bash
set -u
X=/srv/lanes/xenwave
O=/srv/lanes/XV-SW01/scratch/runs
mkdir -p $O
export XENIDX_THREADS=4
cd $X
: > $O/X44-0027-01.txt
echo "### CMD 1: xenidx.py similar r44:xen/arch/x86/cpu/vpmu.c:vpmu_arch_destroy -k 11" >> $O/X44-0027-01.txt
venv/bin/python xenidx.py similar r44:xen/arch/x86/cpu/vpmu.c:vpmu_arch_destroy -k 11 >> $O/X44-0027-01.txt 2>&1; echo "### EXIT $?" >> $O/X44-0027-01.txt
echo "### CMD 2: xenidx.py query --tree r44 \"send an IPI with on_selected_cpus to the vcpu's last physical cpu to save or flush its state without checking cpu_online\" -k 10" >> $O/X44-0027-01.txt
venv/bin/python xenidx.py query --tree r44 "send an IPI with on_selected_cpus to the vcpu's last physical cpu to save or flush its state without checking cpu_online" -k 10 >> $O/X44-0027-01.txt 2>&1; echo "### EXIT $?" >> $O/X44-0027-01.txt
echo "### CMD 3: xenidx.py query --tree r44 \"destroy a vcpu's hardware context while it is still loaded on the current cpu, saving it on a different cpu\" -k 10" >> $O/X44-0027-01.txt
venv/bin/python xenidx.py query --tree r44 "destroy a vcpu's hardware context while it is still loaded on the current cpu, saving it on a different cpu" -k 10 >> $O/X44-0027-01.txt 2>&1; echo "### EXIT $?" >> $O/X44-0027-01.txt
echo "DONE X44-0027-01"
: > $O/X44-0027-02.txt
echo "### CMD 1: xenidx.py similar r44:xen/arch/x86/cpu/vpmu.c:vpmu_arch_destroy -k 11" >> $O/X44-0027-02.txt
venv/bin/python xenidx.py similar r44:xen/arch/x86/cpu/vpmu.c:vpmu_arch_destroy -k 11 >> $O/X44-0027-02.txt 2>&1; echo "### EXIT $?" >> $O/X44-0027-02.txt
echo "### CMD 2: xenidx.py query --tree r44 \"teardown returns early when the context was never allocated and leaves the initialized flag set so the feature stays enabled\" -k 10" >> $O/X44-0027-02.txt
venv/bin/python xenidx.py query --tree r44 "teardown returns early when the context was never allocated and leaves the initialized flag set so the feature stays enabled" -k 10 >> $O/X44-0027-02.txt 2>&1; echo "### EXIT $?" >> $O/X44-0027-02.txt
echo "### CMD 3: xenidx.py query --tree r44 \"disable a per-vcpu feature after a CPUID policy change while the MSR access path still checks only an initialized flag\" -k 10" >> $O/X44-0027-02.txt
venv/bin/python xenidx.py query --tree r44 "disable a per-vcpu feature after a CPUID policy change while the MSR access path still checks only an initialized flag" -k 10 >> $O/X44-0027-02.txt 2>&1; echo "### EXIT $?" >> $O/X44-0027-02.txt
echo "DONE X44-0027-02"
: > $O/X44-0027-03.txt
echo "### CMD 1: xenidx.py similar r44:xen/arch/x86/cpu/vpmu.c:vpmu_lvtpc_update -k 11" >> $O/X44-0027-03.txt
venv/bin/python xenidx.py similar r44:xen/arch/x86/cpu/vpmu.c:vpmu_lvtpc_update -k 11 >> $O/X44-0027-03.txt 2>&1; echo "### EXIT $?" >> $O/X44-0027-03.txt
echo "### CMD 2: xenidx.py query --tree r44 \"guest write to its virtual local APIC register is copied to the physical local APIC register\" -k 10" >> $O/X44-0027-03.txt
venv/bin/python xenidx.py query --tree r44 "guest write to its virtual local APIC register is copied to the physical local APIC register" -k 10 >> $O/X44-0027-03.txt 2>&1; echo "### EXIT $?" >> $O/X44-0027-03.txt
echo "### CMD 3: xenidx.py query --tree r44 \"guest-controlled value written to a physical CPU register without checking the global mode or that the feature is initialized for this vcpu\" -k 10" >> $O/X44-0027-03.txt
venv/bin/python xenidx.py query --tree r44 "guest-controlled value written to a physical CPU register without checking the global mode or that the feature is initialized for this vcpu" -k 10 >> $O/X44-0027-03.txt 2>&1; echo "### EXIT $?" >> $O/X44-0027-03.txt
echo "DONE X44-0027-03"
: > $O/X44-0027-05.txt
echo "### CMD 1: xenidx.py similar r44:xen/arch/x86/cpu/vpmu.c:pvpmu_init -k 11" >> $O/X44-0027-05.txt
venv/bin/python xenidx.py similar r44:xen/arch/x86/cpu/vpmu.c:pvpmu_init -k 11 >> $O/X44-0027-05.txt 2>&1; echo "### EXIT $?" >> $O/X44-0027-05.txt
echo "### CMD 2: xenidx.py query --tree r44 \"hypercall maps a guest page and stores it in the vcpu, then returns success although the following initialisation failed\" -k 10" >> $O/X44-0027-05.txt
venv/bin/python xenidx.py query --tree r44 "hypercall maps a guest page and stores it in the vcpu, then returns success although the following initialisation failed" -k 10 >> $O/X44-0027-05.txt 2>&1; echo "### EXIT $?" >> $O/X44-0027-05.txt
echo "### CMD 3: xenidx.py query --tree r44 \"error path after get_page_and_type on a guest frame returns 0 without unmapping the page or dropping its reference\" -k 10" >> $O/X44-0027-05.txt
venv/bin/python xenidx.py query --tree r44 "error path after get_page_and_type on a guest frame returns 0 without unmapping the page or dropping its reference" -k 10 >> $O/X44-0027-05.txt 2>&1; echo "### EXIT $?" >> $O/X44-0027-05.txt
echo "DONE X44-0027-05"
: > $O/X44-0027-07.txt
echo "### CMD 1: xenidx.py similar r44:xen/arch/x86/cpu/vpmu.c:vpmu_do_interrupt -k 11" >> $O/X44-0027-07.txt
venv/bin/python xenidx.py similar r44:xen/arch/x86/cpu/vpmu.c:vpmu_do_interrupt -k 11 >> $O/X44-0027-07.txt 2>&1; echo "### EXIT $?" >> $O/X44-0027-07.txt
echo "### CMD 2: xenidx.py query --tree r44 \"interrupt handler writes the state of a different vcpu, chosen by cpu number, without taking that vcpu's lock\" -k 10" >> $O/X44-0027-07.txt
venv/bin/python xenidx.py query --tree r44 "interrupt handler writes the state of a different vcpu, chosen by cpu number, without taking that vcpu's lock" -k 10 >> $O/X44-0027-07.txt 2>&1; echo "### EXIT $?" >> $O/X44-0027-07.txt
echo "### CMD 3: xenidx.py query --tree r44 \"context freed under a spinlock in one path while an interrupt-context path reads and writes it without the lock\" -k 10" >> $O/X44-0027-07.txt
venv/bin/python xenidx.py query --tree r44 "context freed under a spinlock in one path while an interrupt-context path reads and writes it without the lock" -k 10 >> $O/X44-0027-07.txt 2>&1; echo "### EXIT $?" >> $O/X44-0027-07.txt
echo "DONE X44-0027-07"
: > $O/X44-0027-08.txt
echo "### CMD 1: xenidx.py similar r44:xen/arch/x86/cpu/vpmu_amd.c:amd_vpmu_do_wrmsr -k 11" >> $O/X44-0027-08.txt
venv/bin/python xenidx.py similar r44:xen/arch/x86/cpu/vpmu_amd.c:amd_vpmu_do_wrmsr -k 11 >> $O/X44-0027-08.txt 2>&1; echo "### EXIT $?" >> $O/X44-0027-08.txt
echo "### CMD 2: xenidx.py query --tree r44 \"raw rdmsrl or wrmsrl on a guest-selected MSR number without rdmsr_safe and without checking that the CPU family has that MSR\" -k 10" >> $O/X44-0027-08.txt
venv/bin/python xenidx.py query --tree r44 "raw rdmsrl or wrmsrl on a guest-selected MSR number without rdmsr_safe and without checking that the CPU family has that MSR" -k 10 >> $O/X44-0027-08.txt 2>&1; echo "### EXIT $?" >> $O/X44-0027-08.txt
echo "### CMD 3: xenidx.py query --tree r44 \"MSR intercept forwards a whole range of model specific registers to hardware regardless of CPU model\" -k 10" >> $O/X44-0027-08.txt
venv/bin/python xenidx.py query --tree r44 "MSR intercept forwards a whole range of model specific registers to hardware regardless of CPU model" -k 10 >> $O/X44-0027-08.txt 2>&1; echo "### EXIT $?" >> $O/X44-0027-08.txt
echo "DONE X44-0027-08"
: > $O/X44-0027-09.txt
echo "### CMD 1: xenidx.py similar r44:xen/arch/x86/cpu/vpmu_amd.c:amd_vpmu_do_wrmsr -k 11" >> $O/X44-0027-09.txt
venv/bin/python xenidx.py similar r44:xen/arch/x86/cpu/vpmu_amd.c:amd_vpmu_do_wrmsr -k 11 >> $O/X44-0027-09.txt 2>&1; echo "### EXIT $?" >> $O/X44-0027-09.txt
echo "### CMD 2: xenidx.py query --tree r44 \"guest writes a performance counter event select value and only reserved bits are masked, so host-mode counting bits pass through\" -k 10" >> $O/X44-0027-09.txt
venv/bin/python xenidx.py query --tree r44 "guest writes a performance counter event select value and only reserved bits are masked, so host-mode counting bits pass through" -k 10 >> $O/X44-0027-09.txt 2>&1; echo "### EXIT $?" >> $O/X44-0027-09.txt
echo "### CMD 3: xenidx.py query --tree r44 \"guest-controlled control MSR value written to hardware after masking with an incomplete reserved-bit mask\" -k 10" >> $O/X44-0027-09.txt
venv/bin/python xenidx.py query --tree r44 "guest-controlled control MSR value written to hardware after masking with an incomplete reserved-bit mask" -k 10 >> $O/X44-0027-09.txt 2>&1; echo "### EXIT $?" >> $O/X44-0027-09.txt
echo "DONE X44-0027-09"
: > $O/X44-0027-10.txt
echo "### CMD 1: xenidx.py similar r44:xen/arch/x86/cpu/vpmu.c:pvpmu_finish -k 11" >> $O/X44-0027-10.txt
venv/bin/python xenidx.py similar r44:xen/arch/x86/cpu/vpmu.c:pvpmu_finish -k 11 >> $O/X44-0027-10.txt 2>&1; echo "### EXIT $?" >> $O/X44-0027-10.txt
echo "### CMD 2: xenidx.py query --tree r44 \"hypercall pauses another vcpu of the calling domain with vcpu_pause without the hypercall_deadlock_mutex trylock\" -k 10" >> $O/X44-0027-10.txt
venv/bin/python xenidx.py query --tree r44 "hypercall pauses another vcpu of the calling domain with vcpu_pause without the hypercall_deadlock_mutex trylock" -k 10 >> $O/X44-0027-10.txt 2>&1; echo "### EXIT $?" >> $O/X44-0027-10.txt
echo "### CMD 3: xenidx.py query --tree r44 \"two vcpus of the same domain can each pause the other inside a hypercall and spin forever\" -k 10" >> $O/X44-0027-10.txt
venv/bin/python xenidx.py query --tree r44 "two vcpus of the same domain can each pause the other inside a hypercall and spin forever" -k 10 >> $O/X44-0027-10.txt 2>&1; echo "### EXIT $?" >> $O/X44-0027-10.txt
echo "DONE X44-0027-10"
: > $O/X44-0032-01.txt
echo "### CMD 1: xenidx.py similar r44:xen/arch/x86/hvm/emulate.c:hvmemul_rep_stos -k 11" >> $O/X44-0032-01.txt
venv/bin/python xenidx.py similar r44:xen/arch/x86/hvm/emulate.c:hvmemul_rep_stos -k 11 >> $O/X44-0032-01.txt 2>&1; echo "### EXIT $?" >> $O/X44-0032-01.txt
echo "### CMD 2: xenidx.py query --tree r44 \"rep string emulation uses the guest EFLAGS direction flag for an instruction that always moves forward\" -k 10" >> $O/X44-0032-01.txt
venv/bin/python xenidx.py query --tree r44 "rep string emulation uses the guest EFLAGS direction flag for an instruction that always moves forward" -k 10 >> $O/X44-0032-01.txt 2>&1; echo "### EXIT $?" >> $O/X44-0032-01.txt
echo "### CMD 3: xenidx.py query --tree r44 \"emulator callback computes a backward start address from the repeat count when DF is set and asserts alignment\" -k 10" >> $O/X44-0032-01.txt
venv/bin/python xenidx.py query --tree r44 "emulator callback computes a backward start address from the repeat count when DF is set and asserts alignment" -k 10 >> $O/X44-0032-01.txt 2>&1; echo "### EXIT $?" >> $O/X44-0032-01.txt
echo "DONE X44-0032-01"
: > $O/X44-0050-01.txt
echo "### CMD 1: xenidx.py similar r44:xen/arch/x86/hvm/vioapic.c:vioapic_read -k 11" >> $O/X44-0050-01.txt
venv/bin/python xenidx.py similar r44:xen/arch/x86/hvm/vioapic.c:vioapic_read -k 11 >> $O/X44-0050-01.txt 2>&1; echo "### EXIT $?" >> $O/X44-0050-01.txt
echo "### CMD 2: xenidx.py query --tree r44 \"MMIO handler looks up the device by address and uses the result with only an ASSERT that it is not NULL\" -k 10" >> $O/X44-0050-01.txt
venv/bin/python xenidx.py query --tree r44 "MMIO handler looks up the device by address and uses the result with only an ASSERT that it is not NULL" -k 10 >> $O/X44-0050-01.txt 2>&1; echo "### EXIT $?" >> $O/X44-0050-01.txt
echo "### CMD 3: xenidx.py query --tree r44 \"intercept accept check crashes the guest for an access that straddles the end of the range but still returns accepted\" -k 10" >> $O/X44-0050-01.txt
venv/bin/python xenidx.py query --tree r44 "intercept accept check crashes the guest for an access that straddles the end of the range but still returns accepted" -k 10 >> $O/X44-0050-01.txt 2>&1; echo "### EXIT $?" >> $O/X44-0050-01.txt
echo "DONE X44-0050-01"
: > $O/X44-0050-05.txt
echo "### CMD 1: xenidx.py similar r44:xen/arch/x86/hvm/vioapic.c:vioapic_write_redirent -k 11" >> $O/X44-0050-05.txt
venv/bin/python xenidx.py similar r44:xen/arch/x86/hvm/vioapic.c:vioapic_write_redirent -k 11 >> $O/X44-0050-05.txt 2>&1; echo "### EXIT $?" >> $O/X44-0050-05.txt
echo "### CMD 2: xenidx.py query --tree r44 \"ASSERT on guest-controlled interrupt routing state that can be reached after a lock is dropped during EOI\" -k 10" >> $O/X44-0050-05.txt
venv/bin/python xenidx.py query --tree r44 "ASSERT on guest-controlled interrupt routing state that can be reached after a lock is dropped during EOI" -k 10 >> $O/X44-0050-05.txt 2>&1; echo "### EXIT $?" >> $O/X44-0050-05.txt
echo "### CMD 3: xenidx.py query --tree r44 \"level triggered interrupt remote IRR cleared while irq_lock is released around a passthrough EOI callback\" -k 10" >> $O/X44-0050-05.txt
venv/bin/python xenidx.py query --tree r44 "level triggered interrupt remote IRR cleared while irq_lock is released around a passthrough EOI callback" -k 10 >> $O/X44-0050-05.txt 2>&1; echo "### EXIT $?" >> $O/X44-0050-05.txt
echo "DONE X44-0050-05"
: > $O/X44-0125-02.txt
echo "### CMD 1: xenidx.py similar r44:xen/arch/x86/mm/p2m.c:p2m_add_foreign -k 11" >> $O/X44-0125-02.txt
venv/bin/python xenidx.py similar r44:xen/arch/x86/mm/p2m.c:p2m_add_foreign -k 11 >> $O/X44-0125-02.txt 2>&1; echo "### EXIT $?" >> $O/X44-0125-02.txt
echo "### CMD 2: xenidx.py query --tree r44 \"remove or replace a p2m entry and free the old page before the deferred p2m TLB flush has completed\" -k 10" >> $O/X44-0125-02.txt
venv/bin/python xenidx.py query --tree r44 "remove or replace a p2m entry and free the old page before the deferred p2m TLB flush has completed" -k 10 >> $O/X44-0125-02.txt 2>&1; echo "### EXIT $?" >> $O/X44-0125-02.txt
echo "### CMD 3: xenidx.py query --tree r44 \"guest_remove_page called while holding get_gfn on the same gfn, before put_gfn and the deferred flush\" -k 10" >> $O/X44-0125-02.txt
venv/bin/python xenidx.py query --tree r44 "guest_remove_page called while holding get_gfn on the same gfn, before put_gfn and the deferred flush" -k 10 >> $O/X44-0125-02.txt 2>&1; echo "### EXIT $?" >> $O/X44-0125-02.txt
echo "DONE X44-0125-02"
: > $O/X44-0130-01.txt
echo "### CMD 1: xenidx.py similar r44:xen/common/compat/memory.c:compat_memory_op -k 11" >> $O/X44-0130-01.txt
venv/bin/python xenidx.py similar r44:xen/common/compat/memory.c:compat_memory_op -k 11 >> $O/X44-0130-01.txt 2>&1; echo "### EXIT $?" >> $O/X44-0130-01.txt
echo "### CMD 2: xenidx.py query --tree r44 \"compat hypercall copy-out reads translation buffer slots that the native call never wrote and hits BUG_ON on truncation\" -k 10" >> $O/X44-0130-01.txt
venv/bin/python xenidx.py query --tree r44 "compat hypercall copy-out reads translation buffer slots that the native call never wrote and hits BUG_ON on truncation" -k 10 >> $O/X44-0130-01.txt 2>&1; echo "### EXIT $?" >> $O/X44-0130-01.txt
echo "### CMD 3: xenidx.py query --tree r44 \"32-bit compat argument translation BUG_ON when a 64-bit value does not fit the compat field\" -k 10" >> $O/X44-0130-01.txt
venv/bin/python xenidx.py query --tree r44 "32-bit compat argument translation BUG_ON when a 64-bit value does not fit the compat field" -k 10 >> $O/X44-0130-01.txt 2>&1; echo "### EXIT $?" >> $O/X44-0130-01.txt
echo "DONE X44-0130-01"
: > $O/X44-0130-07.txt
echo "### CMD 1: xenidx.py similar r44:xen/common/compat/memory.c:compat_memory_op -k 11" >> $O/X44-0130-07.txt
venv/bin/python xenidx.py similar r44:xen/common/compat/memory.c:compat_memory_op -k 11 >> $O/X44-0130-07.txt 2>&1; echo "### EXIT $?" >> $O/X44-0130-07.txt
echo "### CMD 2: xenidx.py query --tree r44 \"hypercall continuation set up, then copy to guest fails and the return value is replaced with the encoded command\" -k 10" >> $O/X44-0130-07.txt
venv/bin/python xenidx.py query --tree r44 "hypercall continuation set up, then copy to guest fails and the return value is replaced with the encoded command" -k 10 >> $O/X44-0130-07.txt 2>&1; echo "### EXIT $?" >> $O/X44-0130-07.txt
echo "### CMD 3: xenidx.py query --tree r44 \"on copy-out failure after hypercall_create_continuation the handler returns a value that becomes the restarted hypercall number\" -k 10" >> $O/X44-0130-07.txt
venv/bin/python xenidx.py query --tree r44 "on copy-out failure after hypercall_create_continuation the handler returns a value that becomes the restarted hypercall number" -k 10 >> $O/X44-0130-07.txt 2>&1; echo "### EXIT $?" >> $O/X44-0130-07.txt
echo "DONE X44-0130-07"
: > $O/X44-0132-04.txt
echo "### CMD 1: xenidx.py similar r44:xen/common/memory.c:guest_remove_page -k 11" >> $O/X44-0132-04.txt
venv/bin/python xenidx.py similar r44:xen/common/memory.c:guest_remove_page -k 11 >> $O/X44-0132-04.txt 2>&1; echo "### EXIT $?" >> $O/X44-0132-04.txt
echo "### CMD 2: xenidx.py query --tree r44 \"guest-initiated page removal drops the allocation reference of a xen heap page shared with the domain\" -k 10" >> $O/X44-0132-04.txt
venv/bin/python xenidx.py query --tree r44 "guest-initiated page removal drops the allocation reference of a xen heap page shared with the domain" -k 10 >> $O/X44-0132-04.txt 2>&1; echo "### EXIT $?" >> $O/X44-0132-04.txt
echo "### CMD 3: xenidx.py query --tree r44 \"decrease_reservation or remove page accepts special pages such as shared_info or grant table frames\" -k 10" >> $O/X44-0132-04.txt
venv/bin/python xenidx.py query --tree r44 "decrease_reservation or remove page accepts special pages such as shared_info or grant table frames" -k 10 >> $O/X44-0132-04.txt 2>&1; echo "### EXIT $?" >> $O/X44-0132-04.txt
echo "DONE X44-0132-04"
: > $O/X44-0134-02.txt
echo "### CMD 1: xenidx.py similar r44:xen/common/page_alloc.c:scrub_free_pages -k 11" >> $O/X44-0134-02.txt
venv/bin/python xenidx.py similar r44:xen/common/page_alloc.c:scrub_free_pages -k 11 >> $O/X44-0134-02.txt 2>&1; echo "### EXIT $?" >> $O/X44-0134-02.txt
echo "### CMD 2: xenidx.py query --tree r44 \"scrub or clear freed pages before flushing stale TLB entries that may still map them\" -k 10" >> $O/X44-0134-02.txt
venv/bin/python xenidx.py query --tree r44 "scrub or clear freed pages before flushing stale TLB entries that may still map them" -k 10 >> $O/X44-0134-02.txt 2>&1; echo "### EXIT $?" >> $O/X44-0134-02.txt
echo "### CMD 3: xenidx.py query --tree r44 \"free page handed to a new owner after the need_tlbflush check while the old owner's TLB entries may still allow writes\" -k 10" >> $O/X44-0134-02.txt
venv/bin/python xenidx.py query --tree r44 "free page handed to a new owner after the need_tlbflush check while the old owner's TLB entries may still allow writes" -k 10 >> $O/X44-0134-02.txt 2>&1; echo "### EXIT $?" >> $O/X44-0134-02.txt
echo "DONE X44-0134-02"
: > $O/X44-0160-03.txt
echo "### CMD 1: xenidx.py similar r44:xen/drivers/passthrough/pci.c:pci_get_pdev -k 11" >> $O/X44-0160-03.txt
venv/bin/python xenidx.py similar r44:xen/drivers/passthrough/pci.c:pci_get_pdev -k 11 >> $O/X44-0160-03.txt 2>&1; echo "### EXIT $?" >> $O/X44-0160-03.txt
echo "### CMD 2: xenidx.py query --tree r44 \"walk the PCI device list without pcidevs_lock when the caller holds only the domain pci_lock\" -k 10" >> $O/X44-0160-03.txt
venv/bin/python xenidx.py query --tree r44 "walk the PCI device list without pcidevs_lock when the caller holds only the domain pci_lock" -k 10 >> $O/X44-0160-03.txt 2>&1; echo "### EXIT $?" >> $O/X44-0160-03.txt
echo "### CMD 3: xenidx.py query --tree r44 \"lock assertion skipped for the hardware domain while iterating a global list that other paths modify\" -k 10" >> $O/X44-0160-03.txt
venv/bin/python xenidx.py query --tree r44 "lock assertion skipped for the hardware domain while iterating a global list that other paths modify" -k 10 >> $O/X44-0160-03.txt 2>&1; echo "### EXIT $?" >> $O/X44-0160-03.txt
echo "DONE X44-0160-03"
: > $O/X44-0160-04.txt
echo "### CMD 1: xenidx.py similar r44:xen/drivers/passthrough/pci.c:find_upstream_bridge -k 11" >> $O/X44-0160-04.txt
venv/bin/python xenidx.py similar r44:xen/drivers/passthrough/pci.c:find_upstream_bridge -k 11 >> $O/X44-0160-04.txt 2>&1; echo "### EXIT $?" >> $O/X44-0160-04.txt
echo "### CMD 2: xenidx.py query --tree r44 \"read a shared map entry without the lock before taking the lock, then return success without writing the output parameters\" -k 10" >> $O/X44-0160-04.txt
venv/bin/python xenidx.py query --tree r44 "read a shared map entry without the lock before taking the lock, then return success without writing the output parameters" -k 10 >> $O/X44-0160-04.txt 2>&1; echo "### EXIT $?" >> $O/X44-0160-04.txt
echo "### CMD 3: xenidx.py query --tree r44 \"check a condition outside a spinlock and act on it inside the lock without checking it again\" -k 10" >> $O/X44-0160-04.txt
venv/bin/python xenidx.py query --tree r44 "check a condition outside a spinlock and act on it inside the lock without checking it again" -k 10 >> $O/X44-0160-04.txt 2>&1; echo "### EXIT $?" >> $O/X44-0160-04.txt
echo "DONE X44-0160-04"
: > $O/X44-0160-05.txt
echo "### CMD 1: xenidx.py similar r44:xen/drivers/passthrough/pci.c:pci_add_device -k 11" >> $O/X44-0160-05.txt
venv/bin/python xenidx.py similar r44:xen/drivers/passthrough/pci.c:pci_add_device -k 11 >> $O/X44-0160-05.txt 2>&1; echo "### EXIT $?" >> $O/X44-0160-05.txt
echo "### CMD 2: xenidx.py query --tree r44 \"allocation helper returns an existing object and the caller's error path frees it as if it were newly allocated\" -k 10" >> $O/X44-0160-05.txt
venv/bin/python xenidx.py query --tree r44 "allocation helper returns an existing object and the caller's error path frees it as if it were newly allocated" -k 10 >> $O/X44-0160-05.txt 2>&1; echo "### EXIT $?" >> $O/X44-0160-05.txt
echo "### CMD 3: xenidx.py query --tree r44 \"error path calls free on a device structure that is still linked on a domain list\" -k 10" >> $O/X44-0160-05.txt
venv/bin/python xenidx.py query --tree r44 "error path calls free on a device structure that is still linked on a domain list" -k 10 >> $O/X44-0160-05.txt 2>&1; echo "### EXIT $?" >> $O/X44-0160-05.txt
echo "DONE X44-0160-05"
: > $O/X44-0160-06.txt
echo "### CMD 1: xenidx.py similar r44:xen/drivers/passthrough/pci.c:pci_add_device -k 11" >> $O/X44-0160-06.txt
venv/bin/python xenidx.py similar r44:xen/drivers/passthrough/pci.c:pci_add_device -k 11 >> $O/X44-0160-06.txt 2>&1; echo "### EXIT $?" >> $O/X44-0160-06.txt
echo "### CMD 2: xenidx.py query --tree r44 \"use a pci_dev pointer after releasing pcidevs_lock\" -k 10" >> $O/X44-0160-06.txt
venv/bin/python xenidx.py query --tree r44 "use a pci_dev pointer after releasing pcidevs_lock" -k 10 >> $O/X44-0160-06.txt 2>&1; echo "### EXIT $?" >> $O/X44-0160-06.txt
echo "### CMD 3: xenidx.py query --tree r44 \"print or read fields of a device structure after dropping the lock that protects its lifetime\" -k 10" >> $O/X44-0160-06.txt
venv/bin/python xenidx.py query --tree r44 "print or read fields of a device structure after dropping the lock that protects its lifetime" -k 10 >> $O/X44-0160-06.txt 2>&1; echo "### EXIT $?" >> $O/X44-0160-06.txt
echo "DONE X44-0160-06"
: > $O/X44-0161-01.txt
echo "### CMD 1: xenidx.py similar r44:xen/drivers/passthrough/pci.c:iommu_do_pci_domctl -k 11" >> $O/X44-0161-01.txt
venv/bin/python xenidx.py similar r44:xen/drivers/passthrough/pci.c:iommu_do_pci_domctl -k 11 >> $O/X44-0161-01.txt 2>&1; echo "### EXIT $?" >> $O/X44-0161-01.txt
echo "### CMD 2: xenidx.py query --tree r44 \"domctl returns a different error for a domain property before the XSM permission check\" -k 10" >> $O/X44-0161-01.txt
venv/bin/python xenidx.py query --tree r44 "domctl returns a different error for a domain property before the XSM permission check" -k 10 >> $O/X44-0161-01.txt 2>&1; echo "### EXIT $?" >> $O/X44-0161-01.txt
echo "### CMD 3: xenidx.py query --tree r44 \"XSM hook called after domain lookup and state checks, so an unprivileged caller learns whether a domain exists\" -k 10" >> $O/X44-0161-01.txt
venv/bin/python xenidx.py query --tree r44 "XSM hook called after domain lookup and state checks, so an unprivileged caller learns whether a domain exists" -k 10 >> $O/X44-0161-01.txt 2>&1; echo "### EXIT $?" >> $O/X44-0161-01.txt
echo "DONE X44-0161-01"
: > $O/X44-0162-02.txt
echo "### CMD 1: xenidx.py similar r44:xen/drivers/passthrough/vtd/dmar.c:intel_iommu_get_reserved_device_memory -k 11" >> $O/X44-0162-02.txt
venv/bin/python xenidx.py similar r44:xen/drivers/passthrough/vtd/dmar.c:intel_iommu_get_reserved_device_memory -k 11 >> $O/X44-0162-02.txt 2>&1; echo "### EXIT $?" >> $O/X44-0162-02.txt
echo "### CMD 2: xenidx.py query --tree r44 \"memory op returns host physical reserved memory ranges to an unprivileged guest without an XSM privilege check\" -k 10" >> $O/X44-0162-02.txt
venv/bin/python xenidx.py query --tree r44 "memory op returns host physical reserved memory ranges to an unprivileged guest without an XSM privilege check" -k 10 >> $O/X44-0162-02.txt 2>&1; echo "### EXIT $?" >> $O/X44-0162-02.txt
echo "### CMD 3: xenidx.py query --tree r44 \"iterate reserved device memory regions and report host PCI segment bus device function numbers to the caller\" -k 10" >> $O/X44-0162-02.txt
venv/bin/python xenidx.py query --tree r44 "iterate reserved device memory regions and report host PCI segment bus device function numbers to the caller" -k 10 >> $O/X44-0162-02.txt 2>&1; echo "### EXIT $?" >> $O/X44-0162-02.txt
echo "DONE X44-0162-02"
: > $O/X44-0163-02.txt
echo "### CMD 1: xenidx.py similar r44:xen/drivers/passthrough/vtd/intremap.c:msi_msg_to_remap_entry -k 11" >> $O/X44-0163-02.txt
venv/bin/python xenidx.py similar r44:xen/drivers/passthrough/vtd/intremap.c:msi_msg_to_remap_entry -k 11 >> $O/X44-0163-02.txt 2>&1; echo "### EXIT $?" >> $O/X44-0163-02.txt
echo "### CMD 2: xenidx.py query --tree r44 \"free a range of interrupt remapping table entries starting at an index that may be -1\" -k 10" >> $O/X44-0163-02.txt
venv/bin/python xenidx.py query --tree r44 "free a range of interrupt remapping table entries starting at an index that may be -1" -k 10 >> $O/X44-0163-02.txt 2>&1; echo "### EXIT $?" >> $O/X44-0163-02.txt
echo "### CMD 3: xenidx.py query --tree r44 \"multi-vector MSI teardown frees index plus i without checking that the base index is valid\" -k 10" >> $O/X44-0163-02.txt
venv/bin/python xenidx.py query --tree r44 "multi-vector MSI teardown frees index plus i without checking that the base index is valid" -k 10 >> $O/X44-0163-02.txt 2>&1; echo "### EXIT $?" >> $O/X44-0163-02.txt
echo "DONE X44-0163-02"
: > $O/X44-0165-03.txt
echo "### CMD 1: xenidx.py similar r44:xen/drivers/passthrough/vtd/iommu.c:intel_iommu_map_page -k 11" >> $O/X44-0165-03.txt
venv/bin/python xenidx.py similar r44:xen/drivers/passthrough/vtd/iommu.c:intel_iommu_map_page -k 11 >> $O/X44-0165-03.txt 2>&1; echo "### EXIT $?" >> $O/X44-0165-03.txt
echo "### CMD 2: xenidx.py query --tree r44 \"queue a page table page for freeing after releasing the mapping lock, racing with page table teardown\" -k 10" >> $O/X44-0165-03.txt
venv/bin/python xenidx.py query --tree r44 "queue a page table page for freeing after releasing the mapping lock, racing with page table teardown" -k 10 >> $O/X44-0165-03.txt 2>&1; echo "### EXIT $?" >> $O/X44-0165-03.txt
echo "### CMD 3: xenidx.py query --tree r44 \"IOMMU map or unmap frees intermediate page tables outside the lock that protects the domain's page tables\" -k 10" >> $O/X44-0165-03.txt
venv/bin/python xenidx.py query --tree r44 "IOMMU map or unmap frees intermediate page tables outside the lock that protects the domain's page tables" -k 10 >> $O/X44-0165-03.txt 2>&1; echo "### EXIT $?" >> $O/X44-0165-03.txt
echo "DONE X44-0165-03"
: > $O/X43-0013-05.txt
echo "### CMD 1: xenidx.py similar r43:xen/common/xenoprof.c:xenoprof_op_get_buffer -k 11" >> $O/X43-0013-05.txt
venv/bin/python xenidx.py similar r43:xen/common/xenoprof.c:xenoprof_op_get_buffer -k 11 >> $O/X43-0013-05.txt 2>&1; echo "### EXIT $?" >> $O/X43-0013-05.txt
echo "### CMD 2: xenidx.py query --tree r43 \"state field overwritten before an operation that can fail and not restored on the error path\" -k 10" >> $O/X43-0013-05.txt
venv/bin/python xenidx.py query --tree r43 "state field overwritten before an operation that can fail and not restored on the error path" -k 10 >> $O/X43-0013-05.txt 2>&1; echo "### EXIT $?" >> $O/X43-0013-05.txt
echo "### CMD 3: xenidx.py query --tree r43 \"profiling buffer sharing fails with EBUSY after the domain type was already changed\" -k 10" >> $O/X43-0013-05.txt
venv/bin/python xenidx.py query --tree r43 "profiling buffer sharing fails with EBUSY after the domain type was already changed" -k 10 >> $O/X43-0013-05.txt 2>&1; echo "### EXIT $?" >> $O/X43-0013-05.txt
echo "DONE X43-0013-05"
: > $O/X43-0013-06.txt
echo "### CMD 1: xenidx.py similar r43:xen/common/xenoprof.c:set_active -k 11" >> $O/X43-0013-06.txt
venv/bin/python xenidx.py similar r43:xen/common/xenoprof.c:set_active -k 11 >> $O/X43-0013-06.txt 2>&1; echo "### EXIT $?" >> $O/X43-0013-06.txt
echo "### CMD 2: xenidx.py query --tree r43 \"counter incremented on every enable without checking it was already enabled, and decremented without a check so it wraps\" -k 10" >> $O/X43-0013-06.txt
venv/bin/python xenidx.py query --tree r43 "counter incremented on every enable without checking it was already enabled, and decremented without a check so it wraps" -k 10 >> $O/X43-0013-06.txt 2>&1; echo "### EXIT $?" >> $O/X43-0013-06.txt
echo "### CMD 3: xenidx.py query --tree r43 \"reset of a domain list drops entries without put_domain, leaking the reference taken by get_domain_by_id\" -k 10" >> $O/X43-0013-06.txt
venv/bin/python xenidx.py query --tree r43 "reset of a domain list drops entries without put_domain, leaking the reference taken by get_domain_by_id" -k 10 >> $O/X43-0013-06.txt 2>&1; echo "### EXIT $?" >> $O/X43-0013-06.txt
echo "DONE X43-0013-06"
: > $O/X43-0013-07.txt
echo "### CMD 1: xenidx.py similar r43:xen/common/xenoprof.c:alloc_xenoprof_struct -k 11" >> $O/X43-0013-07.txt
venv/bin/python xenidx.py similar r43:xen/common/xenoprof.c:alloc_xenoprof_struct -k 11 >> $O/X43-0013-07.txt 2>&1; echo "### EXIT $?" >> $O/X43-0013-07.txt
echo "### CMD 2: xenidx.py query --tree r43 \"buffer size divided by the number of vcpus goes negative and wraps into an unsigned limit, disabling the clamp\" -k 10" >> $O/X43-0013-07.txt
venv/bin/python xenidx.py query --tree r43 "buffer size divided by the number of vcpus goes negative and wraps into an unsigned limit, disabling the clamp" -k 10 >> $O/X43-0013-07.txt 2>&1; echo "### EXIT $?" >> $O/X43-0013-07.txt
echo "### CMD 3: xenidx.py query --tree r43 \"int arithmetic for a buffer size and page count overflows with a guest-supplied sample count\" -k 10" >> $O/X43-0013-07.txt
venv/bin/python xenidx.py query --tree r43 "int arithmetic for a buffer size and page count overflows with a guest-supplied sample count" -k 10 >> $O/X43-0013-07.txt 2>&1; echo "### EXIT $?" >> $O/X43-0013-07.txt
echo "DONE X43-0013-07"
: > $O/X43-0013-09.txt
echo "### CMD 1: xenidx.py similar r43:xen/common/xenoprof.c:add_passive_list -k 11" >> $O/X43-0013-09.txt
venv/bin/python xenidx.py similar r43:xen/common/xenoprof.c:add_passive_list -k 11 >> $O/X43-0013-09.txt 2>&1; echo "### EXIT $?" >> $O/X43-0013-09.txt
echo "### CMD 2: xenidx.py query --tree r43 \"error path after copy_to_guest failure drops the domain reference but leaves pages shared with the caller\" -k 10" >> $O/X43-0013-09.txt
venv/bin/python xenidx.py query --tree r43 "error path after copy_to_guest failure drops the domain reference but leaves pages shared with the caller" -k 10 >> $O/X43-0013-09.txt 2>&1; echo "### EXIT $?" >> $O/X43-0013-09.txt
echo "### CMD 3: xenidx.py query --tree r43 \"share xen heap pages with a guest and fail to unshare them on a later error return\" -k 10" >> $O/X43-0013-09.txt
venv/bin/python xenidx.py query --tree r43 "share xen heap pages with a guest and fail to unshare them on a later error return" -k 10 >> $O/X43-0013-09.txt 2>&1; echo "### EXIT $?" >> $O/X43-0013-09.txt
echo "DONE X43-0013-09"
: > $O/X43-0013-10.txt
echo "### CMD 1: xenidx.py similar r43:xen/common/xenoprof.c:xenoprof_log_event -k 11" >> $O/X43-0013-10.txt
venv/bin/python xenidx.py similar r43:xen/common/xenoprof.c:xenoprof_log_event -k 11 >> $O/X43-0013-10.txt 2>&1; echo "### EXIT $?" >> $O/X43-0013-10.txt
echo "### CMD 2: xenidx.py query --tree r43 \"read producer and consumer indexes from a guest-writable shared ring without range checking\" -k 10" >> $O/X43-0013-10.txt
venv/bin/python xenidx.py query --tree r43 "read producer and consumer indexes from a guest-writable shared ring without range checking" -k 10 >> $O/X43-0013-10.txt 2>&1; echo "### EXIT $?" >> $O/X43-0013-10.txt
echo "### CMD 3: xenidx.py query --tree r43 \"shared buffer head and tail read from guest memory, once unchecked for a space calculation and again for the write\" -k 10" >> $O/X43-0013-10.txt
venv/bin/python xenidx.py query --tree r43 "shared buffer head and tail read from guest memory, once unchecked for a space calculation and again for the write" -k 10 >> $O/X43-0013-10.txt 2>&1; echo "### EXIT $?" >> $O/X43-0013-10.txt
echo "DONE X43-0013-10"
: > $O/X43-0014-05.txt
echo "### CMD 1: xenidx.py similar r43:xen/arch/x86/hvm/emulate.c:linear_read -k 11" >> $O/X43-0014-05.txt
venv/bin/python xenidx.py similar r43:xen/arch/x86/hvm/emulate.c:linear_read -k 11 >> $O/X43-0014-05.txt 2>&1; echo "### EXIT $?" >> $O/X43-0014-05.txt
echo "### CMD 2: xenidx.py query --tree r43 \"address range check comparing addr plus bytes with start plus size wraps at the top of the address space\" -k 10" >> $O/X43-0014-05.txt
venv/bin/python xenidx.py query --tree r43 "address range check comparing addr plus bytes with start plus size wraps at the top of the address space" -k 10 >> $O/X43-0014-05.txt 2>&1; echo "### EXIT $?" >> $O/X43-0014-05.txt
echo "### CMD 3: xenidx.py query --tree r43 \"emulator MMIO cache lookup using unsigned sums that overflow for an access crossing 2^64\" -k 10" >> $O/X43-0014-05.txt
venv/bin/python xenidx.py query --tree r43 "emulator MMIO cache lookup using unsigned sums that overflow for an access crossing 2^64" -k 10 >> $O/X43-0014-05.txt 2>&1; echo "### EXIT $?" >> $O/X43-0014-05.txt
echo "DONE X43-0014-05"
: > $O/X43-0018-04.txt
echo "### CMD 1: xenidx.py similar r43:xen/arch/x86/hvm/hvm.c:hvm_unmap_guest_frame -k 11" >> $O/X43-0018-04.txt
venv/bin/python xenidx.py similar r43:xen/arch/x86/hvm/hvm.c:hvm_unmap_guest_frame -k 11 >> $O/X43-0018-04.txt 2>&1; echo "### EXIT $?" >> $O/X43-0018-04.txt
echo "### CMD 2: xenidx.py query --tree r43 \"unmap uses the page owner domain to find a list that the map function added the entry to on the current domain\" -k 10" >> $O/X43-0018-04.txt
venv/bin/python xenidx.py query --tree r43 "unmap uses the page owner domain to find a list that the map function added the entry to on the current domain" -k 10 >> $O/X43-0018-04.txt 2>&1; echo "### EXIT $?" >> $O/X43-0018-04.txt
echo "### CMD 3: xenidx.py query --tree r43 \"arch.hvm union member used for a page whose owner may be a PV domain\" -k 10" >> $O/X43-0018-04.txt
venv/bin/python xenidx.py query --tree r43 "arch.hvm union member used for a page whose owner may be a PV domain" -k 10 >> $O/X43-0018-04.txt 2>&1; echo "### EXIT $?" >> $O/X43-0018-04.txt
echo "DONE X43-0018-04"
: > $O/X43-0019-02.txt
echo "### CMD 1: xenidx.py similar r43:xen/arch/x86/hvm/hvm.c:hvm_msr_write_intercept -k 11" >> $O/X43-0019-02.txt
venv/bin/python xenidx.py similar r43:xen/arch/x86/hvm/hvm.c:hvm_msr_write_intercept -k 11 >> $O/X43-0019-02.txt 2>&1; echo "### EXIT $?" >> $O/X43-0019-02.txt
echo "### CMD 2: xenidx.py query --tree r43 \"guest MSR number used as an index into a per-vcpu array after a bound check without array_index_nospec\" -k 10" >> $O/X43-0019-02.txt
venv/bin/python xenidx.py query --tree r43 "guest MSR number used as an index into a per-vcpu array after a bound check without array_index_nospec" -k 10 >> $O/X43-0019-02.txt 2>&1; echo "### EXIT $?" >> $O/X43-0019-02.txt
echo "### CMD 3: xenidx.py query --tree r43 \"MTRR variable range or fixed range MSR write indexes the array with the guest MSR offset\" -k 10" >> $O/X43-0019-02.txt
venv/bin/python xenidx.py query --tree r43 "MTRR variable range or fixed range MSR write indexes the array with the guest MSR offset" -k 10 >> $O/X43-0019-02.txt 2>&1; echo "### EXIT $?" >> $O/X43-0019-02.txt
echo "### CMD 4: xenidx.py similar r43:xen/arch/x86/hvm/mtrr.c:mtrr_var_range_msr_set -k 11" >> $O/X43-0019-02.txt
venv/bin/python xenidx.py similar r43:xen/arch/x86/hvm/mtrr.c:mtrr_var_range_msr_set -k 11 >> $O/X43-0019-02.txt 2>&1; echo "### EXIT $?" >> $O/X43-0019-02.txt
echo "DONE X43-0019-02"
: > $O/X43-0019-05.txt
echo "### CMD 1: xenidx.py similar r43:xen/arch/x86/hvm/hvm.c:hvm_allow_set_param -k 11" >> $O/X43-0019-05.txt
venv/bin/python xenidx.py similar r43:xen/arch/x86/hvm/hvm.c:hvm_allow_set_param -k 11 >> $O/X43-0019-05.txt 2>&1; echo "### EXIT $?" >> $O/X43-0019-05.txt
echo "### CMD 2: xenidx.py query --tree r43 \"write-once parameter check that allows writing the same value again and re-runs the setter's side effects\" -k 10" >> $O/X43-0019-05.txt
venv/bin/python xenidx.py query --tree r43 "write-once parameter check that allows writing the same value again and re-runs the setter's side effects" -k 10 >> $O/X43-0019-05.txt 2>&1; echo "### EXIT $?" >> $O/X43-0019-05.txt
echo "### CMD 3: xenidx.py query --tree r43 \"set a bitmap of free gfns again from a parameter value, handing out a gfn already in use\" -k 10" >> $O/X43-0019-05.txt
venv/bin/python xenidx.py query --tree r43 "set a bitmap of free gfns again from a parameter value, handing out a gfn already in use" -k 10 >> $O/X43-0019-05.txt 2>&1; echo "### EXIT $?" >> $O/X43-0019-05.txt
echo "DONE X43-0019-05"
: > $O/X43-0020-02.txt
echo "### CMD 1: xenidx.py similar r43:xen/arch/x86/hvm/hvm.c:do_altp2m_op -k 11" >> $O/X43-0020-02.txt
venv/bin/python xenidx.py similar r43:xen/arch/x86/hvm/hvm.c:do_altp2m_op -k 11 >> $O/X43-0020-02.txt 2>&1; echo "### EXIT $?" >> $O/X43-0020-02.txt
echo "### CMD 2: xenidx.py query --tree r43 \"hypercall on a target domain does not check d->is_dying and uses arrays freed by domain teardown\" -k 10" >> $O/X43-0020-02.txt
venv/bin/python xenidx.py query --tree r43 "hypercall on a target domain does not check d->is_dying and uses arrays freed by domain teardown" -k 10 >> $O/X43-0020-02.txt 2>&1; echo "### EXIT $?" >> $O/X43-0020-02.txt
echo "### CMD 3: xenidx.py query --tree r43 \"operation reached after domain teardown freed a per-domain array and set the pointer to NULL\" -k 10" >> $O/X43-0020-02.txt
venv/bin/python xenidx.py query --tree r43 "operation reached after domain teardown freed a per-domain array and set the pointer to NULL" -k 10 >> $O/X43-0020-02.txt 2>&1; echo "### EXIT $?" >> $O/X43-0020-02.txt
echo "DONE X43-0020-02"
: > $O/X43-0020-03.txt
echo "### CMD 1: xenidx.py similar r43:xen/arch/x86/hvm/hvm.c:do_altp2m_op -k 11" >> $O/X43-0020-03.txt
venv/bin/python xenidx.py similar r43:xen/arch/x86/hvm/hvm.c:do_altp2m_op -k 11 >> $O/X43-0020-03.txt 2>&1; echo "### EXIT $?" >> $O/X43-0020-03.txt
echo "### CMD 2: xenidx.py query --tree r43 \"toggle a domain-wide state flag after domain_pause_except_self without holding a lock against other foreign callers\" -k 10" >> $O/X43-0020-03.txt
venv/bin/python xenidx.py query --tree r43 "toggle a domain-wide state flag after domain_pause_except_self without holding a lock against other foreign callers" -k 10 >> $O/X43-0020-03.txt 2>&1; echo "### EXIT $?" >> $O/X43-0020-03.txt
echo "### CMD 3: xenidx.py query --tree r43 \"two callers from other domains modify the same domain state concurrently because pausing only excludes the target's vcpus\" -k 10" >> $O/X43-0020-03.txt
venv/bin/python xenidx.py query --tree r43 "two callers from other domains modify the same domain state concurrently because pausing only excludes the target's vcpus" -k 10 >> $O/X43-0020-03.txt 2>&1; echo "### EXIT $?" >> $O/X43-0020-03.txt
echo "DONE X43-0020-03"
echo ALLDONE
