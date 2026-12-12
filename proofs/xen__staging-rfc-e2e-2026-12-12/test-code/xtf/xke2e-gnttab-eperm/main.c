#include <xtf.h>

const char test_title[] = "XK-e2e gnttab -EPERM on p2m_mmio_direct GFN";

#define GNTTABOP_copy 5

struct xk_gnttab_copy {
    struct {
        union {
            grant_ref_t ref;
            uint64_t    gmfn;
        } u;
        domid_t  domid;
        uint16_t offset;
    } source, dest;
    uint16_t len;
    uint16_t flags;
    int16_t  status;
};

static uint8_t src_page[PAGE_SIZE] __page_aligned_bss;
static uint8_t dst_page[PAGE_SIZE] __page_aligned_bss;

void test_main(void)
{
    static const char msg[] = "XKE2E-GNTTAB-RAM-COPY-OK";
    memcpy(src_page, msg, sizeof(msg));
    memset(dst_page, 0, sizeof(dst_page));

    /* 1. Normal-use regression check: RAM-to-RAM GNTTABOP_copy by GFN */
    struct xk_gnttab_copy ok_op = {
        .source = { .u.gmfn = virt_to_gfn(src_page), .domid = DOMID_SELF, .offset = 0 },
        .dest   = { .u.gmfn = virt_to_gfn(dst_page), .domid = DOMID_SELF, .offset = 0 },
        .len    = sizeof(msg),
        .flags  = 0,
        .status = -1,
    };
    long rc = hypercall_grant_table_op(GNTTABOP_copy, &ok_op, 1);
    if ( rc != 0 || ok_op.status != GNTST_okay || memcmp(src_page, dst_page, sizeof(msg)) != 0 )
        return xtf_failure("Fail: RAM GNTTABOP_copy rc=%ld status=%d\n", rc, ok_op.status);

    printk("Regression check passed: RAM->RAM GNTTABOP_copy status=%d ('%s')\n",
           ok_op.status, (const char *)dst_page);

    /* 2. Trigger: source GFN 0xfee00 (VMX APIC-access p2m_mmio_direct page) */
    struct xk_gnttab_copy mmio_op = {
        .source = { .u.gmfn = 0xfee00ULL, .domid = DOMID_SELF, .offset = 0 },
        .dest   = { .u.gmfn = virt_to_gfn(dst_page), .domid = DOMID_SELF, .offset = 0 },
        .len    = 16,
        .flags  = 0,
        .status = 0,
    };
    printk("Issuing GNTTABOP_copy from p2m_mmio_direct GFN 0xfee00...\n");
    rc = hypercall_grant_table_op(GNTTABOP_copy, &mmio_op, 1);
    printk("GNTTABOP_copy(0xfee00) returned rc=%ld status=%d (expected GNTST_bad_page=%d)\n",
           rc, mmio_op.status, GNTST_bad_page);

    if ( rc != 0 || mmio_op.status != GNTST_bad_page )
        return xtf_failure("Fail: unexpected rc=%ld status=%d\n", rc, mmio_op.status);

    xtf_success("Success: GNTTABOP_copy(0xfee00) returned GNTST_bad_page without debug ASSERT\n");
}
