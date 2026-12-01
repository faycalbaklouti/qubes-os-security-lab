/*
 * Defensive unit/regression harness for H10-02:
 * Xen 4.19.6 xen/arch/x86/mm/physmap.c:guest_physmap_add_page() +
 * xen/common/grant_table.c:gnttab_transfer() / xen/common/memory.c:memory_exchange()
 * unreferenced page_info M2P overwrite race when !paging_mode_translate(e) && !need_iommu_pt_sync(e).
 */
#include <assert.h>
#include <errno.h>
#include <pthread.h>
#include <stdatomic.h>
#include <stdbool.h>
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>

#define INVALID_M2P_ENTRY (~0UL)
#define SHARED_M2P_ENTRY  (~0UL - 1UL)
#define PGC_allocated     (1UL << 31)
#define PGC_count_mask    ((1UL << 28) - 1UL)

#define PAGE_SHIFT        12
#define _PAGE_PRESENT     0x001UL
#define _PAGE_RW          0x002UL
#define _PAGE_USER        0x004UL
#define _PAGE_ACCESSED    0x020UL
#define _PAGE_DIRTY       0x040UL
#define PTE_FLAGS_MASK    0xfffUL
#define XEN_PTE_MFN_MASK  0x000ffffffffff000ULL

struct domain {
    uint16_t domain_id;
    bool paging_mode_translate;
    bool need_iommu_pt_sync;
    pthread_mutex_t page_alloc_lock;
    unsigned int tot_pages;
};

struct page_info {
    unsigned long mfn;
    _Atomic(struct domain *) owner;
    atomic_ulong count_info;
};

#define NR_MFNS 64
static struct page_info g_frame_table[NR_MFNS];
static atomic_ulong machine_to_phys_mapping[NR_MFNS];
static pthread_mutex_t g_heap_lock = PTHREAD_MUTEX_INITIALIZER;
static unsigned long g_domheap_freelist[NR_MFNS];
static size_t g_domheap_top = 0;

static void set_gpfn_from_mfn(unsigned long mfn, unsigned long pfn)
{
    assert(mfn < NR_MFNS);
    atomic_store(&machine_to_phys_mapping[mfn], pfn);
}

static unsigned long get_gpfn_from_mfn(unsigned long mfn)
{
    assert(mfn < NR_MFNS);
    return atomic_load(&machine_to_phys_mapping[mfn]);
}

static void free_domheap_page(struct page_info *pg)
{
    pthread_mutex_lock(&g_heap_lock);
    atomic_store(&pg->owner, NULL);
    atomic_store(&pg->count_info, 0);
    set_gpfn_from_mfn(pg->mfn, INVALID_M2P_ENTRY);
    g_domheap_freelist[g_domheap_top++] = pg->mfn;
    pthread_mutex_unlock(&g_heap_lock);
}

static struct page_info *alloc_domheap_page_no_owner(void)
{
    pthread_mutex_lock(&g_heap_lock);
    assert(g_domheap_top > 0);
    unsigned long mfn = g_domheap_freelist[--g_domheap_top];
    struct page_info *pg = &g_frame_table[mfn];
    pthread_mutex_unlock(&g_heap_lock);
    return pg;
}

static bool get_page(struct page_info *page, const struct domain *domain)
{
    unsigned long x, nx, y = atomic_load(&page->count_info);
    do {
        x = y;
        nx = x + 1;
        if ((x & PGC_count_mask) == 0 ||
            atomic_load(&page->owner) != domain)
            return false;
    } while (!atomic_compare_exchange_weak(&page->count_info, &y, nx));
    return true;
}

static void put_page(struct page_info *page)
{
    unsigned long prev = atomic_fetch_sub(&page->count_info, 1);
    assert((prev & PGC_count_mask) >= 1);
    if ((prev & PGC_count_mask) == 1)
        free_domheap_page(page);
}

