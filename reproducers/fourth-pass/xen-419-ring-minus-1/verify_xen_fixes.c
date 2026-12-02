/*
 * Defensive unit-test verification harness for Xen 4.19.6 (Qubes OS 4.3.2)
 * Ring -1 memory-safety / refcount audit findings.
 *
 * Compiled with:
 *   gcc -Wall -Wextra -Werror -fsanitize=address,undefined -g -O1
 *
 * Modes:
 *   -DPATCHED=0 : Faithful model of unpatched Xen 4.19.6-6 C logic
 *   -DPATCHED=1 : Faithful model with our 3 defensive patches applied
 */

#include <assert.h>
#include <stdbool.h>
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>

#ifndef PATCHED
#define PATCHED 0
#endif

#define PAGE_SIZE 4096U
#define MAX_PAGES 16U
#define INVALID_GFN (~0UL)
#define INVALID_MFN (~0UL)

#define PGC_allocated  (1UL << 62)
#define PGC_count_mask ((1UL << 56) - 1UL)

#define PGT_none          0U
#define PGT_writable_page (1U << 28)
#define PGT_l1_page_table (2U << 28)
#define PGT_type_mask     (7U << 28)
#define PGT_count_mask    ((1U << 24) - 1U)

typedef enum {
    p2m_invalid = 0,
    p2m_ram_rw = 1,
    p2m_grant_map_rw = 7,
    p2m_grant_map_ro = 8,
} p2m_type_t;

static inline bool p2m_is_ram(p2m_type_t t) { return t == p2m_ram_rw; }
static inline bool p2m_is_grant(p2m_type_t t)
{
    return t == p2m_grant_map_rw || t == p2m_grant_map_ro;
}
static inline bool p2m_is_valid(p2m_type_t t)
{
    return t == p2m_ram_rw || p2m_is_grant(t);
}

struct domain;

struct page_info {
    unsigned long mfn;
    uint64_t count_info;
    uint32_t type_info;
    struct domain *owner;
    uint8_t *host_ram; /* Heap-allocated 4KiB page to let ASan catch real UAF */
    bool freed;
};

struct p2m_entry {
    unsigned long mfn;
    p2m_type_t type;
};

struct domain {
    unsigned int domid;
    bool is_hvm;
    bool crashed;
    struct p2m_entry p2m[MAX_PAGES];
};

static struct page_info g_pages[MAX_PAGES];
static unsigned long g_m2p[MAX_PAGES];

static void reset_mm(void)
{
    for ( unsigned int i = 0; i < MAX_PAGES; i++ )
    {
        if ( g_pages[i].host_ram && !g_pages[i].freed )
            free(g_pages[i].host_ram);
        memset(&g_pages[i], 0, sizeof(g_pages[i]));
        g_pages[i].mfn = i;
        g_m2p[i] = INVALID_GFN;
    }
}

static struct page_info *alloc_dom_page(struct domain *d, unsigned int idx)
{
    struct page_info *pg = &g_pages[idx];
    pg->mfn = idx;
    pg->count_info = PGC_allocated | 1UL;
    pg->type_info = PGT_none;
    pg->owner = d;
    pg->host_ram = calloc(1, PAGE_SIZE);
    assert(pg->host_ram != NULL);
    pg->freed = false;
    return pg;
}

static bool get_page(struct page_info *pg, const struct domain *d)
{
    if ( pg->freed || pg->owner != d || (pg->count_info & PGC_count_mask) == 0 )
        return false;
    pg->count_info++;
    return true;
}

static void put_page(struct page_info *pg)
{
    assert((pg->count_info & PGC_count_mask) > 0);
    pg->count_info--;
    if ( (pg->count_info & PGC_count_mask) == 0 )
    {
        assert((pg->type_info & PGT_count_mask) == 0);
        pg->type_info = 0;
        pg->owner = NULL;
        free(pg->host_ram); /* Real heap free -> ASan detects any subsequent R/W */
        pg->freed = true;
    }
}

static void put_page_alloc_ref(struct page_info *pg)
{
    if ( pg->count_info & PGC_allocated )
    {
        pg->count_info &= ~PGC_allocated;
        assert((pg->count_info & PGC_count_mask) > 1);
        put_page(pg);
    }
}

static bool get_page_type(struct page_info *pg, uint32_t type)
{
    uint32_t cur_type = pg->type_info & PGT_type_mask;
    uint32_t cur_cnt  = pg->type_info & PGT_count_mask;

    if ( cur_cnt == 0 )
    {
        pg->type_info = type | 1U;
        return true;
    }
    if ( cur_type != type )
        return false;
    pg->type_info = type | (cur_cnt + 1U);
    return true;
}

