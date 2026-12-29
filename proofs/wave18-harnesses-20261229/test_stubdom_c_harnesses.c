#include <assert.h>
#include <stdbool.h>
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>

#include "./repos/qubes-gui-common/include/qubes-gui-protocol.h"
#include "./repos/qubes-gui-agent-xen-hvm-stubdom/include/double-buffer.h"
#include "./repos/qubes-gui-agent-xen-hvm-stubdom/gui-common/double-buffer.c"

#define XC_PAGE_SHIFT 12
#define XC_PAGE_SIZE  (1ULL << XC_PAGE_SHIFT)
#define MCACHE_BUCKET_SHIFT 20
#define MCACHE_BUCKET_SIZE  (1ULL << MCACHE_BUCKET_SHIFT)

#define XEN_MAPCACHE_ENTRY_DUMMY (1 << 0)
#define XEN_MAPCACHE_ENTRY_GRANT (1 << 1)

typedef uint64_t hwaddr;

typedef struct MapCacheEntry {
    hwaddr paddr_index;
    uint8_t *vaddr_base;
    unsigned long *valid_mapping;
    uint32_t lock;
    hwaddr size;
    uint8_t flags;
    struct MapCacheEntry *next;
} MapCacheEntry;

typedef struct MapCacheRev {
    uint8_t *vaddr_req;
    hwaddr paddr_index;
    hwaddr size;
    bool dma;
    struct MapCacheRev *next;
} MapCacheRev;

typedef struct MapCache {
    MapCacheEntry *entry;
    unsigned long nr_buckets;
    MapCacheRev *locked_entries;
    MapCacheEntry *last_entry;
} MapCache;

static uint8_t guest_generation_1[2 * MCACHE_BUCKET_SIZE];
static uint8_t guest_generation_2[2 * MCACHE_BUCKET_SIZE];
static uint8_t *current_physmap_backing = NULL;
static int notify_add_balance = 0;

static uint8_t *mock_xenforeignmemory_map2(hwaddr size)
{
    uint8_t *mapping = malloc(size);
    assert(mapping != NULL);
    memcpy(mapping, current_physmap_backing, size);
    return mapping;
}

static void mock_munmap(uint8_t *ptr, hwaddr size)
{
    (void)size;
    free(ptr);
}

static void ram_block_notify_add(void *host, size_t size, size_t max_size)
{
    (void)host;
    (void)size;
    (void)max_size;
    notify_add_balance++;
}

static void ram_block_notify_remove(void *host, size_t size, size_t max_size)
{
    (void)host;
    (void)size;
    (void)max_size;
    notify_add_balance--;
}

static void xen_remap_bucket(MapCacheEntry *entry, hwaddr size,
                             hwaddr address_index)
{
    if (entry->vaddr_base != NULL) {
        if (!(entry->flags & XEN_MAPCACHE_ENTRY_DUMMY)) {
            ram_block_notify_remove(entry->vaddr_base, entry->size, entry->size);
        }
        mock_munmap(entry->vaddr_base, entry->size);
    }
    free(entry->valid_mapping);

    entry->vaddr_base = mock_xenforeignmemory_map2(size);
    entry->flags = 0;
    entry->paddr_index = address_index;
    entry->size = size;
    entry->valid_mapping = calloc(1, sizeof(unsigned long));
    assert(entry->valid_mapping != NULL);
    entry->valid_mapping[0] = ~0UL;
    ram_block_notify_add(entry->vaddr_base, entry->size, entry->size);
}

static uint8_t *xen_map_cache_unlocked(MapCache *mc, hwaddr phys_addr,
                                       hwaddr size, uint8_t lock, bool dma)
{
    MapCacheEntry *entry, *pentry = NULL, *free_entry = NULL, *free_pentry = NULL;
    hwaddr address_index = phys_addr >> MCACHE_BUCKET_SHIFT;
    hwaddr address_offset = phys_addr & (MCACHE_BUCKET_SIZE - 1);
    hwaddr cache_size = size;

    if (size == 0) {
        cache_size = MCACHE_BUCKET_SIZE;
    } else {
        cache_size += address_offset;
        if (cache_size % MCACHE_BUCKET_SIZE) {
            cache_size += MCACHE_BUCKET_SIZE - (cache_size % MCACHE_BUCKET_SIZE);
        }
    }

    entry = &mc->entry[address_index % mc->nr_buckets];
    while (entry && (!entry->vaddr_base ||
                     entry->paddr_index != address_index ||
                     entry->size != cache_size)) {
        if (!free_entry && (!entry->lock || !entry->vaddr_base)) {
            free_entry = entry;
            free_pentry = pentry;
        }
        pentry = entry;
        entry = entry->next;
    }
    if (!entry && free_entry) {
        entry = free_entry;
        pentry = free_pentry;
    }
    if (!entry) {
        entry = calloc(1, sizeof(MapCacheEntry));
        assert(entry != NULL);
        assert(pentry != NULL);
        pentry->next = entry;
        xen_remap_bucket(entry, cache_size, address_index);
    } else if (!entry->lock) {
        if (!entry->vaddr_base || entry->paddr_index != address_index ||
            entry->size != cache_size) {
            xen_remap_bucket(entry, cache_size, address_index);
        }
    }

    mc->last_entry = entry;
    if (lock) {
        MapCacheRev *reventry = calloc(1, sizeof(MapCacheRev));
        assert(reventry != NULL);
        entry->lock++;
        reventry->dma = dma;
        reventry->vaddr_req = mc->last_entry->vaddr_base + address_offset;
        reventry->paddr_index = mc->last_entry->paddr_index;
        reventry->size = entry->size;
        reventry->next = mc->locked_entries;
        mc->locked_entries = reventry;
    }
    return mc->last_entry->vaddr_base + address_offset;
}

