/**
 * @file tests/pv-ldt-return/main.c
 * @ref test-pv-ldt-return
 *
 * @page test-pv-ldt-return PV return to an LDT code segment
 *
 * Xen maps a PV guest's LDT lazily.  When the return to the guest loads %%cs
 * from an LDT page that isn't mapped yet, Xen has to map it and retry without
 * the guest seeing a fault.
 *
 * Phase 1 (control): the LDT page stays writable, so Xen can't use it and
 * reflects a @#PF whose %%cr2 is the LDT's own address.
 *
 * Phase 2: the LDT page is read-only, so the return must succeed without any
 * fault reaching the guest.
 *
 * A @#PF with any other %%cr2 means the fault address got lost on the
 * return-to-guest path.
 *
 * @see tests/pv-ldt-return/main.c
 */
#include <xtf.h>

const char test_title[] = "PV return to an LDT code segment";

#define LDT_SEL ((0 << 3) | X86_SEL_LDT | 3)

static user_desc ldt[PAGE_SIZE / sizeof(user_desc)] __page_aligned_bss;

static bool seen;
static unsigned int seen_vec, seen_ec;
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
    seen_vec = regs->entry_vector;
    seen_ec = regs->error_code;
    seen_cr2 = regs->entry_vector == X86_EXC_PF ? read_cr2() : 0;

    regs->cs = __USER_CS;
    regs->ip = _u(user_ret2kern);

    return true;
}

static unsigned long user_nop(void)
{
    return 0;
}

static bool run_on_ldt_cs(void)
{
    mmuext_op_t op = {
        .cmd = MMUEXT_SET_LDT,
        .arg1.linear_addr = _u(ldt),
        .arg2.nr_ents = 1,
    };

    seen = false;

    if ( hypercall_mmuext_op(&op, 1, NULL, DOMID_SELF) )
    {
        xtf_error("Error: MMUEXT_SET_LDT failed\n");
        return false;
    }

    exec_user_cs = LDT_SEL;
    exec_user(user_nop);
    exec_user_cs = __USER_CS;

    return true;
}

static void report(void)
{
    printk("  vec %u, ec %#x, cr2 %p (LDT at %p)\n",
           seen_vec, seen_ec, _p(seen_cr2), ldt);
}

void test_main(void)
{
    ldt[0] = (user_desc)INIT_GDTE(0, 0xfffff, SEG_ATTR_COMMON | SEG_ATTR_DPL3 |
                                  SEG_ATTR_CODE | SEG_ATTR_R | SEG_ATTR_L);

    printk("Phase 1: writable LDT page\n");
    if ( !run_on_ldt_cs() )
        return;

    if ( !seen )
        return xtf_error("Error: no fault with a writable LDT page\n");

    report();
    if ( seen_vec != X86_EXC_PF || (seen_cr2 & PAGE_MASK) != _u(ldt) )
        xtf_failure("Fail: control fault doesn't carry the LDT address\n");

    printk("Phase 2: read-only LDT page\n");
    if ( hypercall_update_va_mapping(_u(ldt),
                                     pte_from_virt(ldt, PF_SYM(AD, U, P)),
                                     UVMF_INVLPG) )
        return xtf_error("Error: can't remap the LDT page read-only\n");

    if ( !run_on_ldt_cs() )
        return;

    if ( seen )
    {
        report();
        xtf_failure("Fail: fault on return to a valid LDT code segment\n");
    }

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
