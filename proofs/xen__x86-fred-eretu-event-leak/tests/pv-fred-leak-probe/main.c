#include <xtf.h>

const char test_title[] = "Independent verifier: PV ERETU #PF stale event-data probe";

#define LDT_SEL ((0 << 3) | X86_SEL_LDT | 3)
#define ITERS   250000
#define MAX_SEEN 32

static user_desc ldt[PAGE_SIZE / sizeof(user_desc)] __page_aligned_bss;
static bool seen;
static unsigned long seen_cr2;

struct addr_slot {
    unsigned long addr;
    unsigned long count;
};
static struct addr_slot slots[MAX_SEEN];
static unsigned int nr_slots;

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

static void record_nonzero(unsigned long val)
{
    for ( unsigned int i = 0; i < nr_slots; ++i )
    {
        if ( slots[i].addr == val )
        {
            slots[i].count++;
            return;
        }
    }
    if ( nr_slots < MAX_SEEN )
    {
        slots[nr_slots].addr = val;
        slots[nr_slots].count = 1;
        nr_slots++;
    }
}

void test_main(void)
{
    unsigned long nr_faults = 0, nr_zero = 0, nr_nonzero = 0;

    ldt[0] = (user_desc)INIT_GDTE(0, 0xfffff, SEG_ATTR_COMMON | SEG_ATTR_DPL3 |
                                  SEG_ATTR_CODE | SEG_ATTR_R | SEG_ATTR_L);

    if ( hypercall_update_va_mapping(_u(ldt),
                                     pte_from_virt(ldt, PF_SYM(AD, U, P)),
                                     UVMF_INVLPG) )
        return xtf_error("Error: can't remap LDT read-only\n");

    for ( unsigned int i = 0; i < ITERS; ++i )
    {
        mmuext_op_t op = {
            .cmd = MMUEXT_SET_LDT,
            .arg1.linear_addr = _u(ldt),
            .arg2.nr_ents = 1 + (i & 1),
        };
        if ( hypercall_mmuext_op(&op, 1, NULL, DOMID_SELF) )
            panic("MMUEXT_SET_LDT failed\n");

        seen = false;
        exec_user_cs = LDT_SEL;
        exec_user(user_nop);
        exec_user_cs = __USER_CS;

        if ( !seen )
            continue;

        nr_faults++;
        if ( seen_cr2 == 0 )
            nr_zero++;
        else
        {
            nr_nonzero++;
            record_nonzero(seen_cr2);
        }
    }

    printk("  %u returns, %lu faults: cr2==0: %lu, cr2!=0: %lu (%u distinct)\n",
           ITERS, nr_faults, nr_zero, nr_nonzero, nr_slots);
    for ( unsigned int i = 0; i < nr_slots; ++i )
        printk("    leaked[%u]: cr2=%p count=%lu\n",
               i, _p(slots[i].addr), slots[i].count);

    if ( nr_nonzero )
        xtf_failure("Fail: leaked non-zero stale event data across contexts\n");
    else if ( nr_faults )
        xtf_failure("Fail: spurious fault on valid LDT return\n");
    else
        xtf_success(NULL);
}