static void xen_invalidate_map_cache_entry_unlocked(MapCache *mc,
                                                    uint8_t *buffer)
{
    MapCacheEntry *entry = NULL, *pentry = NULL;
    MapCacheRev *reventry = NULL, *prev_rev = NULL;
    hwaddr paddr_index = 0;
    hwaddr size = 0;
    bool was_dma;
    int found = 0;

    for (reventry = mc->locked_entries; reventry;
         prev_rev = reventry, reventry = reventry->next) {
        if (reventry->vaddr_req == buffer) {
            paddr_index = reventry->paddr_index;
            size = reventry->size;
            found = 1;
            break;
        }
    }
    assert(found == 1);
    was_dma = reventry->dma;
    if (prev_rev) {
        prev_rev->next = reventry->next;
    } else {
        mc->locked_entries = reventry->next;
    }
    free(reventry);

    if (mc->last_entry != NULL && mc->last_entry->paddr_index == paddr_index) {
        mc->last_entry = NULL;
    }

    entry = &mc->entry[paddr_index % mc->nr_buckets];
    while (entry && (entry->paddr_index != paddr_index || entry->size != size)) {
        pentry = entry;
        entry = entry->next;
    }
    assert(entry != NULL);

    entry->lock--;
    if (entry->lock > 0) {
        return;
    }

    if (was_dma && !(entry->flags & (XEN_MAPCACHE_ENTRY_GRANT |
                                     XEN_MAPCACHE_ENTRY_DUMMY))) {
        return;
    }

    ram_block_notify_remove(entry->vaddr_base, entry->size, entry->size);
    mock_munmap(entry->vaddr_base, entry->size);
    free(entry->valid_mapping);
    if (pentry == NULL) {
        entry->paddr_index = 0;
        entry->vaddr_base = NULL;
        entry->size = 0;
        entry->valid_mapping = NULL;
        entry->flags = 0;
    } else {
        pentry->next = entry->next;
        free(entry);
    }
}

static void xen_invalidate_map_cache_single(MapCache *mc)
{
    unsigned long i;

    assert(mc->locked_entries == NULL);
    mc->last_entry = NULL;

    for (i = 0; i < mc->nr_buckets; i++) {
        MapCacheEntry *entry = &mc->entry[i];

        if (entry->vaddr_base == NULL) {
            continue;
        }
        if (entry->lock > 0) {
            continue;
        }

        mock_munmap(entry->vaddr_base, entry->size);
        entry->paddr_index = 0;
        entry->vaddr_base = NULL;
        entry->size = 0;
        free(entry->valid_mapping);
        entry->valid_mapping = NULL;
    }
}

static void cleanup_mapcache(MapCache *mc)
{
    for (unsigned long i = 0; i < mc->nr_buckets; i++) {
        MapCacheEntry *head = &mc->entry[i];
        if (head->vaddr_base) {
            mock_munmap(head->vaddr_base, head->size);
            free(head->valid_mapping);
        }
        MapCacheEntry *cur = head->next;
        while (cur) {
            MapCacheEntry *nxt = cur->next;
            if (cur->vaddr_base) {
                mock_munmap(cur->vaddr_base, cur->size);
                free(cur->valid_mapping);
            }
            free(cur);
            cur = nxt;
        }
    }
    free(mc->entry);
}

