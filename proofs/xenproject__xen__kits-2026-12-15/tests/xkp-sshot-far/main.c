#include <xtf.h>

const char test_title[] = "Single-shot vCPU timer set far in the future";

#define VCPUOP_stop_periodic_timer   7
#define VCPUOP_set_singleshot_timer  8

#define WRAPPED_DEADLINE_NS 1500000000ULL

struct sshot_timer {
    uint64_t timeout_abs_ns;
    uint32_t flags;
};

static uint64_t rdtsc64(void)
{
    uint32_t lo, hi;

    asm volatile ("rdtsc" : "=a" (lo), "=d" (hi));

    return ((uint64_t)hi << 32) | lo;
}

static uint64_t xen_system_time(int *tsc_shift, uint32_t *tsc_mul)
{
    const volatile struct vcpu_time_info *t = &shared_info.vcpu_info[0].time;
    uint32_t ver, mul;
    uint64_t delta, ns;
    int shift;

    do {
        ver = t->version;
        barrier();
        delta = rdtsc64() - t->tsc_timestamp;
        mul = t->tsc_to_system_mul;
        shift = t->tsc_shift;
        ns = t->system_time;
        barrier();
    } while ( (ver & 1) || ver != t->version );

    if ( shift >= 0 )
        delta <<= shift;
    else
        delta >>= -shift;

    *tsc_shift = shift;
    *tsc_mul = mul;

    return ns + (uint64_t)(((unsigned __int128)delta * mul) >> 32);
}

void test_main(void)
{
    struct sched_poll poll = { .nr_ports = 0 };
    struct sshot_timer set = { .flags = 0 };
    uint32_t tsc_mul;
    int tsc_shift;
    uint64_t now = xen_system_time(&tsc_shift, &tsc_mul);
    /*
     * Xen converts nanoseconds to TSC ticks with the reciprocal of the scale
     * the guest sees, which shifts left by 1 - tsc_shift bits.
     */
    unsigned int bits = 63 + tsc_shift;
    long rc_per, rc;

    printk("system time %lu ns, tsc_shift %d, tsc_to_system_mul %#x\n",
           now, tsc_shift, tsc_mul);

    if ( !now || bits >= 63 )
        return xtf_skip("Skip: no time info, or a TSC below 2 GHz (no timeout overflows)\n");

    set.timeout_abs_ns = now + (1ULL << bits) + WRAPPED_DEADLINE_NS;

    rc_per = hypercall_vcpu_op(VCPUOP_stop_periodic_timer, 0, NULL);
    rc = hypercall_vcpu_op(VCPUOP_set_singleshot_timer, 0, &set);

    printk("stop_periodic_timer rc=%ld, set_singleshot_timer(now + 2^%u ns + 1.5 s = %#lx) rc=%ld\n",
           rc_per, bits, set.timeout_abs_ns, rc);

    if ( rc )
        return xtf_error("Error: VCPUOP_set_singleshot_timer failed\n");

    printk("Blocking. The timer is now the only one this vCPU has queued.\n");

    for ( ;; )
        hypercall_sched_op(SCHEDOP_poll, &poll);
}
