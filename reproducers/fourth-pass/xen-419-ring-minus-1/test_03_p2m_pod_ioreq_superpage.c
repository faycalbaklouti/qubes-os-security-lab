/*
 * Defensive regression test for Finding 3:
 *   1) xen/arch/x86/mm/p2m-pod.c: p2m_pod_zero_check_superpage() accepts
 *      p2m_ioreq_server (because p2m_is_ram(p2m_ioreq_server) is true),
 *      replaces the L1 table with a 2MiB PoD entry, and on full zero-check
 *      failure calls p2m_set_entry(..., PAGE_ORDER_2M, p2m_ioreq_server),
 *      triggering BUG_ON(level > 1 && nt == p2m_ioreq_server) in p2m_entry_modify().
 *   2) xen/arch/x86/mm/p2m-ept.c: ept_free_entry() (and p2m-pt.c: p2m_free_entry())
 *      frees L1 tables replaced by a 2MiB superpage without decrementing
 *      p2m->ioreq.entry_count.
 */
#include <assert.h>
#include <stdbool.h>
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>

#define SUPERPAGE_PAGES 512
#define PAGE_ORDER_4K   0
#define PAGE_ORDER_2M   9

typedef enum {
    p2m_ram_rw = 0,
    p2m_invalid = 1,
    p2m_ram_logdirty = 2,
    p2m_ram_ro = 3,
    p2m_populate_on_demand = 6,
    p2m_map_foreign = 14,
    p2m_ioreq_server = 15,
} p2m_type_t;

#if FIXED
static bool p2m_is_pageable(p2m_type_t t)
{
    return t == p2m_ram_rw || t == p2m_ram_logdirty;
}
#else
static bool p2m_is_ram(p2m_type_t t)
{
    return t == p2m_ram_rw || t == p2m_ram_logdirty ||
           t == p2m_ram_ro || t == p2m_ioreq_server;
}
#endif

struct ept_l1_table {
    p2m_type_t type[SUPERPAGE_PAGES];
    uint64_t mfn[SUPERPAGE_PAGES];
    bool valid[SUPERPAGE_PAGES];
};

struct p2m_domain {
    /* Models one 2MiB L2 slot */
    bool l2_is_superpage;
    p2m_type_t l2_type;
    uint64_t l2_mfn;
    struct ept_l1_table *l1;
    unsigned long ioreq_entry_count;
    bool bug_on_hit;
};

static int p2m_entry_modify(struct p2m_domain *p2m, p2m_type_t nt, p2m_type_t ot,
                            unsigned int level)
{
    if ( level > 1 && (nt == p2m_ioreq_server || nt == p2m_map_foreign) )
    {
        p2m->bug_on_hit = true;
        return -1;
    }
    if ( level != 1 || nt == ot )
        return 0;
    if ( nt == p2m_ioreq_server )
        p2m->ioreq_entry_count++;
    if ( ot == p2m_ioreq_server )
    {
        assert(p2m->ioreq_entry_count > 0);
        p2m->ioreq_entry_count--;
    }
    return 0;
}

static void ept_free_entry_l1(struct p2m_domain *p2m, struct ept_l1_table *l1)
{
    if ( !l1 )
        return;
#if FIXED
    for ( unsigned int i = 0; i < SUPERPAGE_PAGES; i++ )
    {
        if ( l1->valid[i] && l1->type[i] == p2m_ioreq_server )
        {
            assert(p2m->ioreq_entry_count > 0);
            p2m->ioreq_entry_count--;
        }
    }
#else
    (void)p2m; /* BUG: forgets to decrement p2m->ioreq.entry_count for freed L1 leaf entries */
#endif
    free(l1);
}

static int ept_set_entry_2m(struct p2m_domain *p2m, uint64_t mfn0, p2m_type_t p2mt)
{
    struct ept_l1_table *old_l1 = p2m->l2_is_superpage ? NULL : p2m->l1;
    if ( p2m_entry_modify(p2m, p2mt, p2m->l2_type, 2) != 0 )
        return -1;
    p2m->l2_is_superpage = true;
    p2m->l2_type = p2mt;
    p2m->l2_mfn = mfn0;
    p2m->l1 = NULL;
    if ( old_l1 )
        ept_free_entry_l1(p2m, old_l1);
    return 0;
}

