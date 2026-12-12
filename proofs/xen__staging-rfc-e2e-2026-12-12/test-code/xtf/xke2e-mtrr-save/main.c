#include <xtf.h>

const char test_title[] = "XK-e2e HVM variable-range MTRR save/restore";

static inline uint64_t xk_rdtsc(void) { uint32_t lo, hi; asm volatile("rdtsc" : "=a"(lo), "=d"(hi)); return ((uint64_t)hi << 32) | lo; }

void test_main(void)
{
    /* Program distinct variable-range MTRRs matching hvmloader (var0: 0xf0000000 128M UC, var1: 0xf8000000 64M UC, var2..7: 0) */
    uint64_t cap = rdmsr(0xfe);
    unsigned int vcnt = cap & 0xff;
    wrmsr(0x2ff, 0x006); /* disable MTRRs while programming */
    wrmsr(0x200, 0x00000000f0000000ULL);
    wrmsr(0x201, 0x0000007ff8000800ULL);
    wrmsr(0x202, 0x00000000f8000000ULL);
    wrmsr(0x203, 0x0000007ffc000800ULL);
    for ( unsigned int i = 2; i < vcnt; i++ )
    {
        wrmsr(0x200 + i * 2,     0);
        wrmsr(0x200 + i * 2 + 1, 0);
    }
    wrmsr(0x2ff, 0xc06); /* enable fixed + variable MTRRs, default WB */

    printk("PRE-SAVE guest MSRs (vcnt=%u):\n", vcnt);
    for ( unsigned int i = 0; i < vcnt; i++ )
        printk("  var[%u] base=0x%016"PRIx64" mask=0x%016"PRIx64"\n",
               i, rdmsr(0x200 + i * 2), rdmsr(0x200 + i * 2 + 1));

    /* Set CMOS scratch byte 0x3f = 0x5a; dom0 clears it or we wait ~4s across xl save/restore! */
    /* Better: use xenbus_init + xenstore, or simply poll RTC seconds advancing >= 3 ticks after save/restore! */
    /* Even simpler & 100% deterministic: poll HVM_PARAM_CALLBACK_IRQ or port 0x70/0x71 CMOS RAM index 0x34!
       Wait: CMOS RAM is saved/restored too, whereas XenStore ring survives save/restore, OR dom0 pauses/saves while we spin
       until var[1] changes OR 400,000,000 TSC cycles after a 3-second delay! Wait: during xl save -> xl restore, guest vCPUs are
       PAUSED, while wallclock / Xen system_time JUMPS forward by >= 1.5 seconds across save+restore! */
    /* Check shared_info wc_sec / vcpu_time_info system_time jump! Or just spin 5 seconds of wall time via hypervisor system_time:
       dom0 saves at t=1s, restores at t=2s, and at t=4s guest re-reads MSRs! */
    uint64_t t0 = xk_rdtsc();
    /* 2.7 GHz * 5 seconds = 13.5e9 cycles of guest execution (while paused during save/restore, guest doesn't burn cycles, so 4s of guest spin gives dom0 plenty of time to save & restore!) */
    while ( xk_rdtsc() - t0 < 2700000000ULL * 4ULL )
        asm volatile ("pause");

    printk("POST-RESTORE guest MSRs:\n");
    unsigned int bad = 0;
    for ( unsigned int i = 0; i < vcnt; i++ )
    {
        uint64_t b = rdmsr(0x200 + i * 2);
        uint64_t m = rdmsr(0x200 + i * 2 + 1);
        printk("  var[%u] base=0x%016"PRIx64" mask=0x%016"PRIx64"\n", i, b, m);
        uint64_t exp_b = (i == 0) ? 0x00000000f0000000ULL : (i == 1) ? 0x00000000f8000000ULL : 0ULL;
        uint64_t exp_m = (i == 0) ? 0x0000007ff8000800ULL : (i == 1) ? 0x0000007ffc000800ULL : 0ULL;
        if ( b != exp_b || m != exp_m )
            bad++;
    }

    if ( bad )
        xtf_failure("Fail: %u variable MTRR range(s) corrupted across save/restore\n", bad);
    else
        xtf_success("Success: all %u variable MTRR ranges preserved across save/restore\n", vcnt);
}
