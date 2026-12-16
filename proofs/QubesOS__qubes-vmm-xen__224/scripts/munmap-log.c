#define _GNU_SOURCE
#include <dlfcn.h>
#include <stdio.h>
#include <sys/mman.h>

int munmap(void *addr, size_t len)
{
    static int (*real_munmap)(void *, size_t);

    if (!real_munmap)
        real_munmap = (int (*)(void *, size_t))dlsym(RTLD_NEXT, "munmap");
    fprintf(stderr, "munmap(%p, %zu)\n", addr, len);
    return real_munmap(addr, len);
}
