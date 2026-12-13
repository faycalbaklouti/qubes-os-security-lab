
#include <xtf.h>

const char test_title[] = "EXP-U19-ver stock timer reachability check (non-hanging on CPU 0)";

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

void test_main(void)
{
    /* Prove unprivileged default guest can submit 0x4000000080000000ULL (rc=0) and cancel safely */
    struct my_vcpu_set_singleshot_timer sst = {
        .timeout_abs_ns = 0x4000000080000000ULL,
        .flags = 0,
    };
    long rc_set = hypercall_vcpu_op(VCPUOP_set_singleshot_timer, 0, &sst);
    long rc_stop = hypercall_vcpu_op(VCPUOP_stop_singleshot_timer, 0, NULL);
    printk("STOCK_REACH_VCPUOP: set(0x4000000080000000)=%ld stop=%ld\n", rc_set, rc_stop);
    if ( rc_set != 0 || rc_stop != 0 )
        return xtf_failure("VCPUOP_set_singleshot_timer rejected: set=%ld stop=%ld\n", rc_set, rc_stop);

#ifdef CONFIG_HVM
    uint32_t eax, ebx, ecx, edx;
    cpuid(1, &eax, &ebx, &ecx, &edx);
    printk("STOCK_REACH_CPUID_TDT: ecx_bit24=%u\n", (ecx >> 24) & 1U);
    if ( ecx & (1U << 24) ) {
        int arc = apic_init(APIC_MODE_XAPIC);
        if ( arc )
            return xtf_error("apic_init failed: %d\n", arc);
        apic_write(APIC_LVTT, APIC_TIMER_MODE_TDT | TDT_VEC);
        wrmsr(MSR_IA32_TSC_DEADLINE, ~0ULL);
        wrmsr(MSR_IA32_TSC_DEADLINE, 0);
        printk("STOCK_REACH_MSR_TDT: wrmsr(~0ULL) accepted and disarmed cleanly\n");
    }
#endif
    xtf_success("Success: unprivileged default guest timer reachability confirmed\n");
}
