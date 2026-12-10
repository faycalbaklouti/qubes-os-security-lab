/*
 * Harness for hw/xen/xen-mapcache.c.
 *
 * Links the real, ASan/UBSan-instrumented hw_xen_xen-mapcache.c.o object
 * from a QEMU master build tree and drives it only through its public API
 * (xen_map_cache_init, xen_map_cache, xen_ram_addr_from_mapcache,
 * xen_invalidate_map_cache_entry, xen_invalidate_map_cache).
 *
 * libxenforeignmemory is replaced by a fake xenforeignmemory_map2() that
 * mmap()s anonymous memory and, like Xen, reports a per-page error for
 * guest frames that are not populated.  Every mapping is filled with the
 * current "generation" byte so that stale mappings can be told apart from
 * fresh ones.
 *
 * SPDX-License-Identifier: CC0-1.0
 */
#include "qemu/osdep.h"
#include "hw/xen/xen_native.h"
#include <xengnttab.h>
#include "system/xen.h"
#include "system/xen-mapcache.h"
#include "system/ramblock.h"
#include "system/runstate.h"

#define BUCKET     (1ULL << 20)
#define BUCKET_NR  7ULL                    /* guest frame 0x700 .. 0x7ff */
#define HOLE_PAGE  5

/* ---- globals normally provided by the rest of QEMU --------------------- */
bool xen_allowed = true;
uint32_t xen_domid = 1;
xenforeignmemory_handle *xen_fmem = (void *)0x1;

bool xen_mr_is_grants(const MemoryRegion *mr)
{
    return false;
}

bool runstate_check(RunState state)
{
    return false;
}

void bdrv_drain_all(void)
{
}

void ram_block_notify_add(void *host, size_t size, size_t max_size)
{
}

void ram_block_notify_remove(void *host, size_t size, size_t max_size)
{
}

/* ---- fake Xen foreign memory / grant tables ----------------------------- */

static bool hole_populated;
static uint8_t generation = 0x11;

void *xenforeignmemory_map2(xenforeignmemory_handle *fmem, uint32_t dom,
                            void *addr, int prot, int flags, size_t pages,
                            const xen_pfn_t arr[], int err[])
{
    uint8_t *p = mmap(addr, pages * XC_PAGE_SIZE, prot,
                      MAP_PRIVATE | MAP_ANONYMOUS | flags, -1, 0);
    size_t i;

    if (p == MAP_FAILED) {
        return NULL;
    }
    for (i = 0; i < pages; i++) {
        bool populated = hole_populated ||
                         arr[i] != BUCKET_NR * (BUCKET / XC_PAGE_SIZE) +
                                   HOLE_PAGE;
        err[i] = populated ? 0 : -EINVAL;
        if (populated) {
            memset(p + i * XC_PAGE_SIZE, generation, XC_PAGE_SIZE);
        }
    }
    return p;
}

xengnttab_handle *xengnttab_open(xentoollog_logger *logger,
                                 unsigned int open_flags)
{
    return (void *)0x1;
}

void *xengnttab_map_domain_grant_refs(xengnttab_handle *xgt, uint32_t count,
                                      uint32_t domid, uint32_t *refs, int prot)
{
    abort();
}

int xengnttab_unmap(xengnttab_handle *xgt, void *start_address,
                    uint32_t count)
{
    abort();
}

/* ---- helpers ------------------------------------------------------------ */

static bool is_mapped(void *p)
{
    unsigned char vec;
    void *page = (void *)((uintptr_t)p & ~(uintptr_t)(XC_PAGE_SIZE - 1));

    return mincore(page, XC_PAGE_SIZE, &vec) == 0;
}

static hwaddr gpa(unsigned page)
{
    return BUCKET_NR * BUCKET + (hwaddr)page * XC_PAGE_SIZE;
}

/*
 * Two DMA mappings of the same 1 MiB bucket end up as two chained entries
 * with the same (paddr_index, size): the first one was made while one page
 * of the bucket was not populated yet.
 */
