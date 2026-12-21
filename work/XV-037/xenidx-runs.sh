set -u
X=/srv/lanes/xenwave
echo "### 1 X44-0273-01 similar: r44:xen/arch/x86/cpu/microcode/intel.c:get_ext_sigtable"
$X/venv/bin/python $X/xenidx.py similar 'r44:xen/arch/x86/cpu/microcode/intel.c:get_ext_sigtable' -k 10 2>&1 | head -12
echo "### 2 X44-0273-01 query: raw size field of a firmware blob header used where a helper applies the zero means default rule, giving a pointer inside the blob"
$X/venv/bin/python $X/xenidx.py query --tree r44 'raw size field of a firmware blob header used where a helper applies the zero means default rule, giving a pointer inside the blob' -k 10 2>&1 | head -12
echo "### 3 X44-0273-01 query: loop count read from a loaded microcode or firmware blob used to read entries without checking they fit in the blob"
$X/venv/bin/python $X/xenidx.py query --tree r44 'loop count read from a loaded microcode or firmware blob used to read entries without checking they fit in the blob' -k 10 2>&1 | head -12
echo "### 4 X44-0275-01 similar: r44:xen/arch/x86/debug.c:activate_debugregs"
$X/venv/bin/python $X/xenidx.py similar 'r44:xen/arch/x86/debug.c:activate_debugregs' -k 10 2>&1 | head -12
echo "### 5 X44-0275-01 query: debug status register left set in hardware when a vcpu is switched out and read as the next vcpu'\''s debug exception status"
$X/venv/bin/python $X/xenidx.py query --tree r44 'debug status register left set in hardware when a vcpu is switched out and read as the next vcpu'\''s debug exception status' -k 10 2>&1 | head -12
echo "### 6 X44-0275-01 query: physical register value from the previous vcpu not reset on context switch and merged into the next guest'\''s state"
$X/venv/bin/python $X/xenidx.py query --tree r44 'physical register value from the previous vcpu not reset on context switch and merged into the next guest'\''s state' -k 10 2>&1 | head -12
echo "### 7 X44-0277-01 similar: r44:xen/arch/x86/hpet.c:reprogram_hpet_evt_channel"
$X/venv/bin/python $X/xenidx.py similar 'r44:xen/arch/x86/hpet.c:reprogram_hpet_evt_channel' -k 10 2>&1 | head -12
echo "### 8 X44-0277-01 query: 64-bit multiplication of nanoseconds by a scale factor that overflows before the shift, defeating the later range check"
$X/venv/bin/python $X/xenidx.py query --tree r44 '64-bit multiplication of nanoseconds by a scale factor that overflows before the shift, defeating the later range check' -k 10 2>&1 | head -12
echo "### 9 X44-0277-01 query: retry loop doubling a tick delta that can be zero, spinning forever with interrupts disabled"
$X/venv/bin/python $X/xenidx.py query --tree r44 'retry loop doubling a tick delta that can be zero, spinning forever with interrupts disabled' -k 10 2>&1 | head -12
echo "### 10 X44-0277-02 similar: r44:xen/arch/x86/gdbsx.c:dbg_pv_va2mfn"
$X/venv/bin/python $X/xenidx.py similar 'r44:xen/arch/x86/gdbsx.c:dbg_pv_va2mfn' -k 10 2>&1 | head -12
echo "### 11 X44-0277-02 query: walk a PV guest page table and map the frame of an L1 entry without checking the present bit"
$X/venv/bin/python $X/xenidx.py query --tree r44 'walk a PV guest page table and map the frame of an L1 entry without checking the present bit' -k 10 2>&1 | head -12
echo "### 12 X44-0277-02 query: map a machine frame number read from a guest-controlled page table entry and copy to or from it"
$X/venv/bin/python $X/xenidx.py query --tree r44 'map a machine frame number read from a guest-controlled page table entry and copy to or from it' -k 10 2>&1 | head -12
echo "### 13 X44-0277-03 similar: r44:xen/arch/x86/gdbsx.c:dbg_hvm_va2mfn"
$X/venv/bin/python $X/xenidx.py similar 'r44:xen/arch/x86/gdbsx.c:dbg_hvm_va2mfn' -k 10 2>&1 | head -12
echo "### 14 X44-0277-03 query: use d->vcpu[0] of a domain whose vcpus may not be created yet"
$X/venv/bin/python $X/xenidx.py query --tree r44 'use d->vcpu[0] of a domain whose vcpus may not be created yet' -k 10 2>&1 | head -12
echo "### 15 X44-0277-03 query: domctl handler passes the domain'\''s vcpu zero to a helper without checking that the vcpu exists"
$X/venv/bin/python $X/xenidx.py query --tree r44 'domctl handler passes the domain'\''s vcpu zero to a helper without checking that the vcpu exists' -k 10 2>&1 | head -12
echo "### 16 X44-0277-04 similar: r44:xen/arch/x86/hpet.c:hpet_broadcast_init"
$X/venv/bin/python $X/xenidx.py similar 'r44:xen/arch/x86/hpet.c:hpet_broadcast_init' -k 10 2>&1 | head -12
echo "### 17 X44-0277-04 query: init failure path returns leaving a global array allocated and half initialised which resume code later uses"
$X/venv/bin/python $X/xenidx.py query --tree r44 'init failure path returns leaving a global array allocated and half initialised which resume code later uses' -k 10 2>&1 | head -12
echo "### 18 X44-0277-04 query: resume path dereferences the irq descriptor action of a channel whose irq setup failed"
$X/venv/bin/python $X/xenidx.py query --tree r44 'resume path dereferences the irq descriptor action of a channel whose irq setup failed' -k 10 2>&1 | head -12
echo "### 19 X44-0278-01 similar: r44:xen/arch/x86/hvm/save.c:hvm_save_one"
$X/venv/bin/python $X/xenidx.py similar 'r44:xen/arch/x86/hvm/save.c:hvm_save_one' -k 10 2>&1 | head -12
echo "### 20 X44-0278-01 query: per-domain save or load handler called with d->vcpu[0] before the vcpus exist"
$X/venv/bin/python $X/xenidx.py query --tree r44 'per-domain save or load handler called with d->vcpu[0] before the vcpus exist' -k 10 2>&1 | head -12
echo "### 21 X44-0278-01 query: HVM context record handler dereferences a vcpu pointer that can be NULL"
$X/venv/bin/python $X/xenidx.py query --tree r44 'HVM context record handler dereferences a vcpu pointer that can be NULL' -k 10 2>&1 | head -12
echo "### 22 X44-0280-01 similar: r44:xen/arch/x86/include/asm/monitor.h:arch_monitor_domctl_op"
$X/venv/bin/python $X/xenidx.py similar 'r44:xen/arch/x86/include/asm/monitor.h:arch_monitor_domctl_op' -k 10 2>&1 | head -12
echo "### 23 X44-0280-01 query: check the per-vcpu state of vcpu 0 only before enabling a domain-wide mode that every vcpu relies on"
$X/venv/bin/python $X/xenidx.py query --tree r44 'check the per-vcpu state of vcpu 0 only before enabling a domain-wide mode that every vcpu relies on' -k 10 2>&1 | head -12
echo "### 24 X44-0280-01 query: per-vcpu pointer allocated only for vcpus that exist when a feature is enabled, later dereferenced without a NULL check"
$X/venv/bin/python $X/xenidx.py query --tree r44 'per-vcpu pointer allocated only for vcpus that exist when a feature is enabled, later dereferenced without a NULL check' -k 10 2>&1 | head -12
echo "### 25 X44-0282-01 similar: r44:xen/arch/x86/io_apic.c:ioapic_guest_read"
$X/venv/bin/python $X/xenidx.py similar 'r44:xen/arch/x86/io_apic.c:ioapic_guest_read' -k 10 2>&1 | head -12
echo "### 26 X44-0282-01 query: register number from a dom0 hypercall converted to an IO-APIC pin and used as an array index without an upper bound"
$X/venv/bin/python $X/xenidx.py query --tree r44 'register number from a dom0 hypercall converted to an IO-APIC pin and used as an array index without an upper bound' -k 10 2>&1 | head -12
echo "### 27 X44-0282-01 query: interrupt remapping table index derived from a caller register offset without checking the number of pins"
$X/venv/bin/python $X/xenidx.py query --tree r44 'interrupt remapping table index derived from a caller register offset without checking the number of pins' -k 10 2>&1 | head -12
echo "### 28 X44-0282-02 similar: r44:xen/arch/x86/io_apic.c:ioapic_guest_write"
$X/venv/bin/python $X/xenidx.py similar 'r44:xen/arch/x86/io_apic.c:ioapic_guest_write' -k 10 2>&1 | head -12
echo "### 29 X44-0282-02 query: irq number derived from a caller supplied pin passed to irq_to_desc without an nr_irqs bound"
$X/venv/bin/python $X/xenidx.py query --tree r44 'irq number derived from a caller supplied pin passed to irq_to_desc without an nr_irqs bound' -k 10 2>&1 | head -12
echo "### 30 X44-0282-02 query: GSI computed as a base plus an unchecked pin used to look up an irq descriptor"
$X/venv/bin/python $X/xenidx.py query --tree r44 'GSI computed as a base plus an unchecked pin used to look up an irq descriptor' -k 10 2>&1 | head -12
