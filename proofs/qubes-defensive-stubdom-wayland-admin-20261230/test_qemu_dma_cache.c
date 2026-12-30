/*
 * Runs the real map cache code of QEMU's hw/xen/xen-mapcache.c (with the
 * carried "Keep released DMA mappings cached" patch applied) against a mock
 * of the Xen foreign memory mapping. verify.sh cuts the code out of the
 * patched source file with extract_c.py and puts it in MAPCACHE_SRC.
 *
 * The guest memory model is one byte: every page the mock maps holds the
 * current value of guest_byte at the time of the mapping.
 *
 * Build: gcc -O0 -Wall -Wextra -Werror -fsanitize=address,undefined \
 *            -DMAPCACHE_SRC='"mapcache.inc"' -I<dir with queue.h> \
 *            $(pkg-config --cflags --libs glib-2.0)
 */
#define _GNU_SOURCE
#include <assert.h>
#include <inttypes.h>
#include <stdarg.h>
#include <stdbool.h>
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <sys/mman.h>

#include <glib.h>

#include "queue.h"

typedef uint64_t hwaddr;
typedef uint64_t ram_addr_t;
typedef uint64_t xen_pfn_t;
typedef hwaddr (*phys_offset_to_gaddr_t)(hwaddr start_addr, ram_addr_t size);
typedef struct QemuMutex { int unused; } QemuMutex;

#define XC_PAGE_SHIFT 12
#define XC_PAGE_SIZE (1UL << XC_PAGE_SHIFT)
#define HWADDR_FMT_plx "%016" PRIx64
#define BITS_PER_LONG 64
#define BITS_TO_LONGS(nr) (((nr) + BITS_PER_LONG - 1) / BITS_PER_LONG)
#define RUN_STATE_INMIGRATE 1

/* Mock of the Xen and QEMU interfaces the map cache calls. */
static int xen_domid = 1;
static void *xen_fmem;
static void *xen_region_gnttabdev;
static unsigned char guest_byte;
static long live_mappings;
static long notify_balance;

static void qemu_mutex_lock(QemuMutex *m) { (void)m; }
static void qemu_mutex_unlock(QemuMutex *m) { (void)m; }
static bool runstate_check(int state) { (void)state; return false; }
static void error_report(const char *fmt, ...) { (void)fmt; }
#define trace_xen_remap_bucket(a) ((void)(a))
#define trace_xen_map_cache(a) ((void)(a))
#define trace_xen_map_cache_return(a) ((void)(a))
#define trace_xen_invalidate_map_cache(a, b) ((void)(a), (void)(b))
#define trace_xen_invalidate_map_cache_entry_unlocked_not_found(a) ((void)(a))
#define trace_xen_invalidate_map_cache_entry_unlocked_found(a, b) ((void)(a), (void)(b))
#define trace_xen_invalidate_map_cache_entry_unlocked_miss(a) ((void)(a))

static void ram_block_notify_add(void *host, size_t size, size_t max_size)
{
    (void)host; (void)size; (void)max_size;
    notify_balance++;
}

static void ram_block_notify_remove(void *host, size_t size, size_t max_size)
{
    (void)host; (void)size; (void)max_size;
    notify_balance--;
}

static void bitmap_zero(unsigned long *map, long nbits)
{
    memset(map, 0, BITS_TO_LONGS(nbits) * sizeof(unsigned long));
}

static void bitmap_set(unsigned long *map, long start, long nr)
{
    for (long i = start; i < start + nr; i++) {
        map[i / BITS_PER_LONG] |= 1UL << (i % BITS_PER_LONG);
    }
}

static unsigned long find_next_zero_bit(const unsigned long *addr,
                                        unsigned long size,
                                        unsigned long offset)
{
    for (unsigned long i = offset; i < size; i++) {
        if (!(addr[i / BITS_PER_LONG] & (1UL << (i % BITS_PER_LONG)))) {
            return i;
        }
    }
    return size;
}

static void *xenforeignmemory_map2(void *fmem, int domid, void *addr, int prot,
                                   int flags, size_t nb_pfn,
                                   const xen_pfn_t *pfns, int *err)
{
    unsigned char *mapping;

    (void)fmem; (void)domid; (void)addr; (void)prot; (void)flags; (void)pfns;
    mapping = malloc(nb_pfn << XC_PAGE_SHIFT);
    assert(mapping != NULL);
    memset(mapping, guest_byte, nb_pfn << XC_PAGE_SHIFT);
    memset(err, 0, nb_pfn * sizeof(*err));
    live_mappings++;
    return mapping;
}

static void *xengnttab_map_domain_grant_refs(void *h, uint32_t count,
                                             uint32_t domid,
                                             uint32_t *refs, int prot)
{
    (void)h; (void)count; (void)domid; (void)refs; (void)prot;
    abort(); /* the foreign map cache never maps grants */
}

static int xengnttab_unmap(void *h, void *start, uint32_t count)
{
    (void)h; (void)start; (void)count;
    abort();
}

static int mock_munmap(void *addr, size_t len)
{
    (void)len;
    free(addr);
    live_mappings--;
    return 0;
}
#define munmap(addr, len) mock_munmap(addr, len)

/* QEMU's own build does not use -Wsign-compare, so the pasted code only gets
 * the warnings QEMU compiles it with. The test code below is fully checked. */
#pragma GCC diagnostic push
#pragma GCC diagnostic ignored "-Wsign-compare"
#include MAPCACHE_SRC
#pragma GCC diagnostic pop

/* Test helpers. */
#define BUCKETS 4
#define BUCKET_SHIFT 20
#define BUCKET_SIZE (1UL << BUCKET_SHIFT)
#define PHYS(index, off) (((hwaddr)(index) << BUCKET_SHIFT) + (off))

