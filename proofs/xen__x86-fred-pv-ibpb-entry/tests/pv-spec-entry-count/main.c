/**
 * @file tests/pv-spec-entry-count/main.c
 * @ref test-pv-spec-entry-count
 *
 * Makes a known number of PV entries into Xen (hypercalls through SYSCALL,
 * and #UD exceptions from user mode) between two console markers.  The
 * emulator counts the MSR writes Xen performs (MSR_SPEC_CTRL, MSR_PRED_CMD)
 * and stamps the running counts onto each console line, so the writes Xen
 * performs per PV entry can be read off between the markers.
 */
#include <xtf.h>

const char test_title[] = "PV64 entry count for speculative-mitigation MSR writes";

#define NR_HYPERCALLS 1000
#define NR_USER_UD    200

static volatile bool expect_ud;

static unsigned long __user_text user_ud(void)
{
    asm volatile ("lea 1f(%%rip), %%rdi;"
                  "mov %%rsp, %%rsi;"
                  "ud2a;"
                  "1:"
                  ::: "rdi", "rsi", "memory");

    return 0;
}

bool do_unhandled_exception(struct cpu_regs *regs)
{
    if ( expect_ud && regs->entry_vector == X86_EXC_UD )
    {
        regs->ip = regs->di;
        regs->_sp = regs->si;
        return true;
    }

    return false;
}

void test_main(void)
{
    unsigned int i;

    printk("VER MARK-HC-BEGIN %u hypercalls\n", NR_HYPERCALLS);
    for ( i = 0; i < NR_HYPERCALLS; i++ )
        hypercall_xen_version(XENVER_version, NULL);
    printk("VER MARK-HC-END\n");

    printk("VER MARK-UD-BEGIN %u user #UD\n", NR_USER_UD);
    expect_ud = true;
    for ( i = 0; i < NR_USER_UD; i++ )
        exec_user(user_ud);
    expect_ud = false;
    printk("VER MARK-UD-END\n");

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
