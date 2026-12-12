#include <xtf.h>

const char test_title[] = "EXP-U4-02 Viridian STIMER overflow, stime2tsc livelock, and regression test";

#define HV_X64_MSR_TIME_REF_COUNT 0x40000020U
#define HV_X64_MSR_STIMER0_CONFIG 0x400000B0U
#define HV_X64_MSR_STIMER0_COUNT  0x400000B1U

#define STIMER_CFG_ENABLE      (1ULL << 0)
#define STIMER_CFG_PERIODIC    (1ULL << 1)
#define STIMER_CFG_LAZY        (1ULL << 2)
#define STIMER_CFG_DIRECT      (1ULL << 12)
#define STIMER_VEC             0x60U
#define STIMER_CFG_VEC         ((uint64_t)STIMER_VEC << 4)

static volatile uint64_t stimer_irqs;

extern void stimer_isr(void);
asm (
    ".pushsection .text\n"
    ".globl stimer_isr\n"
    "stimer_isr:\n"
    "  push %rax\n"
    "  incq stimer_irqs(%rip)\n"
    "  mov $0xfee000b0, %eax\n"
    "  movl $0, (%rax)\n"
    "  pop %rax\n"
    "  iretq\n"
    ".popsection\n"
);

static uint64_t tref(void) { return rdmsr(HV_X64_MSR_TIME_REF_COUNT); }

static bool wait_periodic_ticks(unsigned int want, uint64_t period_ticks, const char *label)
{
    stimer_irqs = 0;
    wrmsr(HV_X64_MSR_STIMER0_CONFIG, 0);
    wrmsr(HV_X64_MSR_STIMER0_COUNT, period_ticks);
    wrmsr(HV_X64_MSR_STIMER0_CONFIG, STIMER_CFG_ENABLE | STIMER_CFG_PERIODIC | STIMER_CFG_DIRECT | STIMER_CFG_VEC);

    uint64_t start = tref();
    while ( stimer_irqs < want )
    {
        asm volatile ("sti; hlt; cli");
        if ( tref() - start > 20000000ULL ) /* 2s timeout */
            break;
    }
    wrmsr(HV_X64_MSR_STIMER0_CONFIG, 0);
    printk("%s: received %lu periodic interrupts (want >= %u)\n",
           label, (unsigned long)stimer_irqs, want);
    return stimer_irqs >= want;
}

void test_main(void)
{
    int rc = apic_init(APIC_MODE_XAPIC);
    if ( rc )
        return xtf_error("apic_init failed: %d\n", rc);

    pack_intr_gate(&idt[STIMER_VEC], __KERN_CS, _u(&stimer_isr), 0, 0);

    if ( !wait_periodic_ticks(5, 50000ULL, "Pre-edge normal periodic STIMER (5ms)") )
        return xtf_failure("Normal periodic STIMER delivery failed before edge cases\n");

    printk("Testing edge case 1: periodic STIMER count=0x8000000000000000ULL\n");
    wrmsr(HV_X64_MSR_STIMER0_COUNT, 0x8000000000000000ULL);
    wrmsr(HV_X64_MSR_STIMER0_CONFIG, STIMER_CFG_ENABLE | STIMER_CFG_PERIODIC | STIMER_CFG_LAZY | STIMER_CFG_DIRECT | STIMER_CFG_VEC);
    uint64_t t0 = tref();
    while ( tref() - t0 < 200000ULL ) /* 20ms - confirms no APIC timer livelock */
        hypercall_yield();
    wrmsr(HV_X64_MSR_STIMER0_CONFIG, 0);
    printk("Edge case 1 survived cleanly.\n");

    printk("Testing edge case 2: periodic STIMER count=0x00a3d70a3d70a3d8ULL (stime2tsc boundary)\n");
    wrmsr(HV_X64_MSR_STIMER0_COUNT, 0x00a3d70a3d70a3d8ULL);
    wrmsr(HV_X64_MSR_STIMER0_CONFIG, STIMER_CFG_ENABLE | STIMER_CFG_PERIODIC | STIMER_CFG_LAZY | STIMER_CFG_DIRECT | STIMER_CFG_VEC);
    t0 = tref();
    while ( tref() - t0 < 300000ULL ) /* 30ms */
        hypercall_yield();
    wrmsr(HV_X64_MSR_STIMER0_CONFIG, 0);
    printk("Edge case 2 survived cleanly.\n");

    printk("Testing edge case 3: one-shot STIMER count=0x8000000000000000ULL\n");
    stimer_irqs = 0;
    wrmsr(HV_X64_MSR_STIMER0_COUNT, 0x8000000000000000ULL);
    wrmsr(HV_X64_MSR_STIMER0_CONFIG, STIMER_CFG_ENABLE | STIMER_CFG_DIRECT | STIMER_CFG_VEC);
    t0 = tref();
    asm volatile ("sti");
    while ( tref() - t0 < 200000ULL ) /* 20ms */
        hypercall_yield();
    asm volatile ("cli");
    wrmsr(HV_X64_MSR_STIMER0_CONFIG, 0);
    printk("Edge case 3 survived cleanly (premature irqs=%lu).\n", (unsigned long)stimer_irqs);
    if ( stimer_irqs != 0 )
        return xtf_failure("One-shot STIMER with count=0x8000000000000000 fired prematurely!\n");

    printk("Testing edge case 4: non-lazy periodic STIMER count=1\n");
    stimer_irqs = 0;
    wrmsr(HV_X64_MSR_STIMER0_COUNT, 1ULL);
    wrmsr(HV_X64_MSR_STIMER0_CONFIG, STIMER_CFG_ENABLE | STIMER_CFG_PERIODIC | STIMER_CFG_DIRECT | STIMER_CFG_VEC);
    t0 = tref();
    asm volatile ("sti");
    while ( tref() - t0 < 200000ULL ) /* 20ms */
        hypercall_yield();
    asm volatile ("cli");
    wrmsr(HV_X64_MSR_STIMER0_CONFIG, 0);
    printk("Edge case 4 survived cleanly (irqs=%lu).\n", (unsigned long)stimer_irqs);

    if ( !wait_periodic_ticks(5, 50000ULL, "Post-edge normal periodic STIMER (5ms)") )
        return xtf_failure("Normal periodic STIMER delivery failed after edge cases\n");

    xtf_success("Success: all Viridian STIMER edge cases and periodic regressions passed\n");
}