static void put_page_type(struct page_info *pg)
{
    uint32_t cur_cnt = pg->type_info & PGT_count_mask;
    assert(cur_cnt > 0);
    pg->type_info = (pg->type_info & PGT_type_mask) | (cur_cnt - 1U);
}

static void put_page_and_type(struct page_info *pg)
{
    put_page_type(pg);
    put_page(pg);
}

static int p2m_add_page(struct domain *d, unsigned long gfn, unsigned long mfn,
                        p2m_type_t t)
{
    d->p2m[gfn].mfn = mfn;
    d->p2m[gfn].type = t;
    if ( !p2m_is_grant(t) )
        g_m2p[mfn] = gfn;
    return 0;
}

/* Faithful model of xen/arch/x86/mm/p2m.c:p2m_remove_entry() */
static int p2m_remove_page(struct domain *d, unsigned long gfn, unsigned long mfn)
{
    p2m_type_t t = d->p2m[gfn].type;
    unsigned long cur_mfn = d->p2m[gfn].mfn;

    if ( p2m_is_valid(t) && cur_mfn != mfn )
        return -1; /* -EILSEQ */

    if ( !p2m_is_grant(t) && cur_mfn < MAX_PAGES )
        g_m2p[cur_mfn] = INVALID_GFN;

    d->p2m[gfn].mfn = INVALID_MFN;
    d->p2m[gfn].type = p2m_invalid;
    return 0;
}

/* Faithful model of xen/common/memory.c:guest_remove_page() */
static int guest_remove_page(struct domain *d, unsigned long gfn)
{
    p2m_type_t t = d->p2m[gfn].type;
    unsigned long mfn = d->p2m[gfn].mfn;

    if ( t == p2m_invalid )
        return -1;

    struct page_info *pg = &g_pages[mfn];
    if ( !get_page(pg, d) )
        return -1;

    int rc = p2m_remove_page(d, gfn, mfn);
    if ( !rc )
        put_page_alloc_ref(pg);

    put_page(pg);
    return rc;
}

/* ============================================================================
 * FINDING 1: xen/arch/x86/hvm/ioreq.c + xen/common/ioreq.c P2M Page UAF
 * ============================================================================ */

struct ioreq_t {
    uint64_t addr;
    uint64_t data;
    uint32_t count;
    uint32_t size;
    uint32_t vp_eport;
    uint16_t pad;
    uint8_t state;
    uint8_t dir;
};

struct shared_iopage {
    struct ioreq_t vcpu_ioreq[4];
};

struct ioreq_page {
    unsigned long gfn;
    struct page_info *page;
    void *va;
#if PATCHED
    bool p2m_removed;
#endif
};

struct ioreq_server {
    struct domain *target;
    struct ioreq_page ioreq;
    bool enabled;
};

static int hvm_map_ioreq_gfn(struct ioreq_server *s, unsigned long gfn)
{
    struct domain *d = s->target;
    if ( d->p2m[gfn].type != p2m_ram_rw )
        return -1;
    struct page_info *pg = &g_pages[d->p2m[gfn].mfn];
    if ( !get_page(pg, d) )
        return -1;
    if ( !get_page_type(pg, PGT_writable_page) )
    {
        put_page(pg);
        return -1;
    }
    s->ioreq.gfn = gfn;
    s->ioreq.page = pg;
    s->ioreq.va = pg->host_ram;
    return 0;
}

static void hvm_remove_ioreq_gfn(struct ioreq_server *s)
{
    struct domain *d = s->target;
    struct ioreq_page *iorp = &s->ioreq;

    if ( iorp->gfn == INVALID_GFN )
        return;

#if PATCHED
    p2m_type_t p2mt = d->p2m[iorp->gfn].type;
    unsigned long mfn = d->p2m[iorp->gfn].mfn;
    if ( !p2m_is_ram(p2mt) ||
         mfn != iorp->page->mfn ||
         !(iorp->page->count_info & PGC_allocated) )
    {
        d->crashed = true;
        return;
    }
    int rc = p2m_remove_page(d, iorp->gfn, mfn);
    if ( rc )
        d->crashed = true;
    else
        iorp->p2m_removed = true;
#else
    if ( p2m_remove_page(d, iorp->gfn, iorp->page->mfn) )
        d->crashed = true;
#endif
    memset(iorp->va, 0, PAGE_SIZE);
}

