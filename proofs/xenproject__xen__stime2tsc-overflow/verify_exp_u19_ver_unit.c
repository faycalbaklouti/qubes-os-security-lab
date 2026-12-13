
#include <assert.h>
#include <inttypes.h>
#include <stdbool.h>
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>

/* ---- EXP-U19-02: exact Xen x86/time.c scale_delta / scale_reciprocal / stime2tsc ---- */
struct time_scale {
    int shift;
    uint32_t mul_frac;
};

static uint64_t xen_scale_delta(uint64_t delta, const struct time_scale *scale)
{
    if ( scale->shift < 0 )
        delta >>= -scale->shift;
    else
        delta <<= scale->shift;
    unsigned __int128 prod = (unsigned __int128)delta * scale->mul_frac;
    return (uint64_t)(prod >> 32);
}

static struct time_scale xen_set_time_scale(uint64_t ticks_per_sec)
{
    struct time_scale s;
    int shift = 0;
    uint64_t tps64 = ticks_per_sec;
    uint32_t tps32;

    while ( tps64 > (1000000000ULL * 2) ) { tps64 >>= 1; shift--; }
    while ( tps64 < 1000000000ULL )       { tps64 <<= 1; shift++; }
    tps32 = (uint32_t)tps64;
    s.shift = shift;
    s.mul_frac = (uint32_t)(((unsigned __int128)1000000000ULL << 32) / tps32);
    return s;
}

static struct time_scale xen_scale_reciprocal(struct time_scale scale)
{
    struct time_scale r;
    uint32_t dividend = 0x80000000U;
    r.shift = 1 - scale.shift;
    while ( dividend >= scale.mul_frac ) {
        dividend >>= 1;
        r.shift++;
    }
    r.mul_frac = (uint32_t)(((unsigned __int128)dividend << 32) / scale.mul_frac);
    return r;
}

static uint64_t stime2tsc_stock(int64_t stime, int64_t local_stime, uint64_t local_tsc,
                                struct time_scale tsc_scale)
{
    int64_t stime_delta = stime - local_stime;
    uint64_t delta = 0;
    if ( stime_delta > 0 ) {
        struct time_scale sys_to_tsc = xen_scale_reciprocal(tsc_scale);
        delta = xen_scale_delta((uint64_t)stime_delta, &sys_to_tsc);
    }
    return local_tsc + delta;
}

static uint64_t stime2tsc_patched(int64_t stime, int64_t local_stime, uint64_t local_tsc,
                                  struct time_scale tsc_scale)
{
    if ( stime <= local_stime )
        return local_tsc;
    uint64_t delta = (uint64_t)stime - (uint64_t)local_stime;
    struct time_scale sys_to_tsc = xen_scale_reciprocal(tsc_scale);
    if ( sys_to_tsc.shift > 0 &&
         (sys_to_tsc.shift >= 64 ||
          delta >= (1ULL << (64 - sys_to_tsc.shift))) )
        return ~0ULL;
    delta = xen_scale_delta(delta, &sys_to_tsc);
    if ( local_tsc > ~0ULL - delta )
        return ~0ULL;
    return local_tsc + delta;
}

static void test_stime2tsc(void)
{
    const uint64_t freqs[] = { 2100000000ULL, 2700000000ULL, 3500000000ULL, 4500000000ULL, 6000000000ULL };
    int64_t local_stime = 100000000000LL; /* 100 s */
    uint64_t local_tsc  = 270000000000ULL;

    for ( size_t i = 0; i < sizeof(freqs) / sizeof(freqs[0]); i++ ) {
        struct time_scale tsc_scale = xen_set_time_scale(freqs[i]);
        struct time_scale s2t = xen_scale_reciprocal(tsc_scale);
        assert(s2t.shift >= 2);
        uint64_t boundary = 1ULL << (64 - s2t.shift);
        int64_t bad_stime = local_stime + (int64_t)(boundary + 0x20ULL);

        uint64_t stock_val = stime2tsc_stock(bad_stime, local_stime, local_tsc, tsc_scale);
        uint64_t patch_val = stime2tsc_patched(bad_stime, local_stime, local_tsc, tsc_scale);
        printf("freq=%.2fGHz shift=%+d boundary=%#" PRIx64 " stock_tsc=%#" PRIx64 " (delta=%+" PRId64 ") patched_tsc=%#" PRIx64 "\n",
               (double)freqs[i] / 1e9, s2t.shift, boundary,
               stock_val, (int64_t)(stock_val - local_tsc), patch_val);
        /* Stock wraps to tiny delta (< 1000 ticks), while patched saturates to ~0ULL */
        assert(stock_val - local_tsc < 1000ULL);
        assert(patch_val == ~0ULL);

        /* Normal 5 ms delta matches stock exactly */
        int64_t normal_stime = local_stime + 5000000LL;
        assert(stime2tsc_stock(normal_stime, local_stime, local_tsc, tsc_scale) ==
               stime2tsc_patched(normal_stime, local_stime, local_tsc, tsc_scale));

        /* Past and INT64_MIN stime never overflow subtraction */
        assert(stime2tsc_patched(local_stime - 1, local_stime, local_tsc, tsc_scale) == local_tsc);
        assert(stime2tsc_patched(INT64_MIN, local_stime, local_tsc, tsc_scale) == local_tsc);
    }
    /* TSC addition saturation when local_tsc is near UINT64_MAX */
    struct time_scale ts27 = xen_set_time_scale(2700000000ULL);
    assert(stime2tsc_patched(local_stime + 1000000000LL, local_stime, ~0ULL - 100ULL, ts27) == ~0ULL);
}