static int failures;

#define CHECK(cond, ...)                                  \
    do {                                                  \
        if (cond) {                                       \
            printf("PASS: ");                             \
        } else {                                          \
            printf("FAIL: ");                             \
            failures++;                                   \
        }                                                 \
        printf(__VA_ARGS__);                              \
        printf("\n");                                     \
    } while (0)

static MapCache *new_cache(void)
{
    MapCache *mc = g_new0(MapCache, 1);

    mc->nr_buckets = BUCKETS;
    mc->bucket_shift = BUCKET_SHIFT;
    mc->bucket_size = BUCKET_SIZE;
    QTAILQ_INIT(&mc->locked_entries);
    mc->entry = g_new0(MapCacheEntry, BUCKETS);
    return mc;
}

static uint8_t *dma_get(MapCache *mc, hwaddr phys)
{
    return xen_map_cache_unlocked(mc, phys, 0x1000, 0, 1, true, false, false);
}

static unsigned chain_length(MapCache *mc, int bucket)
{
    unsigned n = 0;

    for (MapCacheEntry *e = &mc->entry[bucket]; e; e = e->next) {
        n++;
    }
    return n;
}

/* Frees whatever is left, so a failing run does not also leak. */
static void teardown(MapCache *mc)
{
    for (int i = 0; i < BUCKETS; i++) {
        MapCacheEntry *e = mc->entry[i].next;

        if (mc->entry[i].vaddr_base) {
            mock_munmap(mc->entry[i].vaddr_base, 0);
            g_free(mc->entry[i].valid_mapping);
        }
        while (e) {
            MapCacheEntry *next = e->next;

            if (e->vaddr_base) {
                mock_munmap(e->vaddr_base, 0);
                g_free(e->valid_mapping);
            }
            g_free(e);
            e = next;
        }
    }
    g_free(mc->entry);
    g_free(mc);
}

/* A released DMA mapping behind the first entry of a bucket must not survive
 * an invalidate request from the guest. */
static void test_chained_dma_not_stale_after_invalidate(void)
{
    MapCache *mc = new_cache();
    uint8_t *first, *chained, *again;

    guest_byte = 0x11;
    first = dma_get(mc, PHYS(0, 0x1000));
    chained = dma_get(mc, PHYS(BUCKETS, 0x100));
    CHECK(chain_length(mc, 0) == 2, "two buckets share one chain (length %u)",
          chain_length(mc, 0));
    CHECK(first[0] == 0x11 && chained[0] == 0x11, "both mappings read the guest");

    xen_invalidate_map_cache_entry_unlocked(mc, first);
    xen_invalidate_map_cache_entry_unlocked(mc, chained);
    CHECK(live_mappings == 2, "released DMA mappings stay cached (%ld live)",
          live_mappings);

    guest_byte = 0x22;
    xen_invalidate_map_cache_single(mc);
    CHECK(live_mappings == 0, "invalidate unmapped every released mapping "
          "(%ld still live)", live_mappings);

    again = dma_get(mc, PHYS(BUCKETS, 0x100));
    CHECK(again[0] == 0x22, "chained address reads fresh guest memory "
          "(got 0x%02x, want 0x22)", again[0]);
    xen_invalidate_map_cache_entry_unlocked(mc, again);
    xen_invalidate_map_cache_single(mc);
    CHECK(live_mappings == 0, "no mapping left at the end (%ld live)",
          live_mappings);
    teardown(mc);
    live_mappings = 0;
}

/* A locked entry in the middle of a chain keeps its mapping, the unlocked ones
 * around it go, and the chain stays linked. */
static void test_locked_chain_member_survives(void)
{
    MapCache *mc = new_cache();
    uint8_t *head, *middle, *tail, *again;

    guest_byte = 0x33;
    head = dma_get(mc, PHYS(0, 0));
    middle = dma_get(mc, PHYS(BUCKETS, 0));
    tail = dma_get(mc, PHYS(2 * BUCKETS, 0));
    CHECK(chain_length(mc, 0) == 3, "three buckets share one chain (length %u)",
          chain_length(mc, 0));
    xen_invalidate_map_cache_entry_unlocked(mc, head);
    xen_invalidate_map_cache_entry_unlocked(mc, tail);

    guest_byte = 0x44;
    xen_invalidate_map_cache_single(mc);
    CHECK(live_mappings == 1, "only the locked mapping is left (%ld live)",
          live_mappings);
    CHECK(middle[0] == 0x33, "locked mapping is still readable");
    CHECK(mc->entry[0].vaddr_base == NULL, "first entry of the bucket is empty");
    CHECK(mc->entry[0].next != NULL && mc->entry[0].next->vaddr_base == middle &&
          mc->entry[0].next->next == NULL,
          "chain keeps only the locked entry");

    again = dma_get(mc, PHYS(2 * BUCKETS, 0));
    CHECK(again[0] == 0x44, "released chained address reads fresh guest memory "
          "(got 0x%02x, want 0x44)", again[0]);
    xen_invalidate_map_cache_entry_unlocked(mc, again);
    xen_invalidate_map_cache_entry_unlocked(mc, middle);
    xen_invalidate_map_cache_single(mc);
    CHECK(live_mappings == 0, "no mapping left at the end (%ld live)",
          live_mappings);
    teardown(mc);
    live_mappings = 0;
}

int main(void)
{
    test_chained_dma_not_stale_after_invalidate();
    test_locked_chain_member_survives();
    if (failures) {
        printf("FAIL: %d checks failed\n", failures);
        return 1;
    }
    printf("PASS: all checks passed\n");
    return 0;
}
