#include <xtf.h>

const char test_title[] = "EXP-U4-02 Viridian STIMER stime2tsc release-build check";

#define HV_X64_MSR_TIME_REF_COUNT 0x40000020U
#define HV_X64_MSR_STIMER0_CONFIG 0x400000B0U
#define HV_X64_MSR_STIMER0_COUNT  0x400000B1U

#define STIMER_CFG_ENABLE      (1ULL << 0)
#define STIMER_CFG_PERIODIC    (1ULL << 1)
#define STIMER_CFG_LAZY        (1ULL << 2)
#define STIMER_CFG_DIRECT      (1ULL << 12)
#define STIMER_VEC             0x60U
#define STIMER_CFG_VEC         ((uint64_t)STIMER_VEC << 4)

void test_main(void)
{
    int rc = apic_init(APIC_MODE_XAPIC);
    if ( rc )
        return xtf_error("apic_init failed: %d\n", rc);

    uint64_t t0 = rdmsr(HV_X64_MSR_TIME_REF_COUNT);
    /*
     * 0x00a3d70a3d70a3d8ULL * 100 = 0x4000000000000020 ns (~146 years).
     * Positive in int64_t (passes ASSERT(expiration - now > 0)),
     * but overflows scale_delta() << 2 in stime2tsc() on 2-4 GHz CPUs.
     */
    printk("Writing periodic STIMER0 count=0x00a3d70a3d70a3d8ULL (t0=%lu)\n", (unsigned long)t0);
    wrmsr(HV_X64_MSR_STIMER0_COUNT, 0x00a3d70a3d70a3d8ULL);
    wrmsr(HV_X64_MSR_STIMER0_CONFIG,
          STIMER_CFG_ENABLE | STIMER_CFG_PERIODIC | STIMER_CFG_LAZY | STIMER_CFG_DIRECT | STIMER_CFG_VEC);

    /* Wait ~50ms via TIME_REF_COUNT to let Xen timer_softirq_action() reprogram the APIC timer */
    uint64_t t1 = rdmsr(HV_X64_MSR_TIME_REF_COUNT);
    while ( rdmsr(HV_X64_MSR_TIME_REF_COUNT) - t1 < 500000ULL )
        hypercall_yield();

    wrmsr(HV_X64_MSR_STIMER0_CONFIG, 0);
    printk("Completed 50ms wait cleanly (dt=%lu ticks)\n",
           (unsigned long)(rdmsr(HV_X64_MSR_TIME_REF_COUNT) - t1));
    xtf_success("Success: no APIC timer livelock on large STIMER count\n");
}
