#include <assert.h>
#include <stdbool.h>
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>

#define XEN_PAGE_SIZE 4096
#define XDP_PACKET_HEADROOM 256
#define XEN_NETRXF_more_data (1U << 2)

struct xen_netif_rx_response {
    uint16_t id;
    uint16_t offset;
    uint16_t flags;
    int16_t status;
};

struct skb_frag {
    uint8_t *page;
    uint32_t offset;
    uint32_t size;
};

struct sk_buff {
    uint32_t len;
    uint32_t data_len;
    int nr_frags;
    struct skb_frag frags[18];
};

static int model_xennet_rx_two_slots(volatile struct xen_netif_rx_response *shared_ring,
                                     bool flip_oob, bool flip_neg)
{
    struct sk_buff head = {0};
    struct sk_buff frag1 = {0};
    head.frags[0].page = calloc(1, XEN_PAGE_SIZE);
    frag1.frags[0].page = calloc(1, XEN_PAGE_SIZE);
    memset(head.frags[0].page, 0xAA, 64);
    memset(frag1.frags[0].page, 0xBB, 64);

    /* Fetch #1 in xennet_poll + xennet_get_responses */
    struct xen_netif_rx_response rx0 = { shared_ring[0].id, shared_ring[0].offset, shared_ring[0].flags, shared_ring[0].status };
    if (rx0.status < 0 || rx0.offset + rx0.status > XEN_PAGE_SIZE) {
        free(head.frags[0].page);
        free(frag1.frags[0].page);
        return -22;
    }
    head.nr_frags = 1;
    head.frags[0].offset = rx0.offset;
    head.frags[0].size = (uint32_t)rx0.status;
    head.len = (uint32_t)rx0.status;
    head.data_len = (uint32_t)rx0.status;

    struct xen_netif_rx_response rx1 = { shared_ring[1].id, shared_ring[1].offset, shared_ring[1].flags, shared_ring[1].status };
    if (rx1.status < 0 || rx1.offset + rx1.status > XEN_PAGE_SIZE) {
        free(head.frags[0].page);
        free(frag1.frags[0].page);
        return -22;
    }
#ifdef FIXED
    /* Save validated offset/status into frag1 before queuing on tmpq */
    frag1.frags[0].offset = rx1.offset;
    frag1.frags[0].size = (uint32_t)rx1.status;
#endif

    /* Untrusted backend mutates shared ring slot 1 between xennet_get_responses and xennet_fill_frags */
    if (flip_oob) {
        shared_ring[1].offset = 4096; /* Past 4 KiB page! */
        shared_ring[1].status = 64;
    } else if (flip_neg) {
        shared_ring[1].offset = 0;
        shared_ring[1].status = -100; /* Negative signed int16_t -> underflows skb->len! */
    }

    /* xennet_fill_frags */
#ifndef FIXED
    struct xen_netif_rx_response rx1_refetch = { shared_ring[1].id, shared_ring[1].offset, shared_ring[1].flags, shared_ring[1].status }; /* DOUBLE-FETCH TOCTOU */
    uint32_t off = rx1_refetch.offset;
    int size = rx1_refetch.status;
#else
    uint32_t off = frag1.frags[0].offset;
    int size = (int)frag1.frags[0].size;
#endif
    head.frags[1].page = frag1.frags[0].page;
    head.frags[1].offset = off;
    head.frags[1].size = (uint32_t)size;
    head.nr_frags = 2;
    head.len += (uint32_t)size;
    head.data_len += (uint32_t)size;

    /* Simulate skb_copy_bits in handle_incoming_queue / __pskb_pull_tail */
    if (flip_neg) {
#ifdef FIXED
        assert(head.len == 128 && head.frags[1].size == 64);
        printf("[FIXED] negative ring mutation ignored (skb->len=%u frag1.size=%u)\n",
               head.len, head.frags[1].size);
#else
        /* head.len wrapped to 0xFFFFFFDC (4294967260), (int)head.len < 0 -> skb_copy_bits -EFAULT -> BUG_ON! */
        printf("[PRE-FIX BUG] skb->len underflowed to %u (0x%x), frag1.size=0x%x -> __pskb_pull_tail BUG_ON!\n",
               head.len, head.len, head.frags[1].size);
        assert((int)head.len < 0);
#endif
    } else if (flip_oob) {
        uint8_t dst[64];
        /* PRE-FIX: reads 64 bytes at page + 4096 -> ASan heap-buffer-overflow READ! */
        memcpy(dst, head.frags[1].page + head.frags[1].offset, head.frags[1].size);
        assert(dst[0] == 0xBB);
#ifdef FIXED
        printf("[FIXED] OOB ring mutation ignored (frag1.offset=%u frag1.size=%u)\n",
               head.frags[1].offset, head.frags[1].size);
#endif
    }

    free(head.frags[0].page);
    free(frag1.frags[0].page);
    return 0;
}

static void test_xdp_oob(void)
{
    uint8_t *page = calloc(1, XEN_PAGE_SIZE);
    struct xen_netif_rx_response rx = { .offset = 0, .status = XEN_PAGE_SIZE, .flags = 0 };
    assert(rx.status >= 0 && rx.offset + rx.status <= XEN_PAGE_SIZE);

#ifndef FIXED
    /* xennet_run_xdp hardcodes XDP_PACKET_HEADROOM without checking offset/len */
    uint8_t *data = page + XDP_PACKET_HEADROOM;
    uint8_t *data_end = data + rx.status; /* page + 4352 (256 bytes OOB!) */
    volatile uint8_t v = data_end[-1];    /* ASan heap-buffer-overflow READ */
    (void)v;
#else
    bool ok = !(rx.flags & XEN_NETRXF_more_data) &&
              rx.offset >= XDP_PACKET_HEADROOM &&
              rx.status <= XEN_PAGE_SIZE - rx.offset;
    assert(!ok);
    printf("[FIXED] xennet_run_xdp rejected rx.offset=%u rx.status=%d cleanly\n",
           rx.offset, rx.status);
#endif
    free(page);
}

int main(int argc, char **argv)
{
    const char *mode = (argc > 1) ? argv[1] : "all";
    struct xen_netif_rx_response ring[2] = {
        { .id = 0, .offset = 0, .flags = XEN_NETRXF_more_data, .status = 64 },
        { .id = 1, .offset = 0, .flags = 0, .status = 64 },
    };

    if (strcmp(mode, "oob") == 0 || strcmp(mode, "all") == 0) {
        struct xen_netif_rx_response r[2];
        memcpy(r, ring, sizeof(ring));
        model_xennet_rx_two_slots(r, true, false);
    }
    if (strcmp(mode, "neg") == 0 || strcmp(mode, "all") == 0) {
        struct xen_netif_rx_response r[2];
        memcpy(r, ring, sizeof(ring));
        model_xennet_rx_two_slots(r, false, true);
    }
    if (strcmp(mode, "xdp") == 0 || strcmp(mode, "all") == 0) {
        test_xdp_oob();
    }
    return 0;
}
