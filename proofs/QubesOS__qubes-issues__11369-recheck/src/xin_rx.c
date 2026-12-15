/*
 * xin_rx: sample XGETBV(ECX=1) & XCR0 in a loop and bin bit 2 (AVX state
 * in use) by time.  Benign measurement probe for recheck.
 *
 * The capture loop must execute no x87/SSE/AVX instruction, or a lazy-FPU
 * hypervisor restores this vCPU's own state and the reading stops showing
 * the previous vCPU's state.  Build it with -mgeneral-regs-only and check
 * the disassembly of capture() (see build.sh).
 *
 * Output (stdout, after capture):
 *   META ...                    run parameters, XCR0, first XINUSE
 *   BIN <ms> <reads> <avx>      per 1 ms bin: number of reads, reads with bit 2
 *   SW <ms> <avx_first>         per switch-in (gap > GAP_NS): first bit 2 seen
 *   SUMMARY ...
 */
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <time.h>

#define MAX_MS 120000u
#define MAX_SW 2000000u

static uint32_t bin_reads[MAX_MS];
static uint32_t bin_avx[MAX_MS];
static uint32_t sw_ms[MAX_SW];
static uint8_t sw_avx[MAX_SW];

static inline uint64_t rdtsc(void)
{
    uint32_t lo, hi;

    __asm__ volatile ( "rdtsc" : "=a" (lo), "=d" (hi) );
    return lo | ((uint64_t)hi << 32);
}

static inline uint64_t xgetbv(uint32_t idx)
{
    uint32_t lo, hi;

    __asm__ volatile ( "xgetbv" : "=a" (lo), "=d" (hi) : "c" (idx) );
    return lo | ((uint64_t)hi << 32);
}

struct result {
    uint64_t reads, avx_reads, switches, avx_switches, or_mask;
};

__attribute__((noinline))
static void capture(uint64_t tsc_per_ms, uint64_t gap_ticks, uint32_t ms,
                    struct result *r)
{
    uint64_t t0 = rdtsc(), prev = t0, end = t0 + tsc_per_ms * ms;
    uint64_t reads = 0, avx = 0, nsw = 0, avxsw = 0, ormask = 0;

    for ( ;; )
    {
        uint64_t t = rdtsc();
        uint64_t x = xgetbv(1);
        uint32_t b;
        uint64_t bit;

        if ( t >= end )
            break;
        b = (uint32_t)((t - t0) / tsc_per_ms);
        bit = (x >> 2) & 1;
        bin_reads[b]++;
        bin_avx[b] += (uint32_t)bit;
        reads++;
        avx += bit;
        ormask |= x;
        if ( t - prev > gap_ticks && nsw < MAX_SW )
        {
            sw_ms[nsw] = b;
            sw_avx[nsw] = (uint8_t)bit;
            nsw++;
            avxsw += bit;
        }
        prev = t;
    }
    r->reads = reads;
    r->avx_reads = avx;
    r->switches = nsw;
    r->avx_switches = avxsw;
    r->or_mask = ormask;
}

static uint64_t tsc_per_ms_calibrate(void)
{
    struct timespec a, b;
    uint64_t t0, t1;
    long long ns;

    clock_gettime(CLOCK_MONOTONIC_RAW, &a);
    t0 = rdtsc();
    do {
        clock_gettime(CLOCK_MONOTONIC_RAW, &b);
        ns = (b.tv_sec - a.tv_sec) * 1000000000LL + (b.tv_nsec - a.tv_nsec);
    } while ( ns < 200000000LL );
    t1 = rdtsc();
    return (t1 - t0) * 1000000ULL / (uint64_t)ns;
}

int main(int argc, char **argv)
{
    uint32_t ms = argc > 1 ? (uint32_t)strtoul(argv[1], NULL, 0) : 10000;
    uint64_t gap_ns = argc > 2 ? strtoull(argv[2], NULL, 0) : 50000;
    uint64_t tpm, gap;
    struct result r;
    uint64_t i;

    if ( ms == 0 || ms > MAX_MS )
    {
        fprintf(stderr, "usage: %s <ms 1..%u> [gap_ns]\n", argv[0], MAX_MS);
        return 2;
    }
    tpm = tsc_per_ms_calibrate();
    gap = tpm * gap_ns / 1000000ULL;
    printf("META ms=%u gap_ns=%llu tsc_per_ms=%llu xcr0=%#llx xinuse_start=%#llx\n",
           ms, (unsigned long long)gap_ns, (unsigned long long)tpm,
           (unsigned long long)xgetbv(0), (unsigned long long)xgetbv(1));
    fflush(stdout);

    capture(tpm, gap, ms, &r);

    for ( i = 0; i < ms; i++ )
        printf("BIN %llu %u %u\n", (unsigned long long)i, bin_reads[i],
               bin_avx[i]);
    for ( i = 0; i < r.switches; i++ )
        printf("SW %u %u\n", sw_ms[i], sw_avx[i]);
    printf("SUMMARY reads=%llu avx_reads=%llu switches=%llu avx_switches=%llu or_mask=%#llx\n",
           (unsigned long long)r.reads, (unsigned long long)r.avx_reads,
           (unsigned long long)r.switches, (unsigned long long)r.avx_switches,
           (unsigned long long)r.or_mask);
    return 0;
}
