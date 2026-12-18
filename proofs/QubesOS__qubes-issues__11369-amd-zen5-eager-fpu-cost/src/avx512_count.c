#include <immintrin.h>
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <time.h>

static inline uint64_t rdtsc(void)
{
    uint32_t lo, hi;

    __asm__ volatile ( "rdtsc" : "=a" (lo), "=d" (hi) );
    return lo | ((uint64_t)hi << 32);
}

__attribute__((target("avx512f"), noinline))
static uint64_t avx512_blocks_until(uint64_t end, int *sink)
{
    __m512i a = _mm512_set1_epi32(*sink | 1), b = _mm512_set1_epi32(3);
    uint64_t blocks = 0;

    while ( rdtsc() < end )
    {
        for ( int i = 0; i < 1024; i++ )
            a = _mm512_add_epi32(a, b);
        blocks++;
    }
    *sink = _mm512_reduce_add_epi32(a);
    return blocks;
}

int main(int argc, char **argv)
{
    long ms = argc > 1 ? atol(argv[1]) : 10000;
    struct timespec a, b;
    uint64_t t0, t1, tpm;
    long long ns;
    int sink = 1;

    clock_gettime(CLOCK_MONOTONIC_RAW, &a);
    t0 = rdtsc();
    do {
        clock_gettime(CLOCK_MONOTONIC_RAW, &b);
        ns = (b.tv_sec - a.tv_sec) * 1000000000LL + (b.tv_nsec - a.tv_nsec);
    } while ( ns < 200000000LL );
    t1 = rdtsc();
    tpm = (t1 - t0) * 1000000ULL / (uint64_t)ns;

    t0 = rdtsc();
    printf("AVX512COUNT ms=%ld blocks=%llu sink=%d\n", ms,
           (unsigned long long)avx512_blocks_until(t0 + tpm * (uint64_t)ms, &sink),
           sink);
    return 0;
}
