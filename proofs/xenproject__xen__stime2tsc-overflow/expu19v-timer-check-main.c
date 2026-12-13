
#include <xtf.h>

const char test_title[] = "EXP-U19-ver stime2tsc saturation & guest timer check";

#define VCPUOP_stop_periodic_timer   7
#define VCPUOP_set_singleshot_timer  8
#define VCPUOP_stop_singleshot_timer 9
struct my_vcpu_set_singleshot_timer {
    uint64_t timeout_abs_ns;
    uint32_t flags;
};

#define MSR_IA32_TSC_DEADLINE 0x000006e0U
#define APIC_LVTT             0x320U
#define APIC_TIMER_MODE_TDT   (2U << 17)
#define TDT_VEC               0x61U

static volatile unsigned int tdt_irqs;

#ifdef CONFIG_HVM
extern void tdt_isr(void);
asm (
    ".pushsection .text\n"
    ".globl tdt_isr\n"
    "tdt_isr:\n"
    "  push %rax\n"
    "  incl tdt_irqs(%rip)\n"
    "  mov $0xfee000b0, %eax\n"
    "  movl $0, (%rax)\n"
    "  pop %rax\n"
    "  iretq\n"
    ".popsection\n"
);
#endif

static uint64_t rdtsc_u64(void)
{
    uint32_t lo, hi;
    asm volatile ("rdtsc" : "=a" (lo), "=d" (hi));
    return ((uint64_t)hi << 32) | lo;
}

void test_main(void)
{
    /* Stop Xen's default 10ms periodic vCPU timer so the far-future timer can be the sole pCPU timer */
    long rc_stop_per = hypercall_vcpu_op(VCPUOP_stop_periodic_timer, 0, NULL);

    struct my_vcpu_set_singleshot_timer sst = {
        .timeout_abs_ns = 0x4000000080000000ULL,
        .flags = 0,
    };
    long rc1 = hypercall_vcpu_op(VCPUOP_set_singleshot_timer, 0, &sst);
    uint64_t t0 = rdtsc_u64();
    while ( rdtsc_u64() - t0 < 135000000ULL ) /* ~50 ms @ 2.7 GHz */
        hypercall_yield();
    uint64_t elapsed1 = rdtsc_u64() - t0;

    sst.timeout_abs_ns = 0x7ffffffffffffffeULL;
    long rc2 = hypercall_vcpu_op(VCPUOP_set_singleshot_timer, 0, &sst);
    t0 = rdtsc_u64();
    while ( rdtsc_u64() - t0 < 54000000ULL ) /* ~20 ms */
        hypercall_yield();

    sst.timeout_abs_ns = 0x7fffffffffffffffULL;
    long rc3 = hypercall_vcpu_op(VCPUOP_set_singleshot_timer, 0, &sst);
    long rc_stop = hypercall_vcpu_op(VCPUOP_stop_singleshot_timer, 0, NULL);

    printk("VCPUOP_set_singleshot_timer: stop_per=%ld rc1(0x4000..)=%ld elapsed1=%lu rc2(7ff..fe)=%ld rc3(STIME_MAX)=%ld stop=%ld\n",
           rc_stop_per, rc1, elapsed1, rc2, rc3, rc_stop);
    if ( rc1 != 0 || rc2 != 0 || rc3 != 0 || rc_stop != 0 )
        return xtf_failure("VCPUOP_set_singleshot_timer unexpected rc\n");

#ifdef CONFIG_HVM
    uint32_t eax, ebx, ecx, edx;
    cpuid(1, &eax, &ebx, &ecx, &edx);
    if ( ecx & (1U << 24) )
    {
        int arc = apic_init(APIC_MODE_XAPIC);
        if ( arc )
            return xtf_error("apic_init failed: %d\n", arc);

        pack_intr_gate(&idt[TDT_VEC], __KERN_CS, _u(&tdt_isr), 0, 0);
        apic_write(APIC_LVTT, APIC_TIMER_MODE_TDT | TDT_VEC);

        /* Far-future ~0ULL deadline (overflows stime2tsc on unpatched >=2 GHz Xen) */
        tdt_irqs = 0;
        wrmsr(MSR_IA32_TSC_DEADLINE, ~0ULL);
        t0 = rdtsc_u64();
        asm volatile ("sti");
        while ( rdtsc_u64() - t0 < 135000000ULL ) /* ~50 ms */
            hypercall_yield();
        asm volatile ("cli");
        wrmsr(MSR_IA32_TSC_DEADLINE, 0);
        if ( tdt_irqs != 0 )
            return xtf_failure("Far-future TSC-deadline fired prematurely (%u)\n", tdt_irqs);

        /* Normal short TSC-deadline delivery regression (~5M cycles) */
        tdt_irqs = 0;
        wrmsr(MSR_IA32_TSC_DEADLINE, rdtsc_u64() + 5000000ULL);
        t0 = rdtsc_u64();
        while ( !tdt_irqs && (rdtsc_u64() - t0 < 500000000ULL) )
            asm volatile ("sti; hlt; cli");
        wrmsr(MSR_IA32_TSC_DEADLINE, 0);
        printk("MSR_IA32_TSC_DEADLINE: far_future_irqs=0 short_irqs=%u\n", tdt_irqs);
        if ( tdt_irqs != 1 )
            return xtf_failure("Normal TSC-deadline interrupt did not fire (irqs=%u)\n", tdt_irqs);
    }
    else
        printk("CPUID TSC-Deadline bit not set\n");
#endif

    xtf_success("Success: EXP-U19-ver timer check passed\n");
}
