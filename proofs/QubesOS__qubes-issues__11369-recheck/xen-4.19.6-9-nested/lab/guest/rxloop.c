#include <stdint.h>

static inline uint64_t rdtsc(void)
{
    uint32_t lo, hi;
    __asm__ volatile("rdtsc" : "=a"(lo), "=d"(hi));
    return ((uint64_t)hi << 32) | lo;
}

static inline uint64_t xgetbv(uint32_t ecx)
{
    uint32_t lo, hi;
    __asm__ volatile("xgetbv" : "=a"(lo), "=d"(hi) : "c"(ecx));
    return ((uint64_t)hi << 32) | lo;
}

void rx_measure(uint64_t window_cycles, unsigned int nwin,
                uint64_t *reads, uint64_t *avx_reads)
{
    for (unsigned int w = 0; w < nwin; w++) {
        uint64_t end = rdtsc() + window_cycles, n = 0, a = 0;
        while (rdtsc() < end) {
            for (int i = 0; i < 64; i++) {
                a += (xgetbv(1) >> 2) & 1;
                n++;
            }
        }
        reads[w] = n;
        avx_reads[w] = a;
    }
}
