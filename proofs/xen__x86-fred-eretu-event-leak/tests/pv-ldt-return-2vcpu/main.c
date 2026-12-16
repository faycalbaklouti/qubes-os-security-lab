/**
 * @file tests/pv-ldt-return-2vcpu/main.c
 * @ref test-pv-ldt-return-2vcpu
 *
 * @page test-pv-ldt-return-2vcpu PV return to an LDT code segment, two vCPUs
 *
 * vCPU1 spins on a page fault at a marker address and never makes a
 * hypercall, so the last event it takes into Xen is almost always that fault.
 *
 * vCPU0 repeatedly drops its LDT shadow mapping (by changing the LDT size)
 * and returns to a user code segment in its read-only LDT.  Xen has to map
 * the LDT page and retry, so vCPU0 must never see a fault.
 *
 * With both vCPUs on one physical CPU, vCPU0 is sometimes descheduled between
 * its iret hypercall and the return to the guest.  A fault on vCPU0 whose
 * %%cr2 is the marker means Xen gave vCPU0 the event data of vCPU1's page
 * fault.
 *
 * Needs a PV domain with two vCPUs on a single physical CPU.
 *
 * @see tests/pv-ldt-return-2vcpu/main.c
 */
#include <xtf.h>

const char test_title[] = "PV return to an LDT code segment, two vCPUs";

#define LDT_SEL ((0 << 3) | X86_SEL_LDT | 3)
#define MARKER  0x5ec7e7000000
#define ITERS   20000

static user_desc ldt[PAGE_SIZE / sizeof(user_desc)] __page_aligned_bss;
uint8_t vcpu1_stack[PAGE_SIZE] __page_aligned_bss;
unsigned long vcpu1_faults;
static xen_vcpu_guest_context_t vcpu1_ctx;

static bool seen;
static unsigned long seen_cr2;

void vcpu1_entry(void);
asm (".pushsection .text, \"ax\", @progbits;"
     "vcpu1_entry:"
     "lea vcpu1_stack + " STR(PAGE_SIZE) "(%rip), %rsp;"
     "lock incq vcpu1_faults(%rip);"
     "movabs $" STR(MARKER) ", %rax;"
     "mov (%rax), %rax;"
     "jmp vcpu1_entry;"
     ".popsection");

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

static bool start_vcpu1(void)
{
    int rc;

    vcpu1_ctx.flags = VGCF_IN_KERNEL;
    vcpu1_ctx.user_regs.rip = _u(vcpu1_entry);
    vcpu1_ctx.user_regs.rsp = _u(vcpu1_stack) + PAGE_SIZE;
    vcpu1_ctx.user_regs.cs = __KERN_CS | 3;
    vcpu1_ctx.user_regs.ss = __KERN_DS | 3;
    vcpu1_ctx.user_regs.rflags = X86_EFLAGS_MBS;
    vcpu1_ctx.trap_ctxt[X86_EXC_PF] = (struct xen_trap_info){
        X86_EXC_PF, 0, __KERN_CS, _u(vcpu1_entry),
    };
    vcpu1_ctx.kernel_ss = __KERN_DS | 3;
    vcpu1_ctx.kernel_sp = _u(vcpu1_stack) + PAGE_SIZE;
    vcpu1_ctx.ctrlreg[3] = read_cr3();
    vcpu1_ctx.event_callback_eip = _u(vcpu1_entry);
    vcpu1_ctx.failsafe_callback_eip = _u(vcpu1_entry);
    vcpu1_ctx.syscall_callback_eip = _u(vcpu1_entry);

    shared_info.vcpu_info[1].evtchn_upcall_mask = 1;

    rc = hypercall_vcpu_op(VCPUOP_initialise, 1, &vcpu1_ctx);
    if ( rc )
    {
        xtf_error("Error: VCPUOP_initialise failed: %d\n", rc);
        return false;
    }

    rc = hypercall_vcpu_op(VCPUOP_up, 1, NULL);
    if ( rc )
    {
        xtf_error("Error: VCPUOP_up failed: %d\n", rc);
        return false;
    }

    for ( unsigned int i = 0; i < 1000 && !ACCESS_ONCE(vcpu1_faults); ++i )
        hypercall_yield();

    if ( !ACCESS_ONCE(vcpu1_faults) )
    {
        xtf_error("Error: vCPU1 didn't run\n");
        return false;
    }

    return true;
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

    if ( !start_vcpu1() )
        return;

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

    printk("  %u returns, %lu faults: cr2 0: %lu, cr2 = vCPU1 marker %#lx: %lu, other: %lu (last %p)\n",
           ITERS, nr_faults, nr_zero, (unsigned long)MARKER, nr_marker,
           nr_other, _p(other));
    printk("  vCPU1 page faults: %lu\n", ACCESS_ONCE(vcpu1_faults));

    if ( nr_marker )
        xtf_failure("Fail: vCPU0 got vCPU1's page-fault address as %%cr2\n");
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