static int hvm_add_ioreq_gfn(struct ioreq_server *s)
{
    struct domain *d = s->target;
    struct ioreq_page *iorp = &s->ioreq;

    if ( iorp->gfn == INVALID_GFN )
        return 0;

#if PATCHED
    if ( !iorp->p2m_removed )
        return 0;
    memset(iorp->va, 0, PAGE_SIZE);
    iorp->p2m_removed = false;
    if ( !(iorp->page->count_info & PGC_allocated) )
        return -1;
#else
    memset(iorp->va, 0, PAGE_SIZE);
#endif
    return p2m_add_page(d, iorp->gfn, iorp->page->mfn, p2m_ram_rw);
}

static void hvm_unmap_ioreq_gfn(struct ioreq_server *s)
{
    struct ioreq_page *iorp = &s->ioreq;
    if ( iorp->gfn == INVALID_GFN )
        return;
    put_page_and_type(iorp->page);
    iorp->va = NULL;
    iorp->page = NULL;
#if PATCHED
    iorp->p2m_removed = false;
#endif
    iorp->gfn = INVALID_GFN;
}

static int ioreq_server_get_info_model(struct ioreq_server *s, unsigned long gfn)
{
#if PATCHED
    if ( s->enabled && !s->ioreq.page )
        return -1; /* -EBUSY */
#endif
    return hvm_map_ioreq_gfn(s, gfn);
}

static int ioreq_server_set_state_model(struct ioreq_server *s, bool enabled)
{
#if PATCHED
    if ( enabled && !s->ioreq.va )
        return -1; /* -EINVAL */
#endif
    if ( enabled && !s->enabled )
    {
        hvm_remove_ioreq_gfn(s);
        s->enabled = true;
    }
    else if ( !enabled && s->enabled )
    {
        hvm_add_ioreq_gfn(s);
        s->enabled = false;
    }
    return 0;
}

static int test_finding1_ioreq_p2m_uaf(bool trigger_asan)
{
    (void)trigger_asan;
    printf("[Test 1] Finding #1: hvm_add_ioreq_gfn() P2M Page UAF (PATCHED=%d)\n", PATCHED);
    reset_mm();

    struct domain sys_net = { .domid = 2, .is_hvm = true };
    for ( unsigned int i = 0; i < MAX_PAGES; i++ )
        sys_net.p2m[i].mfn = INVALID_MFN;

    /* Initial state: GFN 3 maps MFN 0 (allocated RAM page) */
    struct page_info *pg = alloc_dom_page(&sys_net, 0);
    p2m_add_page(&sys_net, 3, pg->mfn, p2m_ram_rw);

    /* Step 1: XEN_DMOP_create_ioreq_server */
    struct ioreq_server srv = { .target = &sys_net, .ioreq.gfn = INVALID_GFN };

    /* Step 2: XEN_DMOP_get_ioreq_server_info (maps GFN 3, keeps P2M[3] live) */
    assert(ioreq_server_get_info_model(&srv, 3) == 0);
    assert((pg->count_info & PGC_count_mask) == 2);
    assert(pg->count_info & PGC_allocated);

    /* Step 3: XENMEM_decrease_reservation(GFN 3) or XEN_DMOP_relocate_memory */
    assert(guest_remove_page(&sys_net, 3) == 0);
    assert(!(pg->count_info & PGC_allocated));
    assert((pg->count_info & PGC_count_mask) == 1);
    assert(sys_net.p2m[3].type == p2m_invalid);

    /* Step 4: XEN_DMOP_set_ioreq_server_state(enabled=1) */
    assert(ioreq_server_set_state_model(&srv, true) == 0);

    /* Step 5: XEN_DMOP_set_ioreq_server_state(enabled=0) */
    assert(ioreq_server_set_state_model(&srv, false) == 0);

    /* Step 6: XEN_DMOP_destroy_ioreq_server */
    hvm_unmap_ioreq_gfn(&srv);

    assert(pg->freed);

#if PATCHED
    /* Post-fix invariant: target domain was crashed on invalid enable, and P2M[3] is NOT mapped! */
    assert(sys_net.crashed == true);
    assert(sys_net.p2m[3].type == p2m_invalid);
    assert(sys_net.p2m[3].mfn == INVALID_MFN);
    printf("  PASS (PATCHED): domain crashed on missing P2M/PGC_allocated; P2M[3] stays p2m_invalid, zero UAF.\n");
    return 0;
#else
    /* Pre-fix violation: MFN 0 is FREED while P2M[3] STILL points to MFN 0 as p2m_ram_rw! */
    printf("  PRE-FIX BUG CONFIRMED: pg->freed=%d, sys_net.crashed=%d, P2M[3]=(mfn=%lu, type=%d [p2m_ram_rw])\n",
           pg->freed, sys_net.crashed, sys_net.p2m[3].mfn, sys_net.p2m[3].type);
    if ( trigger_asan )
    {
        /* Simulate HVM EPT hardware write through live P2M[3] -> ASan heap-use-after-free! */
        unsigned long live_mfn = sys_net.p2m[3].mfn;
        g_pages[live_mfn].host_ram[0] = 0x41;
    }
    return 1;
#endif
}