static void make_chain(uint8_t **a, uint8_t **b)
{
    hole_populated = false;
    *a = xen_map_cache(NULL, gpa(1), XC_PAGE_SIZE, 0, 1, true, true);
    hole_populated = true;
    *b = xen_map_cache(NULL, gpa(HOLE_PAGE), XC_PAGE_SIZE, 0, 1, true, true);
    printf("entry A: DMA map of gpa 0x%" PRIx64 " -> %p\n",
           (uint64_t)gpa(1), (void *)*a);
    printf("entry B: DMA map of gpa 0x%" PRIx64 " -> %p (same bucket,"
           " chained after A)\n", (uint64_t)gpa(HOLE_PAGE), (void *)*b);
}

static int test_lookup(void)
{
    uint8_t *a, *b;
    ram_addr_t ra;
    int fail = 0;

    make_chain(&a, &b);

    ra = xen_ram_addr_from_mapcache(b);
    printf("xen_ram_addr_from_mapcache(B) = 0x%" PRIx64 " (expected 0x%"
           PRIx64 ") -> %s\n", (uint64_t)ra, (uint64_t)gpa(HOLE_PAGE),
           ra == gpa(HOLE_PAGE) ? "OK" : "WRONG");
    fail |= ra != gpa(HOLE_PAGE);

    /* Device model finishes the DMA that used B. */
    xen_invalidate_map_cache_entry(b);
    printf("after releasing B: A still mapped = %s\n",
           is_mapped(a) ? "yes" : "NO");

    /* The DMA that uses A is still in flight and touches its buffer. */
    printf("DMA user of A reads its buffer: 0x%02x\n", a[0]);
    a[0] = 0xaa;

    xen_invalidate_map_cache_entry(a);
    return fail;
}

static int test_invalidate(void)
{
    uint8_t *a, *c, *c2;
    int fail = 0;

    hole_populated = false;
    a = xen_map_cache(NULL, gpa(1), XC_PAGE_SIZE, 0, 1, true, true);
    hole_populated = true;
    /* Non-DMA access (lock == 0) to the missing page: unlocked entry C. */
    c = xen_map_cache(NULL, gpa(HOLE_PAGE), XC_PAGE_SIZE, 0, 0, false, true);
    printf("entry A: locked DMA map of gpa 0x%" PRIx64 " -> %p\n",
           (uint64_t)gpa(1), (void *)a);
    printf("entry C: unlocked map of gpa 0x%" PRIx64 " -> %p, data 0x%02x\n",
           (uint64_t)gpa(HOLE_PAGE), (void *)c, c[0]);

    /* Guest changes its memory map; Xen sends an invalidate request. */
    generation = 0x22;
    xen_invalidate_map_cache();
    printf("after xen_invalidate_map_cache(): C still mapped = %s\n",
           is_mapped(c) ? "YES (stale)" : "no");
    fail |= is_mapped(c);

    c2 = xen_map_cache(NULL, gpa(HOLE_PAGE), XC_PAGE_SIZE, 0, 0, false, true);
    printf("remap gpa 0x%" PRIx64 " -> %p, data 0x%02x (fresh mapping has"
           " 0x22) -> %s\n", (uint64_t)gpa(HOLE_PAGE), (void *)c2, c2[0],
           c2[0] == 0x22 ? "OK" : "STALE");
    fail |= c2[0] != 0x22;

    xen_invalidate_map_cache_entry(a);
    return fail;
}

int main(int argc, char **argv)
{
    const char *which = argc > 1 ? argv[1] : "lookup";
    int fail;

    setvbuf(stdout, NULL, _IONBF, 0);
    xen_map_cache_init(NULL, NULL);

    if (!strcmp(which, "lookup")) {
        fail = test_lookup();
    } else {
        fail = test_invalidate();
    }
    printf("%s: %s\n", which, fail ? "FAIL" : "PASS");
    return fail;
}