/* Models assign_pages(..., MEMF_no_refcount) in xen/common/page_alloc.c:2362-2440 */
static int assign_pages_no_refcount(struct page_info *pg, struct domain *d)
{
    pthread_mutex_lock(&d->page_alloc_lock);
    atomic_store(&pg->owner, d);
    /* Visible in domain ownership with count 1 (PGC_allocated | 1), zero caller ref */
    atomic_store(&pg->count_info, PGC_allocated | 1UL);
    pthread_mutex_unlock(&d->page_alloc_lock);
    return 0;
}

/* Models guest_remove_page() (XENMEM_decrease_reservation) in xen/common/memory.c:294-435 */
static int guest_remove_page(struct domain *d, unsigned long gmfn)
{
    unsigned long mfn = gmfn; /* !paging_mode_translate(d) */
    struct page_info *page = &g_frame_table[mfn];

    if (!get_page(page, d))
        return -EINVAL;

    /* test_and_clear_bit(_PGC_allocated, &page->count_info) -> put_page(page) */
    unsigned long old = atomic_fetch_and(&page->count_info, ~PGC_allocated);
    if (old & PGC_allocated)
        put_page(page);

    put_page(page);
    return 0;
}

/* Models guest_physmap_add_page() in xen/arch/x86/mm/physmap.c:18-54 */
static int guest_physmap_add_page(struct domain *d, unsigned long gfn, unsigned long mfn)
{
    if (!d->paging_mode_translate) {
        struct page_info *page = &g_frame_table[mfn];
#ifdef FIX_APPLIED
        if (!get_page(page, d))
            return -EINVAL;
        set_gpfn_from_mfn(mfn, gfn);
        put_page(page);
#else
        if (!d->need_iommu_pt_sync) {
            /* nothing -- bug in physmap.c:40-41! */
            (void)page;
        }
        set_gpfn_from_mfn(mfn, gfn);
#endif
        return 0;
    }
    return 0;
}

/* Models Linux PV dom0 pte_mfn_to_pfn() in arch/x86/xen/mmu_pv.c:376-390 */
static unsigned long dom0_p2m[NR_MFNS];
static uint64_t dom0_pte_mfn_to_pfn(uint64_t pteval)
{
    if (pteval & _PAGE_PRESENT) {
        unsigned long mfn = (pteval & XEN_PTE_MFN_MASK) >> PAGE_SHIFT;
        unsigned long pfn = get_gpfn_from_mfn(mfn);
        if (pfn >= NR_MFNS || dom0_p2m[pfn] != mfn)
            pfn = ~0UL;
        uint64_t flags = pteval & PTE_FLAGS_MASK;
        if (pfn == ~0UL)
            pteval = flags & ~_PAGE_PRESENT; /* Fake swap PTE if flags != 0! */
        else
            pteval = ((uint64_t)pfn << PAGE_SHIFT) | flags;
    }
    return pteval;
}

struct race_ctx {
    struct domain *dom_e;
    struct domain *dom0;
    unsigned long target_mfn;
    unsigned long dom0_pfn;
    unsigned long attacker_gfn;
    pthread_barrier_t b_assigned;
    pthread_barrier_t b_reallocated;
    int physmap_rc;
};

static void *transferee_and_dom0_thread(void *arg)
{
    struct race_ctx *ctx = arg;

    pthread_barrier_wait(&ctx->b_assigned);

    /* PV transferee e immediately frees target_mfn via XENMEM_decrease_reservation */
    int rc = guest_remove_page(ctx->dom_e, ctx->target_mfn);
    assert(rc == 0);

    /* PV dom0 reallocates target_mfn from domheap and maps it into its page table */
    struct page_info *reused = alloc_domheap_page_no_owner();
    assert(reused->mfn == ctx->target_mfn);
    assign_pages_no_refcount(reused, ctx->dom0);
    dom0_p2m[ctx->dom0_pfn] = reused->mfn;
    set_gpfn_from_mfn(reused->mfn, ctx->dom0_pfn);

    pthread_barrier_wait(&ctx->b_reallocated);
    return NULL;
}