/* ============================================================================
 * FINDING 2: xen/common/ioreq.c NULL pointer dereference in get_ioreq()
 * ============================================================================ */

static struct ioreq_t *get_ioreq_model(struct ioreq_server *s, unsigned int vcpu_id)
{
    struct shared_iopage *p = s->ioreq.va;
    /* In release builds (!CONFIG_DEBUG), ASSERT(p != NULL) is compiled out! */
    return &p->vcpu_ioreq[vcpu_id];
}

static int ioreq_send_model(struct ioreq_server *s, unsigned int vcpu_id)
{
#if PATCHED
    if ( !s->ioreq.va )
        return -1; /* IOREQ_STATUS_UNHANDLED */
#endif
    struct ioreq_t *p = get_ioreq_model(s, vcpu_id);
    if ( p->state != 0 )
        return -1;
    return 0;
}

static int test_finding2_ioreq_null_deref(bool trigger_crash)
{
    (void)trigger_crash;
    printf("[Test 2] Finding #2: ioreq_server_enable() with NULL ioreq.va (PATCHED=%d)\n", PATCHED);
    struct domain sys_net = { .domid = 2, .is_hvm = true };
    struct ioreq_server srv = { .target = &sys_net, .ioreq.gfn = INVALID_GFN, .ioreq.va = NULL };

    int rc = ioreq_server_set_state_model(&srv, true);
#if PATCHED
    assert(rc != 0);
    assert(!srv.enabled);
    assert(ioreq_send_model(&srv, 0) == -1);
    printf("  PASS (PATCHED): enable rejected with rc=%d when ioreq.va == NULL; ioreq_send guarded.\n", rc);
    return 0;
#else
    assert(rc == 0);
    assert(srv.enabled == true);
    assert(srv.ioreq.va == NULL);
    printf("  PRE-FIX BUG CONFIRMED: ioreq_server enabled with ioreq.va=NULL; get_ioreq() returns NULL-based ptr!\n");
    if ( trigger_crash )
        return ioreq_send_model(&srv, 0); /* Triggers ASan/UBSan NULL dereference! */
    return 1;
#endif
}

/* ============================================================================
 * FINDING 3: xen/arch/x86/hvm/grant_table.c replace_grant_p2m_mapping()
 *            RO vs RW P2M grant type confusion -> PV type-safety violation
 * ============================================================================ */

#define GNTMAP_host_map  (1U << 1)
#define GNTMAP_readonly  (1U << 2)
#define GTF_reading      (1U << 3)
#define GTF_writing      (1U << 4)
#define GNTPIN_hstr_inc  (1U << 16)
#define GNTPIN_hstw_inc  (1U << 0)
#define GNTPIN_hstw_mask 0xffffU

struct grant_handle_entry {
    unsigned int flags;
    unsigned long mfn;
    bool active;
};

static int replace_grant_p2m_mapping_model(struct domain *d, unsigned long gfn,
                                           unsigned long frame, unsigned int flags)
{
    p2m_type_t type = d->p2m[gfn].type;
    unsigned long old_mfn = d->p2m[gfn].mfn;

#if PATCHED
    p2m_type_t expected = (flags & GNTMAP_readonly) ? p2m_grant_map_ro : p2m_grant_map_rw;
    if ( type != expected || old_mfn != frame )
        return -1; /* GNTST_general_error */
#else
    (void)flags;
    if ( !p2m_is_grant(type) || old_mfn != frame )
        return -1; /* GNTST_general_error */
#endif
    return p2m_remove_page(d, gfn, frame);
}

