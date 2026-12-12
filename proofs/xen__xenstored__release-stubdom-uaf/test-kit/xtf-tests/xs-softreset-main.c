/*
 * HVM guest for the xenstored XS_RELEASE / XS_INTRODUCE end-to-end test.
 *
 * 1. Read "name" through the normal xenstore protocol.
 * 2. Write only the first 8 bytes of a 16-byte request header to the
 *    xenstore ring and wait until xenstored has consumed them.
 * 3. Ask for a soft reset (SCHEDOP_shutdown, SHUTDOWN_soft_reset); xl/libxl
 *    performs it (XS_RELEASE, xc_domain_soft_reset, XS_INTRODUCE).
 * 4. After the hypercall returns, pick up the (new) store event channel
 *    and send a normal XS_READ "name" request on the reset ring.
 */
#include <xtf.h>

const char test_title[] = "xenstore partial request across soft reset";

#define SHUTDOWN_soft_reset 5

static xenbus_interface_t *ring;
static uint64_t port;

static void raw_write(const void *data, unsigned int len)
{
    uint32_t prod = ACCESS_ONCE(ring->req_prod);
    unsigned int i;

    for ( i = 0; i < len; i++ )
        ring->req[mask_xenbus_idx(prod + i)] = ((const char *)data)[i];
    smp_wmb();
    ACCESS_ONCE(ring->req_prod) = prod + len;
    hypercall_evtchn_send(port);
}

void test_main(void)
{
    uint64_t pfn;
    const char *val;
    unsigned int i;
    long rc;
    struct xenstore_msg_hdr hdr = {
        .type = XS_READ, .req_id = 0x41414141, .tx_id = 0, .len = 5,
    };

    if ( hvm_get_param(HVM_PARAM_STORE_PFN, &pfn) ||
         hvm_get_param(HVM_PARAM_STORE_EVTCHN, &port) )
        return xtf_error("no xenstore params\n");
    ring = pfn_to_virt(pfn);

    if ( xenstore_init() )
        return xtf_error("xenstore_init failed\n");
    val = xenstore_read("name");
    printk("XSTEST step1 read name before soft reset: %s\n", val ?: "(null)");

#ifndef NO_PARTIAL
    raw_write(&hdr, 8);
#else
    (void)hdr; (void)raw_write;
#endif
    for ( i = 0; i < 100000000 &&
              ACCESS_ONCE(ring->req_cons) != ACCESS_ONCE(ring->req_prod); i++ )
        hypercall_yield();
    printk("XSTEST step2 partial header written: req_prod=%u req_cons=%u\n",
           ring->req_prod, ring->req_cons);

    printk("XSTEST step3 requesting SHUTDOWN_soft_reset\n");
    rc = hypercall_shutdown(SHUTDOWN_soft_reset);
    printk("XSTEST step4 soft reset returned %ld\n", rc);

    if ( hvm_get_param(HVM_PARAM_STORE_PFN, &pfn) ||
         hvm_get_param(HVM_PARAM_STORE_EVTCHN, &port) )
        return xtf_error("no xenstore params after reset\n");
    ring = pfn_to_virt(pfn);
    init_xenbus(ring, port);
    printk("XSTEST step5 ring after reset: req_prod=%u req_cons=%u port=%u\n",
           ring->req_prod, ring->req_cons, (unsigned int)port);

    val = xenstore_read("name");
    printk("XSTEST step6 read name after soft reset: %s\n", val ?: "(null)");
    if ( !val )
        return xtf_failure("xenstore read after soft reset failed\n");

    xtf_success("xenstore works after soft reset\n");
}