static int p2m_pod_zero_check_superpage(struct p2m_domain *p2m,
                                        uint64_t page_data[SUPERPAGE_PAGES][512])
{
    p2m_type_t type0 = p2m_invalid;
    uint64_t mfn0 = 0;
    bool reset = false;

    assert(!p2m->l2_is_superpage && p2m->l1 != NULL);

    for ( unsigned int i = 0; i < SUPERPAGE_PAGES; i++ )
    {
        p2m_type_t type = p2m->l1->type[i];
        uint64_t mfn = p2m->l1->mfn[i];

#if FIXED
        if ( !p2m_is_pageable(type) )
            return 0;
#else
        if ( !p2m_is_ram(type) )
            return 0;
#endif
        if ( i == 0 )
        {
            mfn0 = mfn;
            type0 = type;
        }
        else if ( type != type0 || mfn != mfn0 + i )
            return 0;
    }

    /* Quick zero-check: first 16 qwords (128 bytes) */
    for ( unsigned int i = 0; i < SUPERPAGE_PAGES; i++ )
        for ( unsigned int j = 0; j < 16; j++ )
            if ( page_data[i][j] != 0 )
                return 0;

    /* Temporarily mark 2MiB PoD */
    if ( ept_set_entry_2m(p2m, ~0ULL, p2m_populate_on_demand) != 0 )
        return 0;

    /* Full zero-check: all 512 qwords */
    for ( unsigned int i = 0; i < SUPERPAGE_PAGES && !reset; i++ )
        for ( unsigned int j = 0; j < 512; j++ )
            if ( page_data[i][j] != 0 )
            {
                reset = true;
                break;
            }

    if ( reset )
    {
        ept_set_entry_2m(p2m, mfn0, type0);
        return 0;
    }

    return SUPERPAGE_PAGES;
}

int main(void)
{
    static uint64_t pages[SUPERPAGE_PAGES][512];
    memset(pages, 0, sizeof(pages));
    /* Bytes 0..127 are 0 (passes quick check); qword 16 (byte 128) is non-zero */
    pages[0][16] = 1;

    /* Test A: p2m_pod_zero_check_superpage on 512 p2m_ioreq_server entries */
    struct p2m_domain p2m = { 0 };
    p2m.l1 = calloc(1, sizeof(*p2m.l1));
    assert(p2m.l1 != NULL);
    for ( unsigned int i = 0; i < SUPERPAGE_PAGES; i++ )
    {
        p2m.l1->valid[i] = true;
        p2m.l1->type[i] = p2m_ioreq_server;
        p2m.l1->mfn[i] = 0x20000ULL + i;
        p2m.ioreq_entry_count++;
    }

    p2m_pod_zero_check_superpage(&p2m, pages);
    if ( p2m.bug_on_hit )
    {
        fprintf(stderr, "FAIL: Ring -1 BUG_ON(level > 1 && nt == p2m_ioreq_server) hit in p2m_entry_modify()\n");
        free(p2m.l1);
        return 1;
    }
    assert(p2m.ioreq_entry_count == SUPERPAGE_PAGES);
    assert(!p2m.l2_is_superpage);

    /* Test B: 2MiB superpage overwrite via p2m_add_page(order=9) must not leak ioreq.entry_count */
    assert(ept_set_entry_2m(&p2m, 0x40000ULL, p2m_ram_rw) == 0);
    if ( p2m.ioreq_entry_count != 0 )
    {
        fprintf(stderr, "FAIL: p2m->ioreq.entry_count leaked (%lu != 0) after 2MiB overwrite\n",
                p2m.ioreq_entry_count);
        return 1;
    }

    printf("PASS: PoD skips p2m_ioreq_server/p2m_ram_ro and ept_free_entry accounts ioreq entries\n");
    return 0;
}