static int test_finding3_grant_ro_rw_confusion(void)
{
    printf("[Test 3] Finding #3: replace_grant_p2m_mapping() RO/RW type confusion (PATCHED=%d)\n", PATCHED);
    reset_mm();

    struct domain pv_dom0 = { .domid = 0, .is_hvm = false };
    struct domain pvh_domU = { .domid = 5, .is_hvm = true };
    for ( unsigned int i = 0; i < MAX_PAGES; i++ )
        pvh_domU.p2m[i].mfn = INVALID_MFN;

    /* PV dom0 owns MFN 1 and grants it RW (GTF_permit_access) to PVH domU */
    struct page_info *pg = alloc_dom_page(&pv_dom0, 1);
    uint16_t shared_flags = 1; /* GTF_permit_access */
    uint32_t act_pin = 0;

    /* Map 1 (RW) at GFN 4 -> takes get_page + get_page_type(PGT_writable_page) */
    assert(get_page(pg, &pv_dom0));
    assert(get_page_type(pg, PGT_writable_page));
    p2m_add_page(&pvh_domU, 4, pg->mfn, p2m_grant_map_rw);
    act_pin += GNTPIN_hstw_inc;
    shared_flags |= GTF_reading | GTF_writing;
    struct grant_handle_entry h_rw = { .flags = GNTMAP_host_map, .mfn = pg->mfn, .active = true };

    /* Map 2 (RO) at GFN 5 -> takes get_page ONLY (no PGT_writable_page) */
    assert(get_page(pg, &pv_dom0));
    p2m_add_page(&pvh_domU, 5, pg->mfn, p2m_grant_map_ro);
    act_pin += GNTPIN_hstr_inc;
    struct grant_handle_entry h_ro = { .flags = GNTMAP_host_map | GNTMAP_readonly, .mfn = pg->mfn, .active = true };
    (void)h_ro;

    /* PVH guest unmaps h_rw (RW handle) passing GFN 5 (the RO mapping!) */
    int rc = replace_grant_p2m_mapping_model(&pvh_domU, 5, h_rw.mfn, h_rw.flags);
    if ( rc == 0 )
    {
        /* unmap_common_complete() for h_rw (RW, !paging_mode_external(pv_dom0)) */
        put_page_type(pg);
        put_page(pg);
        act_pin -= GNTPIN_hstw_inc;
        if ( !(act_pin & GNTPIN_hstw_mask) )
            shared_flags &= ~GTF_writing;
    }

#if PATCHED
    assert(rc == -1);
    assert((pg->type_info & PGT_type_mask) == PGT_writable_page);
    assert((pg->type_info & PGT_count_mask) == 1);
    assert((shared_flags & GTF_writing) != 0);
    /* Attempting to retype pg to a PV L1 page table MUST FAIL */
    assert(!get_page_type(pg, PGT_l1_page_table));
    /* Clean up */
    assert(replace_grant_p2m_mapping_model(&pvh_domU, 4, h_rw.mfn, h_rw.flags) == 0);
    put_page_and_type(pg);
    assert(replace_grant_p2m_mapping_model(&pvh_domU, 5, h_ro.mfn, h_ro.flags) == 0);
    put_page(pg);
    printf("  PASS (PATCHED): mismatched RO/RW unmap rejected; PGT_writable_page=1 & GTF_writing preserved; PV L1 retype blocked.\n");
    return 0;
#else
    assert(rc == 0);
    /* Type count is now 0, GTF_writing is CLEARED, yet GFN 4 is STILL p2m_grant_map_rw! */
    assert((pg->type_info & PGT_count_mask) == 0);
    assert((shared_flags & GTF_writing) == 0);
    assert(pvh_domU.p2m[4].type == p2m_grant_map_rw);
    /* PV dom0 can now retype pg into a live hardware PV L1 page table! */
    bool retyped_to_l1 = get_page_type(pg, PGT_l1_page_table);
    assert(retyped_to_l1);
    printf("  PRE-FIX BUG CONFIRMED: PGT_writable_page dropped to 0, GTF_writing cleared, pg retyped to PGT_l1_page_table=%d WHILE P2M[4] STILL p2m_grant_map_rw!\n",
           retyped_to_l1);
    /* Clean up leaked refs for clean exit */
    put_page_type(pg);
    put_page(pg);
    return 1;
#endif
}

int main(int argc, char **argv)
{
    const char *mode = (argc > 1) ? argv[1] : "all";
    if ( strcmp(mode, "asan1") == 0 )
        return test_finding1_ioreq_p2m_uaf(true);
    if ( strcmp(mode, "asan2") == 0 )
        return test_finding2_ioreq_null_deref(true);

    int f1 = test_finding1_ioreq_p2m_uaf(false);
    int f2 = test_finding2_ioreq_null_deref(false);
    int f3 = test_finding3_grant_ro_rw_confusion();
    reset_mm();
    return (f1 || f2 || f3) ? 1 : 0;
}
