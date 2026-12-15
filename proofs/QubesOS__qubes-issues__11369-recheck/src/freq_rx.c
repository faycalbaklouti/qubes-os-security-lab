/*
 * freq_rx: measure this core's clock in 1 ms bins with a dependent chain
 * of register adds (1 cycle each, no memory access).  Benign measurement
 * probe for recheck.  The TSC runs at a constant rate, so
 * adds per TSC tick * TSC MHz = core MHz.  Blocks that took more than
 * 4x the median time (vCPU descheduled) are left out of the bins.
 * With <burst> > 0 it runs <burst> blocks and then sleeps <sleep_us>, so
 * its own core stays mostly idle and its HWP request stays low; blocks then
 * run at any clock down to the lowest P-state, so only blocks longer than
 * 60 us (descheduled) are left out.
 *
 * Output: META ..., then "BIN <ms> <adds> <ticks> <dropped_blocks>".
 */
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <time.h>

#define MAX_MS 120000u
#define ADDS_PER_BLOCK 4000u

static uint64_t bin_adds[MAX_MS];
static uint64_t bin_ticks[MAX_MS];
static uint32_t bin_drop[MAX_MS];

static inline uint64_t rdtsc(void)
{
    uint32_t lo, hi;

    __asm__ volatile ( "rdtsc" : "=a" (lo), "=d" (hi) );
    return lo | ((uint64_t)hi << 32);
}

static inline uint64_t add_block(uint64_t x)
{
    for ( unsigned int i = 0; i < ADDS_PER_BLOCK / 40; i++ )
        __asm__ volatile (
            ".rept 40\n\t"
            "add $1, %0\n\t"
            ".endr"
            : "+r" (x) );
    return x;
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

static uint64_t median_block_ticks(void)
{
    uint64_t s[101], x = 0;

    for ( int i = 0; i < 101; i++ )
    {
        uint64_t t = rdtsc();

        x = add_block(x);
        s[i] = rdtsc() - t;
    }
    for ( int i = 1; i < 101; i++ )
        for ( int j = i; j > 0 && s[j - 1] > s[j]; j-- )
        {
            uint64_t tmp = s[j];

            s[j] = s[j - 1];
            s[j - 1] = tmp;
        }
    return s[50];
}

int main(int argc, char **argv)
{
    uint32_t ms = argc > 1 ? (uint32_t)strtoul(argv[1], NULL, 0) : 10000;
    uint32_t burst = argc > 2 ? (uint32_t)strtoul(argv[2], NULL, 0) : 0;
    long sleep_us = argc > 3 ? strtol(argv[3], NULL, 0) : 0;
    struct timespec nap = { .tv_sec = sleep_us / 1000000,
                            .tv_nsec = (sleep_us % 1000000) * 1000 };
    uint64_t tpm, med, limit, t0, end, x = 0, blocks = 0;
    struct timespec rt;

    if ( ms == 0 || ms > MAX_MS )
    {
        fprintf(stderr, "usage: %s <ms 1..%u>\n", argv[0], MAX_MS);
        return 2;
    }
    tpm = tsc_per_ms_calibrate();
    for ( int warm = 0; warm < 20000; warm++ )
        x = add_block(x);
    med = median_block_ticks();
    limit = burst ? tpm * 60 / 1000 : med * 4;

    clock_gettime(CLOCK_REALTIME, &rt);
    printf("META ms=%u tsc_per_ms=%llu adds_per_block=%u median_block_ticks=%llu drop_limit_ticks=%llu burst=%u sleep_us=%ld start_realtime=%lld.%09ld\n",
           ms, (unsigned long long)tpm, ADDS_PER_BLOCK,
           (unsigned long long)med, (unsigned long long)limit, burst,
           sleep_us, (long long)rt.tv_sec, rt.tv_nsec);
    fflush(stdout);

    t0 = rdtsc();
    end = t0 + tpm * ms;
    for ( ;; )
    {
        uint64_t a = rdtsc(), b, d;
        uint32_t bin;

        if ( a >= end )
            break;
        x = add_block(x);
        b = rdtsc();
        d = b - a;
        bin = (uint32_t)((a - t0) / tpm);
        if ( d > limit )
            bin_drop[bin]++;
        else
        {
            bin_adds[bin] += ADDS_PER_BLOCK;
            bin_ticks[bin] += d;
        }
        if ( burst && ++blocks % burst == 0 )
            nanosleep(&nap, NULL);
    }

    for ( uint32_t i = 0; i < ms; i++ )
        printf("BIN %u %llu %llu %u\n", i, (unsigned long long)bin_adds[i],
               (unsigned long long)bin_ticks[i], bin_drop[i]);
    printf("SUMMARY sink=%llu\n", (unsigned long long)x);
    return 0;
}