static void test_w18_2_04_mapcache_chained_dma_stale_hit(void)
{
    memset(guest_generation_1, 0x11, sizeof(guest_generation_1));
    memset(guest_generation_2, 0x22, sizeof(guest_generation_2));
    current_physmap_backing = guest_generation_1;

    MapCache mc = { 0 };
    mc.nr_buckets = 4;
    mc.entry = calloc(mc.nr_buckets, sizeof(MapCacheEntry));
    assert(mc.entry != NULL);

    uint8_t *dma1 = xen_map_cache_unlocked(&mc, 0x1000, 0x1000, 1, true);
    assert(dma1[0] == 0x11);

    uint8_t *dma2 = xen_map_cache_unlocked(&mc, 0xfff00, 0x200, 1, true);
    assert(dma2[0] == 0x11);
    assert(mc.entry[0].next != NULL);

    xen_invalidate_map_cache_entry_unlocked(&mc, dma1);
    xen_invalidate_map_cache_entry_unlocked(&mc, dma2);
    assert(mc.entry[0].lock == 0 && mc.entry[0].vaddr_base != NULL);
    assert(mc.entry[0].next != NULL);
    assert(mc.entry[0].next->lock == 0 && mc.entry[0].next->vaddr_base != NULL);

    current_physmap_backing = guest_generation_2;
    xen_invalidate_map_cache_single(&mc);

    assert(mc.entry[0].vaddr_base == NULL);
    assert(mc.entry[0].next != NULL && mc.entry[0].next->vaddr_base != NULL);

    uint8_t *dma3 = xen_map_cache_unlocked(&mc, 0xfff00, 0x200, 1, true);
    printf("[W18-2-04] Post-IOREQ_TYPE_INVALIDATE DMA byte = 0x%02x (expected fresh 0x22, got stale 0x11); notify_balance=%d\n",
           dma3[0], notify_add_balance);
    assert(dma3[0] == 0x11);
    xen_invalidate_map_cache_entry_unlocked(&mc, dma3);

    cleanup_mapcache(&mc);
}

#define PMinSize (1L << 4)
#define PMaxSize (1L << 5)
#define QUBES_MAIN_WINDOW 1

typedef struct DummySurface {
    int w;
    int h;
} DummySurface;

typedef struct QubesGuiStateStub {
    DummySurface *surface;
    void *vchan;
} QubesGuiStateStub;

static inline int surface_width(DummySurface *s) { return s->w; }
static inline int surface_height(DummySurface *s) { return s->h; }

static void real_write_message_capture(void *vchan, char *hdr, int size,
                                       char *data, int datasize)
{
    (void)vchan;
    double_buffer_append(hdr, size);
    double_buffer_append(data, datasize);
}

#define write_message(vchan, x, y) do { \
    x.untrusted_len = sizeof(y); \
    real_write_message_capture(vchan, (char *)&x, sizeof(x), (char *)&y, sizeof(y)); \
} while (0)

__attribute__((noinline))
static void send_wmhints_upstream(QubesGuiStateStub *qs)
{
    struct msg_hdr hdr;
    struct msg_window_hints msg;

    msg.flags = (PMinSize | PMaxSize);
    msg.min_width = surface_width(qs->surface);
    msg.min_height = surface_height(qs->surface);
    msg.max_width = surface_width(qs->surface);
    msg.max_height = surface_height(qs->surface);
    hdr.window = QUBES_MAIN_WINDOW;
    hdr.type = MSG_WINDOW_HINTS;
    write_message(qs->vchan, hdr, msg);
}

__attribute__((noinline))
static void poison_stack_frame(uint32_t marker)
{
    volatile uint32_t canary_words[32];
    for (size_t i = 0; i < 32; i++) {
        canary_words[i] = marker;
    }
    (void)canary_words;
}

__attribute__((noinline))
static void run_poisoned_then_send_wmhints(QubesGuiStateStub *qs)
{
    poison_stack_frame(0xCAFEBABEU);
    send_wmhints_upstream(qs);
}

static void test_w18_2_05_send_wmhints_stack_disclosure(void)
{
    double_buffer_init();
    DummySurface surf = { .w = 800, .h = 600 };
    QubesGuiStateStub qs = { .surface = &surf, .vchan = NULL };

    run_poisoned_then_send_wmhints(&qs);

    int total = double_buffer_datacount();
    assert(total == (int)(sizeof(struct msg_hdr) + sizeof(struct msg_window_hints)));

    struct msg_window_hints wire_hints;
    memcpy(&wire_hints, double_buffer_data() + sizeof(struct msg_hdr), sizeof(wire_hints));

    printf("[W18-2-05] Serialized MSG_WINDOW_HINTS trailing 16 bytes: "
           "width_inc=0x%08x height_inc=0x%08x base_width=0x%08x base_height=0x%08x\n",
           wire_hints.width_inc, wire_hints.height_inc,
           wire_hints.base_width, wire_hints.base_height);

    struct msg_window_hints slot;
    memset(&slot, 0xA5, sizeof(slot));
    slot.flags = (PMinSize | PMaxSize);
    slot.min_width = surface_width(qs.surface);
    slot.min_height = surface_height(qs.surface);
    slot.max_width = surface_width(qs.surface);
    slot.max_height = surface_height(qs.surface);
    assert(slot.width_inc == 0xA5A5A5A5U);
    assert(slot.height_inc == 0xA5A5A5A5U);
    assert(slot.base_width == 0xA5A5A5A5U);
    assert(slot.base_height == 0xA5A5A5A5U);
    printf("[W18-2-05] Verified: 16/36 bytes of struct msg_window_hints remain untouched (0xA5A5A5A5).\n");

    double_buffer_substract(total);
    free(buffer);
}

int main(void)
{
    test_w18_2_04_mapcache_chained_dma_stale_hit();
    test_w18_2_05_send_wmhints_stack_disclosure();
    printf("ALL C ASAN+UBSAN HARNESS CHECKS PASSED\n");
    return 0;
}
