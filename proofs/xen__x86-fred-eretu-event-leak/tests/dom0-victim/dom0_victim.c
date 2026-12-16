#define _GNU_SOURCE
#include <stdint.h>
#include <stdio.h>
#include <sys/mman.h>
#include <unistd.h>

#define REGION_SZ (16UL * 1024 * 1024)
#define FIXED_BASE 0x2cafe0000000UL

int main(void)
{
    volatile char *fixed = mmap((void *)FIXED_BASE, REGION_SZ,
                                PROT_READ | PROT_WRITE,
                                MAP_PRIVATE | MAP_ANONYMOUS | MAP_FIXED, -1, 0);
    volatile char *aslr = mmap(NULL, REGION_SZ,
                               PROT_READ | PROT_WRITE,
                               MAP_PRIVATE | MAP_ANONYMOUS, -1, 0);
    if ( fixed == MAP_FAILED || aslr == MAP_FAILED )
    {
        perror("mmap");
        return 1;
    }

    printf("dom0-victim: pid=%d demand-faulting fixed=%p..%p aslr=%p..%p\n",
           getpid(), (void *)fixed, (void *)(fixed + REGION_SZ),
           (void *)aslr, (void *)(aslr + REGION_SZ));
    fflush(stdout);

    for (;;)
    {
        for ( size_t off = 0; off < REGION_SZ; off += 4096 )
        {
            fixed[off] = 1;
            aslr[off] = 2;
        }
        madvise((void *)fixed, REGION_SZ, MADV_DONTNEED);
        madvise((void *)aslr, REGION_SZ, MADV_DONTNEED);
    }
    return 0;
}