int main(void)
{
    for (unsigned long i = 0; i < NR_MFNS; i++) {
        g_frame_table[i].mfn = i;
        set_gpfn_from_mfn(i, INVALID_M2P_ENTRY);
        dom0_p2m[i] = ~0UL;
    }

    struct domain dom0 = { .domain_id = 0, .paging_mode_translate = false, .need_iommu_pt_sync = true,
                           .page_alloc_lock = PTHREAD_MUTEX_INITIALIZER };
    struct domain stubdom_d = { .domain_id = 65, .paging_mode_translate = false, .need_iommu_pt_sync = false,
                                .page_alloc_lock = PTHREAD_MUTEX_INITIALIZER };
    struct domain stubdom_e = { .domain_id = 2, .paging_mode_translate = false, .need_iommu_pt_sync = false,
                                .page_alloc_lock = PTHREAD_MUTEX_INITIALIZER };
    (void)stubdom_d;

    /* Prepare page 17 being transferred in gnttab_transfer / memory_exchange */
    struct page_info *page = &g_frame_table[17];
    struct race_ctx ctx = {
        .dom_e = &stubdom_e,
        .dom0 = &dom0,
        .target_mfn = 17,
        .dom0_pfn = 5,
        .attacker_gfn = SHARED_M2P_ENTRY,
    };
    pthread_barrier_init(&ctx.b_assigned, NULL, 2);
    pthread_barrier_init(&ctx.b_reallocated, NULL, 2);

    pthread_t th;
    assert(pthread_create(&th, NULL, transferee_and_dom0_thread, &ctx) == 0);

    /* gnttab_transfer line 2459 / memory_exchange line 741: assign_pages(..., MEMF_no_refcount) */
    assign_pages_no_refcount(page, &stubdom_e);
    pthread_barrier_wait(&ctx.b_assigned);

    /* Window while put_gfn / grant_read_lock / __copy_from_guest executes */
    pthread_barrier_wait(&ctx.b_reallocated);

    /* gnttab_transfer line 2501 / memory_exchange line 778: guest_physmap_add_page */
    ctx.physmap_rc = guest_physmap_add_page(&stubdom_e, ctx.attacker_gfn, ctx.target_mfn);

    pthread_join(th, NULL);
    pthread_barrier_destroy(&ctx.b_assigned);
    pthread_barrier_destroy(&ctx.b_reallocated);

    uint64_t hw_pte = (ctx.target_mfn << PAGE_SHIFT) | _PAGE_PRESENT | _PAGE_RW | _PAGE_ACCESSED | _PAGE_DIRTY;
    uint64_t linux_pte = dom0_pte_mfn_to_pfn(hw_pte);
    unsigned long final_m2p = get_gpfn_from_mfn(ctx.target_mfn);

#ifdef FIX_APPLIED
    assert(ctx.physmap_rc == -EINVAL);
    assert(final_m2p == ctx.dom0_pfn);
    assert((linux_pte & _PAGE_PRESENT) != 0);
    assert((linux_pte >> PAGE_SHIFT) == ctx.dom0_pfn);
    printf("PASS: FIX_APPLIED rejected freed/reallocated page (rc=%d), preserved dom0 M2P=%lu and PTE=0x%lx.\n",
           ctx.physmap_rc, final_m2p, (unsigned long)linux_pte);
    return 0;
#else
    printf("UNPATCHED: guest_physmap_add_page rc=%d, dom0 page owner=%u, corrupted M2P[17]=0x%lx (expected %lu), dom0 linux_pte=0x%lx (PRESENT=%d, non-zero swap-like flags=0x%lx)\n",
           ctx.physmap_rc,
           atomic_load(&page->owner)->domain_id,
           final_m2p, ctx.dom0_pfn,
           (unsigned long)linux_pte,
           (int)(linux_pte & _PAGE_PRESENT),
           (unsigned long)linux_pte);
    if (final_m2p != ctx.dom0_pfn && (linux_pte & _PAGE_PRESENT) == 0 && linux_pte != 0)
        return 1; /* Pre-fix invariant violated as expected */
    return 0;
#endif
}
