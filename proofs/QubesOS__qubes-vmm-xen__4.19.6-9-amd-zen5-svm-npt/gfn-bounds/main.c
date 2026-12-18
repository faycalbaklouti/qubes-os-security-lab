/**
 * @file tests/gfn-bounds/main.c
 * @ref test-gfn-bounds
 *
 * @page test-gfn-bounds GFN bounds of the memory ops
 *
 * Passes guest-supplied GFNs above the p2m address width to the memory ops
 * that end in a p2m write or lookup, and checks that none of them reaches a
 * different, in-range GFN of the same domain.
 *
 * Each step uses its own pair of pages: a source page, which the step may
 * move away and which is never touched again, and a marker page at GFN L.
 * The out-of-range GFN is L with bit 59 set in 64-bit guests, where a
 * truncating table walk lands on L, and L with bit 31 set in 32-bit guests,
 * whose compat xen_pfn_t cannot carry bit 59.  A step aliases when the
 * marker page changes, or when an op on the out-of-range GFN succeeds on the
 * entry that belongs to L.
 *
 * The three steps that create mappings run first and use the three highest
 * marker pages.  remove_from_physmap and decrease_reservation use the two
 * lowest, so their out-of-range GFNs stay below any max_gpfn that an
 * aliasing write left behind, and their lookups take the table walk.
 *
 * Only the test domain's own p2m is involved.
 *
 * @see tests/gfn-bounds/main.c
 */
#include <xtf.h>

const char test_title[] = "GFN bounds of the memory ops";

#define XENMEM_remove_from_physmap  15
#define XENMEM_add_to_physmap_batch 23

struct xen_remove_from_physmap {
    domid_t domid;
    unsigned long gpfn;
};

struct xen_add_to_physmap_batch {
    domid_t domid;
    uint16_t space;
    uint16_t size;
    uint16_t res0;
    unsigned long *idxs;
    unsigned long *gpfns;
    int *errs;
};

#ifdef __x86_64__
#define HIGH_BIT (1UL << 59)
#else
#define HIGH_BIT (1UL << 31)
#endif

enum { STEP_ADD, STEP_BATCH, STEP_POPULATE, STEP_REMOVE, STEP_DECREASE,
       NR_STEPS };

static const char *const step_name[NR_STEPS] = {
    [STEP_ADD]      = "add_to_physmap",
    [STEP_BATCH]    = "add_to_physmap_batch",
    [STEP_POPULATE] = "populate_physmap",
    [STEP_REMOVE]   = "remove_from_physmap",
    [STEP_DECREASE] = "decrease_reservation",
};

static uint8_t src[NR_STEPS][PAGE_SIZE] __page_aligned_bss;
static uint8_t dst[NR_STEPS][PAGE_SIZE] __page_aligned_bss;

static uint8_t marker(unsigned int step)
{
    return 0xa0 + step;
}

static uint8_t *dst_page(unsigned int step)
{
    return dst[(step + 2) % NR_STEPS];
}

static bool marker_intact(unsigned int step)
{
    const uint8_t *page = dst_page(step);
    unsigned int i;

    for ( i = 0; i < PAGE_SIZE; i++ )
        if ( ACCESS_ONCE(page[i]) != marker(step) )
            return false;

    return true;
}

static long max_gpfn(void)
{
    domid_t self = DOMID_SELF;

    return hypercall_memory_op(XENMEM_maximum_gpfn, &self);
}

static unsigned long high_gfn(unsigned int step)
{
    return virt_to_gfn(dst_page(step)) | HIGH_BIT;
}

void test_main(void)
{
    unsigned int step, aliased = 0;
    long rc, max_before, max_after;

    for ( step = 0; step < NR_STEPS; step++ )
    {
        memset(src[step], 0x50 + step, PAGE_SIZE);
        memset(dst_page(step), marker(step), PAGE_SIZE);
    }

    max_before = max_gpfn();
    printk("max_gpfn before: %#lx, high bit %#lx\n", max_before, HIGH_BIT);

    for ( step = 0; step < NR_STEPS; step++ )
    {
        unsigned long idx = virt_to_gfn(src[step]);
        unsigned long gfn = high_gfn(step);
        bool intact;
        int err = 0;

        switch ( step )
        {
        case STEP_ADD:
        {
            struct xen_add_to_physmap xatp = {
                .domid = DOMID_SELF,
                .space = XENMAPSPACE_gmfn,
                .idx = idx,
                .gfn = gfn,
            };

            rc = hypercall_memory_op(XENMEM_add_to_physmap, &xatp);
            break;
        }

        case STEP_BATCH:
        {
            struct xen_add_to_physmap_batch xatpb = {
                .domid = DOMID_SELF,
                .space = XENMAPSPACE_gmfn,
                .size = 1,
                .idxs = &idx,
                .gpfns = &gfn,
                .errs = &err,
            };

            rc = hypercall_memory_op(XENMEM_add_to_physmap_batch, &xatpb);
            break;
        }

        case STEP_POPULATE:
        {
            struct xen_memory_reservation mr = {
                .extent_start = &gfn,
                .nr_extents = 1,
                .extent_order = 0,
                .domid = DOMID_SELF,
            };

            rc = hypercall_memory_op(XENMEM_populate_physmap, &mr);
            break;
        }

        case STEP_REMOVE:
        {
            struct xen_remove_from_physmap xrfp = {
                .domid = DOMID_SELF,
                .gpfn = gfn,
            };

            rc = hypercall_memory_op(XENMEM_remove_from_physmap, &xrfp);
            break;
        }

        case STEP_DECREASE:
        {
            struct xen_memory_reservation mr = {
                .extent_start = &gfn,
                .nr_extents = 1,
                .extent_order = 0,
                .domid = DOMID_SELF,
            };

            rc = hypercall_memory_op(XENMEM_decrease_reservation, &mr);
            break;
        }

        default:
            rc = -1;
            break;
        }

        /*
         * remove_from_physmap and decrease_reservation only succeed on the
         * out-of-range GFN by finding L's entry, after which L is a hole and
         * must not be read.
         */
        if ( step == STEP_REMOVE )
            intact = rc != 0;
        else if ( step == STEP_DECREASE )
            intact = rc != 1;
        else
            intact = marker_intact(step);

        printk("%-22s gfn %#lx (L %#lx): rc %ld err %d, %s\n",
               step_name[step], gfn, virt_to_gfn(dst_page(step)), rc, err,
               intact ? "L unchanged" : "L ALIASED");

        if ( !intact )
            aliased++;
    }

    max_after = max_gpfn();
    printk("max_gpfn after: %#lx\n", max_after);

    if ( aliased )
        xtf_failure("Fail: %u of %u ops reached an in-range GFN\n",
                    aliased, NR_STEPS);
    else
        xtf_success("Success: no op reached an in-range GFN\n");
}

/*
 * Local variables:
 * mode: C
 * c-file-style: "BSD"
 * c-basic-offset: 4
 * tab-width: 4
 * indent-tabs-mode: nil
 * End:
 */
