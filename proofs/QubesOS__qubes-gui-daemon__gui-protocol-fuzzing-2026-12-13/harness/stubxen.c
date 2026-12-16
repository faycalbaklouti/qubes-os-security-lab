/* gui-fuzz: stand-in for libxenctrl/libxengnttab entry points used by shmoverride.so.
 * Preloaded into Xvfb before the shipped shmoverride.so, so shmoverride's own code runs
 * unchanged while the Xen calls it makes succeed on a host without Xen.
 * xc_map_foreign_pages returns anonymous pages filled with a pattern derived from the frame
 * numbers, so MFN-dump images have deterministic, non-constant content. */
#define _GNU_SOURCE
#include <stdint.h>
#include <stddef.h>
#include <string.h>
#include <sys/mman.h>

__attribute__((visibility("default"))) void *xc_interface_open(void *l, void *d, unsigned f) { (void)l; (void)d; (void)f; return (void *)0x1000; }
__attribute__((visibility("default"))) int xc_interface_close(void *h) { (void)h; return 0; }
__attribute__((visibility("default"))) void *xengnttab_open(void *l, unsigned f) { (void)l; (void)f; return (void *)0x2000; }
__attribute__((visibility("default"))) int xengnttab_close(void *h) { (void)h; return 0; }
__attribute__((visibility("default"))) void *xc_map_foreign_pages(void *xch, uint32_t dom, int prot,
                                                                  const unsigned long *arr, int num)
{
    (void)xch; (void)dom; (void)prot;
    if (num <= 0)
        return NULL;
    size_t len = (size_t)num * 4096;
    uint8_t *p = mmap(NULL, len, PROT_READ | PROT_WRITE, MAP_PRIVATE | MAP_ANONYMOUS, -1, 0);
    if (p == MAP_FAILED)
        return NULL;
    for (int i = 0; i < num; i++) {
        uint32_t v = (uint32_t)arr[i] * 2654435761u + 0x9e3779b9u;
        uint32_t *q = (uint32_t *)(p + (size_t)i * 4096);
        for (int j = 0; j < 1024; j++) { v ^= v << 13; v ^= v >> 17; v ^= v << 5; q[j] = v; }
    }
    mprotect(p, len, PROT_READ);
    return p;
}
