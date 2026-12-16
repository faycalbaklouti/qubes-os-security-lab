/**
 * @file tests/pv-pf-spin/main.c
 * @ref test-pv-pf-spin
 *
 * @page test-pv-pf-spin PV guest spinning on a page fault
 *
 * Helper guest for @ref test-pv-ldt-return-xdom.  It takes page faults at
 * a marker address forever and returns from its fault handler without a
 * hypercall, so the last event it takes into Xen is almost always that page
 * fault.  It never reports a result: the toolstack destroys it.
 *
 * @see tests/pv-pf-spin/main.c
 */
#include <xtf.h>

const char test_title[] = "PV guest spinning on a page fault";

#define MARKER 0x1dead0000000

uint8_t spin_stack[PAGE_SIZE] __page_aligned_bss;

void spin_entry(void);
asm (".pushsection .text, \"ax\", @progbits;"
     "spin_entry:"
     "lea spin_stack + " STR(PAGE_SIZE) "(%rip), %rsp;"
     "movabs $" STR(MARKER) ", %rax;"
     "mov (%rax), %rax;"
     "jmp spin_entry;"
     ".popsection");

void test_main(void)
{
    struct xen_trap_info ti[] = {
        { X86_EXC_PF, 0, __KERN_CS, _u(spin_entry) },
        { 0, 0, 0, 0 },
    };

    printk("Spinning on #PF at %#lx\n", (unsigned long)MARKER);

    if ( hypercall_set_trap_table(ti) )
        return xtf_error("Error: set_trap_table failed\n");

    spin_entry();
}

/*
 * Local variables:
 * mode: C
 * c-file-style: "BSD"
 * c-basic-offset: 4
 * tab-width: 4
 * indent-tabs-mode: nil
 * End:
 */
