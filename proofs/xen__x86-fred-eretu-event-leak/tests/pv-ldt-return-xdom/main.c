/**
 * @file tests/pv-ldt-return-xdom/main.c
 * @ref test-pv-ldt-return-xdom
 *
 * @page test-pv-ldt-return-xdom PV return to an LDT code segment, across domains
 *
 * Run next to @ref test-pv-pf-spin in another PV domain on the same
 * physical CPU.  This guest repeatedly drops its LDT shadow mapping (by
 * changing the LDT size) and returns to a user code segment in its
 * read-only LDT.  Xen has to map the LDT page and retry, so this guest must
 * never see a fault.
 *
 * A fault whose %%cr2 is the other domain's marker means Xen gave this guest
 * the event data of a page fault taken by another domain.
 *
 * @see tests/pv-ldt-return-xdom/main.c
 */
#include <xtf.h>

const char test_title[] = "PV return to an LDT code segment, across domains";

#define LDT_SEL ((0 << 3) | X86_SEL_LDT | 3)
#define MARKER  0x1dead0000000
#define ITERS   50000

static user_desc ldt[PAGE_SIZE / sizeof(user_desc)] __page_aligned_bss;

static bool seen;
static unsigned long seen_cr2;

void user_ret2kern(void);
asm (".pushsection .text.user, \"ax\", @progbits;"
     "user_ret2kern: int $" STR(X86_VEC_RET2KERN) ";"
     ".popsection");

bool do_unhandled_exception(struct cpu_regs *regs)
{
    if ( !(regs->cs & X86_SEL_LDT) )
        return false;

    seen = true;
    seen_cr2 = regs->entry_vector == X86_EXC_PF ? read_cr2() : ~0UL;

    regs->cs = __USER_CS;
    regs->ip = _u(user_ret2kern);

    return true;
}

static unsigned long user_nop(void)
{
    return 0;
}

static void set_ldt(unsigned int ents)
{
    mmuext_op_t op = {
        .cmd = MMUEXT_SET_LDT,
        .arg1.linear_addr = _u(ldt),
        .arg2.nr_ents = ents,
    };

    if ( hypercall_mmuext_op(&op, 1, NULL, DOMID_SELF) )
        panic("MMUEXT_SET_LDT failed\n");
}

void test_main(void)
{
    unsigned long nr_faults = 0, nr_zero = 0, nr_marker = 0, nr_other = 0;
    unsigned long other = 0;

    ldt[0] = (user_desc)INIT_GDTE(0, 0xfffff, SEG_ATTR_COMMON | SEG_ATTR_DPL3 |
                                  SEG_ATTR_CODE | SEG_ATTR_R | SEG_ATTR_L);

    if ( hypercall_update_va_mapping(_u(ldt),
                                     pte_from_virt(ldt, PF_SYM(AD, U, P)),
                                     UVMF_INVLPG) )
        return xtf_error("Error: can't remap the LDT page read-only\n");

    for ( unsigned int i = 0; i < ITERS; ++i )
    {
        set_ldt(1 + (i & 1));

        seen = false;
        exec_user_cs = LDT_SEL;
        exec_user(user_nop);
        exec_user_cs = __USER_CS;

        if ( !seen )
            continue;

        nr_faults++;
        if ( seen_cr2 == 0 )
            nr_zero++;
        else if ( seen_cr2 == MARKER )
            nr_marker++;
        else
        {
            nr_other++;
            other = seen_cr2;
        }
    }

    printk("  %u returns, %lu faults: cr2 0: %lu, cr2 = other domain's marker %#lx: %lu, other: %lu (last %p)\n",
           ITERS, nr_faults, nr_zero, (unsigned long)MARKER, nr_marker,
           nr_other, _p(other));

    if ( nr_marker )
        xtf_failure("Fail: got another domain's page-fault address as %%cr2\n");
    else if ( nr_faults )
        xtf_failure("Fail: fault on return to a valid LDT code segment\n");
    else
        xtf_success(NULL);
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