/* ---- EXP-U19-05: inject_event validator + VMX/SVM exception switch ---- */
#define XEN_DMOP_EVENT_ext_int    0
#define XEN_DMOP_EVENT_nmi        2
#define XEN_DMOP_EVENT_hw_exc     3
#define XEN_DMOP_EVENT_sw_int     4
#define XEN_DMOP_EVENT_pri_sw_exc 5
#define XEN_DMOP_EVENT_sw_exc     6
#define X86_EXC_DB  1
#define X86_EXC_NMI 2
#define X86_EXC_BP  3
#define X86_EXC_OF  4
#define X86_EXC_UD  6
#define X86_EXC_GP  13
#define X86_EXC_PF  14
#define X86_EVENT_NO_EC (~0U)
#define X86_EXC_HAVE_EC ((1u << 8) | (1u << 10) | (1u << 11) | (1u << 12) | \
                         (1u << 13) | (1u << 14) | (1u << 17) | (1u << 21) | \
                         (1u << 29) | (1u << 30))

static int validate_inject_event(uint8_t type, uint8_t vector, uint32_t error_code)
{
    bool has_ec;
    switch ( type ) {
    case XEN_DMOP_EVENT_ext_int:
    case XEN_DMOP_EVENT_sw_int:
        break;
    case XEN_DMOP_EVENT_nmi:
        if ( vector != X86_EXC_NMI ) return -22;
        break;
    case XEN_DMOP_EVENT_hw_exc:
        if ( vector >= 32 || vector == X86_EXC_NMI ) return -22;
        break;
    case XEN_DMOP_EVENT_pri_sw_exc:
        if ( vector != X86_EXC_DB ) return -22;
        break;
    case XEN_DMOP_EVENT_sw_exc:
        if ( vector != X86_EXC_BP && vector != X86_EXC_OF ) return -22;
        break;
    default:
        return -22;
    }
    has_ec = (type == XEN_DMOP_EVENT_hw_exc && (X86_EXC_HAVE_EC & (1u << vector)));
    if ( has_ec ? (error_code != (uint16_t)error_code) : (error_code != X86_EVENT_NO_EC) )
        return -22;
    return 0;
}

static bool vmx_switch_hits_pf_assert(uint8_t type, uint8_t vector, bool patched)
{
    int mask = patched ? -(type == XEN_DMOP_EVENT_sw_int || type == XEN_DMOP_EVENT_ext_int)
                       : -(type == XEN_DMOP_EVENT_sw_int);
    int sw = (int)vector | mask;
    return (sw == X86_EXC_PF) && (type != XEN_DMOP_EVENT_hw_exc);
}

static void test_inject_event(void)
{
    /* Cases EXP-U19's original patch missed */
    assert(validate_inject_event(XEN_DMOP_EVENT_pri_sw_exc, X86_EXC_PF, X86_EVENT_NO_EC) == -22);
    assert(validate_inject_event(XEN_DMOP_EVENT_sw_exc, X86_EXC_PF, X86_EVENT_NO_EC) == -22);
    assert(validate_inject_event(XEN_DMOP_EVENT_hw_exc, X86_EXC_NMI, X86_EVENT_NO_EC) == -22);
    /* ext_int vec 14 is valid (legacy real-mode IRQ 6) and must NOT hit PF ASSERT after VMX/SVM fix */
    assert(validate_inject_event(XEN_DMOP_EVENT_ext_int, X86_EXC_PF, X86_EVENT_NO_EC) == 0);
    assert(vmx_switch_hits_pf_assert(XEN_DMOP_EVENT_ext_int, X86_EXC_PF, false) == true);
    assert(vmx_switch_hits_pf_assert(XEN_DMOP_EVENT_ext_int, X86_EXC_PF, true) == false);
    /* Valid events */
    assert(validate_inject_event(XEN_DMOP_EVENT_hw_exc, X86_EXC_UD, X86_EVENT_NO_EC) == 0);
    assert(validate_inject_event(XEN_DMOP_EVENT_hw_exc, X86_EXC_GP, 0) == 0);
    assert(validate_inject_event(XEN_DMOP_EVENT_hw_exc, X86_EXC_PF, 4) == 0);
    assert(validate_inject_event(XEN_DMOP_EVENT_pri_sw_exc, X86_EXC_DB, X86_EVENT_NO_EC) == 0);
    assert(validate_inject_event(XEN_DMOP_EVENT_sw_exc, X86_EXC_BP, X86_EVENT_NO_EC) == 0);
    assert(validate_inject_event(XEN_DMOP_EVENT_nmi, X86_EXC_NMI, X86_EVENT_NO_EC) == 0);
}

int main(void)
{
    test_stime2tsc();
    test_inject_event();
    printf("UNIT_ASAN_UBSAN_VER_PASS: stime2tsc wrap->saturate and inject_event checks passed (rc=0)\n");
    return 0;
}
