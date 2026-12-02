/*
 * Defensive regression test for Finding 4:
 *   xen/common/grant_table.c: get_paged_frame() omits checking p2m_ram_ro and
 *   p2m_ioreq_server when readonly == false, allowing GNTTABOP_copy or
 *   GNTTABOP_map_grant_ref to write directly to read-only / ioreq-trapped RAM.
 *   Also checks -EPERM (p2m_mmio_direct) handling without ASSERT_UNREACHABLE().
 */
#include <assert.h>
#include <stdbool.h>
#include <stdint.h>
#include <stdio.h>
#include <string.h>

#define GNTST_okay      0
#define GNTST_bad_page -3
#define GNTST_eagain   -12

#define EINVAL 22
#define EAGAIN 11
#define EPERM  1

typedef enum {
    p2m_ram_rw = 0,
    p2m_ram_logdirty = 2,
    p2m_ram_ro = 3,
    p2m_mmio_direct = 5,
    p2m_map_foreign = 14,
    p2m_ioreq_server = 15,
} p2m_type_t;

struct page_info {
    uint64_t mfn;
    int refcnt;
    uint8_t data[64];
};

struct gfn_entry {
    p2m_type_t type;
    struct page_info *page;
};

static int check_get_page_from_gfn(struct gfn_entry *entry, p2m_type_t *p2mt_p,
                                   struct page_info **page_p)
{
    if ( entry->type == p2m_mmio_direct )
        return -EPERM;
    if ( !entry->page )
        return -EINVAL;
    entry->page->refcnt++;
    *p2mt_p = entry->type;
    *page_p = entry->page;
    return 0;
}

static void put_page(struct page_info *pg)
{
    assert(pg->refcnt > 0);
    pg->refcnt--;
}

static int get_paged_frame(struct gfn_entry *entry, uint64_t *mfn,
                           struct page_info **page, bool readonly,
                           bool *assert_unreachable_hit)
{
    p2m_type_t p2mt;
    int rc = check_get_page_from_gfn(entry, &p2mt, page);

    switch ( rc )
    {
    case 0:
        break;
    case -EAGAIN:
        return GNTST_eagain;
    default:
        *assert_unreachable_hit = true;
        /* fallthrough */
    case -EINVAL:
#if FIXED
    case -EPERM:
#endif
        return GNTST_bad_page;
    }

#if FIXED
    if ( p2mt == p2m_map_foreign ||
         (!readonly && (p2mt == p2m_ram_ro || p2mt == p2m_ioreq_server)) )
#else
    (void)readonly;
    if ( p2mt == p2m_map_foreign )
#endif
    {
        put_page(*page);
        *page = NULL;
        return GNTST_bad_page;
    }

    *mfn = (*page)->mfn;
    return GNTST_okay;
}

int main(void)
{
    struct page_info ro_pg = { .mfn = 0x100, .refcnt = 1, .data = "PROTECTED_ROM" };
    struct page_info ioreq_pg = { .mfn = 0x101, .refcnt = 1, .data = "IOREQ_TRAPPED" };
    struct page_info logdirty_pg = { .mfn = 0x102, .refcnt = 1, .data = "LOGDIRTY_RAM" };

    struct gfn_entry e_ro = { .type = p2m_ram_ro, .page = &ro_pg };
    struct gfn_entry e_ioreq = { .type = p2m_ioreq_server, .page = &ioreq_pg };
    struct gfn_entry e_logdirty = { .type = p2m_ram_logdirty, .page = &logdirty_pg };
    struct gfn_entry e_mmio = { .type = p2m_mmio_direct, .page = NULL };

    uint64_t mfn = 0;
    struct page_info *pg = NULL;
    bool unreachable = false;

    /* 1. Writable grant copy to p2m_ram_ro must fail */
    int rc = get_paged_frame(&e_ro, &mfn, &pg, false, &unreachable);
    if ( rc == GNTST_okay )
    {
        memcpy(pg->data, "OVERWRITTEN!!", 14);
        put_page(pg);
        fprintf(stderr, "FAIL: get_paged_frame allowed write to p2m_ram_ro (data=%s)\n", ro_pg.data);
        return 1;
    }
    assert(ro_pg.refcnt == 1);

    /* 2. Writable grant copy to p2m_ioreq_server must fail */
    rc = get_paged_frame(&e_ioreq, &mfn, &pg, false, &unreachable);
    if ( rc == GNTST_okay )
    {
        put_page(pg);
        fprintf(stderr, "FAIL: get_paged_frame allowed untrapped write to p2m_ioreq_server\n");
        return 1;
    }
    assert(ioreq_pg.refcnt == 1);

    /* 3. Read-only grant access to p2m_ram_ro and p2m_ioreq_server must still succeed */
    assert(get_paged_frame(&e_ro, &mfn, &pg, true, &unreachable) == GNTST_okay);
    put_page(pg);
    assert(get_paged_frame(&e_ioreq, &mfn, &pg, true, &unreachable) == GNTST_okay);
    put_page(pg);

    /* 4. Writable grant access to p2m_ram_logdirty must still succeed */
    assert(get_paged_frame(&e_logdirty, &mfn, &pg, false, &unreachable) == GNTST_okay);
    put_page(pg);

    /* 5. p2m_mmio_direct (-EPERM) must return GNTST_bad_page without ASSERT_UNREACHABLE */
    rc = get_paged_frame(&e_mmio, &mfn, &pg, false, &unreachable);
    assert(rc == GNTST_bad_page);
    if ( unreachable )
    {
        fprintf(stderr, "FAIL: get_paged_frame hit ASSERT_UNREACHABLE() on -EPERM (p2m_mmio_direct)\n");
        return 1;
    }

    printf("PASS: get_paged_frame enforces p2m_ram_ro/p2m_ioreq_server write protection & handles -EPERM\n");
    return 0;
}
