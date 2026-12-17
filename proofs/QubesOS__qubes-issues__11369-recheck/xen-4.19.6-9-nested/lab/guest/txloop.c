#include <stdint.h>

static inline uint64_t rdtsc(void)
{
    uint32_t lo, hi;
    __asm__ volatile("rdtsc" : "=a"(lo), "=d"(hi));
    return ((uint64_t)hi << 32) | lo;
}

void tx_avx_phase(uint64_t cycles)
{
    uint64_t end = rdtsc() + cycles;
    __asm__ volatile("vpcmpeqq %%ymm0, %%ymm0, %%ymm0\n\t"
                     "vpxor %%ymm1, %%ymm1, %%ymm1" ::: "xmm0", "xmm1");
    while (rdtsc() < end)
        for (int i = 0; i < 256; i++)
            __asm__ volatile("vpaddq %%ymm0, %%ymm1, %%ymm1" ::: "xmm1");
    __asm__ volatile("vzeroupper");
}

uint64_t tx_scalar_phase(uint64_t cycles)
{
    uint64_t end = rdtsc() + cycles, x = 1;
    while (rdtsc() < end)
        for (int i = 0; i < 256; i++)
            __asm__ volatile("add %1, %0" : "+r"(x) : "r"((uint64_t)i));
    return x;
}
