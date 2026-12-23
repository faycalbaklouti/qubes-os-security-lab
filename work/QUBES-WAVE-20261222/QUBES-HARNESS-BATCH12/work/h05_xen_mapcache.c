#include TARGET_MAPCACHE_FILE

uint32_t xen_domid = 1;
xenforeignmemory_handle *xen_fmem = (xenforeignmemory_handle *)0x1;

static int live_maps = 0;
static int total_map_calls = 0;
static int total_ram_remove = 0;
static bool hole_enabled = false;
static uint64_t hole_pfn = 0;
static char fake_gnttab;

bool xen_mr_is_grants(const MemoryRegion *mr) { (void)mr; return false; }
bool runstate_check(RunState state) { (void)state; return false; }
void bdrv_drain_all(void) {}
void ram_block_notify_add(void *host, size_t size, size_t max_size) {
    (void)host; (void)size; (void)max_size;
}
void ram_block_notify_remove(void *host, size_t size, size_t max_size) {
    (void)host; (void)size; (void)max_size;
    total_ram_remove++;
}

xengnttab_handle *xengnttab_open(struct xentoollog_logger *logger, unsigned open_flags) {
    (void)logger; (void)open_flags;
    return (xengnttab_handle *)&fake_gnttab;
}
void *xengnttab_map_domain_grant_refs(xengnttab_handle *xgt, uint32_t count,
                                      uint32_t domid, uint32_t *refs, int prot) {
    (void)xgt; (void)count; (void)domid; (void)refs; (void)prot;
    return NULL;
}
int xengnttab_unmap(xengnttab_handle *xgt, void *start_address, uint32_t count) {
    (void)xgt; (void)start_address; (void)count;
    return 0;
}

void *xenforeignmemory_map2(xenforeignmemory_handle *fmem, uint32_t dom,
                            void *addr, int prot, int flags, size_t pages,
                            const xen_pfn_t arr[], int err[]) {
    (void)fmem; (void)dom;
    void *p = mmap(addr, pages * XC_PAGE_SIZE, prot,
                   MAP_PRIVATE | MAP_ANONYMOUS | flags, -1, 0);
    if (p == MAP_FAILED) return NULL;
    for (size_t i = 0; i < pages; i++) {
        if (hole_enabled && arr[i] == hole_pfn) {
            err[i] = -ENOENT;
        } else {
            err[i] = 0;
        }
    }
    total_map_calls++;
    live_maps++;
    return p;
}

static bool is_page_mapped(void *p) {
    unsigned char vec = 0;
    return mincore(p, XC_PAGE_SIZE, &vec) == 0;
}

static int count_chain_nodes(MapCacheEntry *head) {
    int n = 0;
    for (MapCacheEntry *e = head->next; e; e = e->next) n++;
    return n;
}

int main(void) {
    xen_map_cache_init(NULL, NULL);
    unsigned long nb = mapcache->nr_buckets;
    unsigned long bsz = mapcache->bucket_size;
    printf("INIT: nr_buckets=%lu bucket_size=%lu\n", nb, bsz);

    hwaddr b = 7;
    hwaddr addr0 = b * bsz;
    hwaddr addr1 = (b + nb) * bsz;
    hwaddr addr2 = (b + 2 * nb) * bsz;

    uint8_t *p0 = xen_map_cache(NULL, addr0, bsz, 0, 1, true, false);
    uint8_t *p1 = xen_map_cache(NULL, addr1, bsz, 0, 1, true, false);
    uint8_t *p2 = xen_map_cache(NULL, addr2, bsz, 0, 1, true, false);
    MapCacheEntry *head = &mapcache->entry[b];
    printf("[5A-LOCKED] chain_len=%d head_lock=%u p1_mapped=%d p2_mapped=%d\n",
           count_chain_nodes(head), head->lock, is_page_mapped(p1), is_page_mapped(p2));

    xen_invalidate_map_cache_entry(p0);
    xen_invalidate_map_cache_entry(p1);
    xen_invalidate_map_cache_entry(p2);
    printf("[5A-AFTER-UNLOCK] chain_len=%d head_mapped=%d p1_mapped=%d p2_mapped=%d ram_remove=%d\n",
           count_chain_nodes(head),
           head->vaddr_base ? is_page_mapped(head->vaddr_base) : 0,
           is_page_mapped(p1), is_page_mapped(p2), total_ram_remove);

    xen_invalidate_map_cache();
    printf("[5A-AFTER-FULL-INVALIDATE] chain_len=%d head_vaddr=%p p1_still_mapped=%d p2_still_mapped=%d\n",
           count_chain_nodes(head), (void *)head->vaddr_base,
           is_page_mapped(p1), is_page_mapped(p2));

    hwaddr b2 = 11;
    hwaddr base2 = b2 * bsz;
    hole_enabled = true;
    hole_pfn = (b2 << (mapcache->bucket_shift - XC_PAGE_SHIFT)) + 5;
    uint8_t *q0 = xen_map_cache(NULL, base2, XC_PAGE_SIZE, 0, 1, true, false);
    hole_enabled = false;
    uint8_t *q1 = xen_map_cache(NULL, base2 + 5 * XC_PAGE_SIZE, XC_PAGE_SIZE, 0, 1, true, false);
    MapCacheEntry *head2 = &mapcache->entry[b2];
    printf("[5B-SETUP] head2_paddr=%lu head2_lock=%u chain_len=%d chain_lock=%u\n",
           (unsigned long)head2->paddr_index, head2->lock,
           count_chain_nodes(head2), head2->next ? head2->next->lock : 0);

    xen_invalidate_map_cache_entry(q0);
    printf("[5B-AFTER-FREE-Q0] head2_paddr=%lu head2_lock=%u head2_vaddr=%p chain_lock=%u\n",
           (unsigned long)head2->paddr_index, head2->lock, (void *)head2->vaddr_base,
           head2->next ? head2->next->lock : 0);

    xen_invalidate_map_cache_entry(q1);
    printf("[5B-AFTER-FREE-Q1] head2_lock=%u (UINT32_MAX=%u underflow=%d) chain_present=%d chain_lock=%u\n",
           head2->lock, UINT32_MAX, head2->lock == UINT32_MAX,
           head2->next != NULL, head2->next ? head2->next->lock : 0);

    return 0;
}
