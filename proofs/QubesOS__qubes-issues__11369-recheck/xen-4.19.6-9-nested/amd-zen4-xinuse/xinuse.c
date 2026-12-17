#include <stdint.h>
#include <stdio.h>
#include <cpuid.h>

static uint64_t xgetbv(uint32_t ecx)
{
    uint32_t lo, hi;
    __asm__ volatile("xgetbv" : "=a"(lo), "=d"(hi) : "c"(ecx));
    return ((uint64_t)hi << 32) | lo;
}

int main(void)
{
    unsigned int a = 0, b = 0, c = 0, d = 0, fam, model;
    __get_cpuid(1, &a, &b, &c, &d);
    fam = ((a >> 8) & 0xf) + ((a >> 20) & 0xff);
    model = ((a >> 4) & 0xf) | (((a >> 16) & 0xf) << 4);
    __cpuid_count(0xd, 1, a, b, c, d);
    printf("family=0x%x model=0x%x xgetbv1_supported=%u xcr0=0x%llx\n", fam, model, (a >> 2) & 1,
           (unsigned long long)xgetbv(0));
    for (int i = 0; i < 3; i++) {
        __asm__ volatile("vzeroupper");
        uint64_t after_vzeroupper = xgetbv(1);
        __asm__ volatile("vpcmpeqq %%ymm0, %%ymm0, %%ymm0" ::: "xmm0");
        uint64_t after_ymm_write = xgetbv(1);
        __asm__ volatile("vzeroupper");
        uint64_t after_second_vzeroupper = xgetbv(1);
        printf("round %d: xinuse after vzeroupper=0x%llx (avx bit %llu), after ymm write=0x%llx (avx bit %llu), "
               "after vzeroupper=0x%llx (avx bit %llu)\n", i,
               (unsigned long long)after_vzeroupper, (unsigned long long)(after_vzeroupper >> 2) & 1,
               (unsigned long long)after_ymm_write, (unsigned long long)(after_ymm_write >> 2) & 1,
               (unsigned long long)after_second_vzeroupper, (unsigned long long)(after_second_vzeroupper >> 2) & 1);
    }
    return 0;
}
