/*
 * Defensive regression test for Finding 1:
 *   xen/common/compat/memory.c: compat_memory_op(XENMEM_increase_reservation)
 *   reads uninitialized/stale COMPAT_ARG_XLAT_VIRT_BASE memory for translated
 *   (PVH/HVM) domains and triggers BUG_ON(pfn != nat.rsrv->extent_start.p[i]).
 */
#include <assert.h>
#include <stdbool.h>
#include <stddef.h>
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>

#define COMPAT_ARG_XLAT_SIZE 8192

typedef uint64_t xen_pfn_t;
typedef uint32_t compat_pfn_t;
typedef uint16_t domid_t;
typedef uint32_t grant_ref_t;

struct xen_memory_reservation {
    xen_pfn_t *extent_start;
    uint64_t nr_extents;
    unsigned int extent_order;
    unsigned int mem_flags;
    domid_t domid;
};

struct compat_memory_reservation {
    compat_pfn_t *extent_start;
    uint32_t nr_extents;
    unsigned int extent_order;
    unsigned int mem_flags;
    domid_t domid;
};

struct gnttab_copy_ptr {
    union {
        grant_ref_t ref;
        xen_pfn_t gmfn;
    } u;
    domid_t domid;
    uint16_t offset;
};

struct gnttab_copy {
    struct gnttab_copy_ptr source;
    struct gnttab_copy_ptr dest;
    uint16_t len;
    uint16_t flags;
    int16_t status;
};

enum {
    XENMEM_increase_reservation = 0,
    XENMEM_decrease_reservation = 1,
    XENMEM_populate_physmap = 6,
};

struct domain {
    domid_t domid;
    bool translated;
    unsigned int tot_pages;
    unsigned int max_pages;
};

static uint8_t compat_arg_xlat[COMPAT_ARG_XLAT_SIZE] __attribute__((aligned(4096)));

/* Models compat_grant_table_op(GNTTABOP_copy) writing status = GNTST_bad_domain (-2). */
static void simulate_compat_gnttab_copy_bad_dom(void)
{
    struct gnttab_copy *nat_copy = (struct gnttab_copy *)compat_arg_xlat;
    memset(nat_copy, 0, sizeof(*nat_copy));
    nat_copy[0].source.domid = 0x7fff;
    nat_copy[0].len = 1;
    nat_copy[0].status = -2; /* GNTST_bad_domain = 0xfffe at byte offsets [36..37] */
}

/* Models increase_reservation() in xen/common/memory.c:111-156 */
static long increase_reservation(struct domain *d, struct xen_memory_reservation *rsrv)
{
    uint64_t i;
    for ( i = 0; i < rsrv->nr_extents; i++ )
    {
        if ( d->tot_pages >= d->max_pages )
            break;
        d->tot_pages++;
        /* xen/common/memory.c:144 */
        if ( !d->translated && rsrv->extent_start != NULL )
            rsrv->extent_start[i] = 0x12345UL + i;
    }
    return (long)i;
}

/* Models compat_memory_op() in xen/common/compat/memory.c:96-155, 505-543 */
static int simulate_compat_memory_op(struct domain *d, int op,
                                     struct compat_memory_reservation *cmp,
                                     bool *bug_on_hit)
{
    struct xen_memory_reservation *nat_rsrv =
        (struct xen_memory_reservation *)compat_arg_xlat;
    xen_pfn_t *space = (xen_pfn_t *)(nat_rsrv + 1);
    unsigned int start_extent = 0;
    unsigned int end_extent = cmp->nr_extents;
    long rc;

    _Static_assert(sizeof(struct xen_memory_reservation) == 32,
                   "xen_memory_reservation size must be 32 on x86_64");
    _Static_assert(offsetof(struct gnttab_copy, status) == 36,
                   "gnttab_copy.status must land in upper 32 bits of space[0]");

    nat_rsrv->nr_extents = cmp->nr_extents;
    nat_rsrv->extent_order = cmp->extent_order;
    nat_rsrv->mem_flags = cmp->mem_flags;
    nat_rsrv->domid = cmp->domid;

#if FIXED
    bool skip_extent_xlat = (op == XENMEM_increase_reservation &&
                             cmp->extent_start != NULL &&
                             d->translated);
    if ( cmp->extent_start != NULL && !skip_extent_xlat )
    {
        nat_rsrv->extent_start = space - start_extent;
        if ( op != XENMEM_increase_reservation )
        {
            for ( unsigned int i = start_extent; i < end_extent; ++i )
                *space++ = cmp->extent_start[i];
        }
        else if ( end_extent > start_extent )
        {
            memset(space, 0, (end_extent - start_extent) * sizeof(*space));
        }
    }
    else
    {
        nat_rsrv->extent_start = NULL;
    }
#else
    if ( cmp->extent_start != NULL )
    {
        nat_rsrv->extent_start = space - start_extent;
        if ( op != XENMEM_increase_reservation )
        {
            for ( unsigned int i = start_extent; i < end_extent; ++i )
                *space++ = cmp->extent_start[i];
        }
        /* BUG: space[] is left uninitialized/stale for XENMEM_increase_reservation */
    }
    else
    {
        nat_rsrv->extent_start = NULL;
    }
#endif

    rc = increase_reservation(d, nat_rsrv);
    end_extent = (unsigned int)rc;

    if ( op != XENMEM_decrease_reservation && nat_rsrv->extent_start != NULL )
    {
        for ( ; start_extent < end_extent; ++start_extent )
        {
            compat_pfn_t pfn = (compat_pfn_t)nat_rsrv->extent_start[start_extent];
            if ( (xen_pfn_t)pfn != nat_rsrv->extent_start[start_extent] )
            {
                *bug_on_hit = true;
                return -1;
            }
            cmp->extent_start[start_extent] = pfn;
        }
    }
    return (int)rc;
}

int main(void)
{
    struct domain pvh = { .domid = 10, .translated = true, .tot_pages = 100, .max_pages = 200 };
    struct domain pv = { .domid = 2, .translated = false, .tot_pages = 100, .max_pages = 200 };
    compat_pfn_t guest_buf[1] = { 0xdeadbeefU };
    struct compat_memory_reservation req = {
        .extent_start = guest_buf,
        .nr_extents = 1,
        .extent_order = 0,
        .mem_flags = 0,
        .domid = 10,
    };
    bool bug_hit = false;

    /* Step 1: prior compat hypercall leaves 0xfffe at xlat offset [36..37] */
    simulate_compat_gnttab_copy_bad_dom();

    /* Step 2: translated PVH/HVM domain invokes compat XENMEM_increase_reservation */
    int rc = simulate_compat_memory_op(&pvh, XENMEM_increase_reservation, &req, &bug_hit);
    if ( bug_hit )
    {
        fprintf(stderr, "FAIL: Ring -1 BUG_ON triggered in compat_memory_op (stale xlat upper32 != 0)\n");
        return 1;
    }
    assert(rc == 1);
    assert(guest_buf[0] == 0xdeadbeefU); /* Translated guest buffer must stay untouched */

    /* Step 3: verify non-translated PV domain still receives MFNs cleanly */
    simulate_compat_gnttab_copy_bad_dom();
    req.domid = 2;
    rc = simulate_compat_memory_op(&pv, XENMEM_increase_reservation, &req, &bug_hit);
    assert(!bug_hit);
    assert(rc == 1);
    assert(guest_buf[0] == 0x12345U);

    printf("PASS: compat_memory_op XENMEM_increase_reservation safe for translated & PV domains\n");
    return 0;
}
