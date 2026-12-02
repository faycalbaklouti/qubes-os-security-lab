/*
 * Defensive regression test for Finding 2:
 *   xen/arch/x86/domain.c: arch_domain_soft_reset() calls
 *   page_get_owner_and_reference(page) without checking the return value
 *   (ASSERT only, compiled out in release builds) and then unconditionally
 *   calls put_page(page), underflowing page->count_info from PGC_xen_heap|0
 *   (0x4000000000000000) to 0x3fffffffffffffff (PGC_state_free), causing BUG()
 *   in mark_page_free() on domain teardown.
 */
#include <assert.h>
#include <stdbool.h>
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>

#define PG_shift(idx)        (64 - (idx))
#define PG_mask(x, idx)      ((uint64_t)(x) << PG_shift(idx))

#define PGC_allocated        PG_mask(1, 1)  /* 0x8000000000000000 */
#define PGC_xen_heap         PG_mask(1, 2)  /* 0x4000000000000000 */
#define PGC_extra            PG_mask(1, 3)  /* 0x2000000000000000 */
#define PGC_broken           PG_mask(1, 4)  /* 0x1000000000000000 */
#define PGC_state            PG_mask(3, 6)  /* 0x0c00000000000000 */
#define PGC_state_inuse      PG_mask(0, 6)
#define PGC_state_offlining  PG_mask(1, 6)
#define PGC_state_offlined   PG_mask(2, 6)
#define PGC_state_free       PG_mask(3, 6)
#define PGC_count_width      PG_shift(6)
#define PGC_count_mask       ((1ULL << PGC_count_width) - 1) /* 0x03ffffffffffffff */

#define INVALID_GFN          (~0ULL)

struct domain;
struct page_info {
    uint64_t count_info;
    struct domain *owner;
    uint64_t m2p_gfn;
    bool on_xenpage_list;
};

struct domain {
    unsigned int domid;
    struct page_info shared_info_page;
    unsigned int xenheap_pages;
};

static struct domain *page_get_owner_and_reference(struct page_info *page)
{
    uint64_t x = page->count_info;
    if ( ((x + 2) & PGC_count_mask) <= 2 )
        return NULL;
    page->count_info = x + 1;
    return page->owner;
}

static bool get_page(struct page_info *page, struct domain *d)
{
    struct domain *owner = page_get_owner_and_reference(page);
    if ( owner == d )
        return true;
    if ( owner )
        page->count_info--;
    return false;
}

static void put_page(struct page_info *page)
{
    uint64_t nx = page->count_info - 1;
    page->count_info = nx;
    if ( (nx & PGC_count_mask) == 0 )
    {
        if ( page->count_info & PGC_xen_heap )
        {
            page->on_xenpage_list = false;
            page->owner->xenheap_pages--;
        }
    }
}

static void put_page_alloc_ref(struct page_info *page)
{
    if ( page->count_info & PGC_allocated )
    {
        page->count_info &= ~PGC_allocated;
        put_page(page);
    }
}

/* Models guest_remove_page() on shared_info GFN */
static int guest_remove_shared_info(struct domain *d)
{
    struct page_info *page = &d->shared_info_page;
    if ( !get_page(page, d) )
        return -1;
    page->m2p_gfn = INVALID_GFN;
    put_page_alloc_ref(page);
    put_page(page);
    return 0;
}

/* Models arch_domain_soft_reset() in xen/arch/x86/domain.c:1007-1071 */
static int arch_domain_soft_reset(struct domain *d)
{
    struct page_info *page = &d->shared_info_page;
    struct domain *owner = page_get_owner_and_reference(page);

#if FIXED
    if ( owner != d )
    {
        if ( owner )
            put_page(page);
        return -22; /* -EINVAL */
    }
#else
    (void)owner; /* Release build: ASSERT(owner == d) is compiled out! */
#endif

    if ( page->m2p_gfn == INVALID_GFN )
        goto exit_put_page;

exit_put_page:
    put_page(page);
    return 0;
}

/* Models free_xenheap_pages() -> mark_page_free() in xen/common/page_alloc.c:1430 */
static bool free_xenheap_and_mark_free(struct page_info *pg)
{
    pg->count_info &= ~PGC_xen_heap;
    switch ( pg->count_info & PGC_state )
    {
    case PGC_state_inuse:
        if ( pg->count_info & PGC_broken )
            return false; /* BUG_ON(pg->count_info & PGC_broken) */
        pg->count_info = PGC_state_free;
        return true;
    case PGC_state_offlining:
        pg->count_info = (pg->count_info & PGC_broken) | PGC_state_offlined;
        return true;
    default:
        return false; /* BUG() in mark_page_free()! */
    }
}

int main(void)
{
    struct domain d = {
        .domid = 64,
        .xenheap_pages = 1,
        .shared_info_page = {
            .count_info = PGC_allocated | PGC_xen_heap | 1ULL,
            .owner = &d,
            .m2p_gfn = 0xfefffULL,
            .on_xenpage_list = true,
        },
    };

    /* Step 1: HVM guest calls XENMEM_decrease_reservation on shared_info GFN */
    assert(guest_remove_shared_info(&d) == 0);
    assert(d.shared_info_page.count_info == PGC_xen_heap);
    assert(d.xenheap_pages == 0);

    /* Step 2: HVM guest triggers SHUTDOWN_soft_reset -> arch_domain_soft_reset() */
    int rc = arch_domain_soft_reset(&d);
#if FIXED
    assert(rc == -22);
    assert(d.shared_info_page.count_info == PGC_xen_heap);
#else
    assert(rc == 0);
    assert(d.shared_info_page.count_info == 0x3fffffffffffffffULL);
#endif

    /* Step 3: Domain teardown calls free_xenheap_page(d->shared_info) -> mark_page_free() */
    if ( !free_xenheap_and_mark_free(&d.shared_info_page) )
    {
        fprintf(stderr, "FAIL: Ring -1 BUG() in mark_page_free(): count_info=0x%016llx (PGC_state=%llu)\n",
                (unsigned long long)d.shared_info_page.count_info,
                (unsigned long long)((d.shared_info_page.count_info & PGC_state) >> PG_shift(6)));
        return 1;
    }

    printf("PASS: arch_domain_soft_reset cleanly rejects unreferenced shared_info; teardown safe\n");
    return 0;
}
