#ifdef FIX_APPLIED
#define IS_FIX_APPLIED 1
#else
#define IS_FIX_APPLIED 0
#endif
/*
 * Lane 07 (#11329, 39-MEDIUM, 48-MEDIUM, 10-LOW):
 * Defensive Cross-Boundary Program Counter (PC / RIP) Invariance & Patch
 * Verification Suite for Linux PV Frontends/Backends, USB/IP, xen-pciback,
 * v4l2loopback, and qubes-core-libvirt.
 *
 * Strictly non-weaponized: uses common/pc_guard.h (pc_canary_observer +
 * fork/sigaltstack RIP fault verifier). Zero shellcode, zero ROP chains,
 * zero offensive payloads, zero compiler warning suppressions.
 */

#include "../../common/pc_guard.h"

#include <limits.h>
#include <stdbool.h>
#include <stddef.h>
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>

const char *__asan_default_options(void) {
    return "abort_on_error=1:detect_leaks=0:allow_user_segv_handler=1";
}

const char *__ubsan_default_options(void) {
    return "halt_on_error=1:abort_on_error=1:print_stacktrace=0";
}

__attribute__((noinline))
static void poison_and_free(void *ptr, size_t len) {
    if (!ptr)
        return;
    pc_poison_with_canary_fn(ptr, len);
    __asm__ __volatile__("" : : "r"(ptr) : "memory");
    free(ptr);
}

__attribute__((noinline))
static void poison_region_raw(void *ptr, size_t len) {
    pc_poison_with_canary_fn(ptr, len);
    __asm__ __volatile__("" : : "r"(ptr) : "memory");
}

/* =========================================================================
 * 1. 11329a: xen-netfront RX continuation single-fetch & XDP bounds
 * ========================================================================= */
#define XEN_PAGE_BYTES 4096U
#define XDP_HEADROOM_BYTES 256U
#define SKB_SHINFO_ALIGNED 320U

struct xen_rx_rsp {
    int16_t offset;
    uint16_t flags;
    int16_t status;
};

struct skb_frag_model {
    uint8_t *page;
    uint32_t off;
    uint32_t size;
};

__attribute__((noinline))
void model_11329a_xennet_rx(void *ctx) {
    (void)ctx;
    uint8_t *rx_page = (uint8_t *)malloc(XEN_PAGE_BYTES);
    uint8_t *neighbor = (uint8_t *)malloc(128);
    if (!rx_page || !neighbor)
        _exit(2);
    memset(rx_page, 0x41, XEN_PAGE_BYTES);
    poison_region_raw(neighbor, 128);

    volatile struct xen_rx_rsp shared_ring_slot1 = {
        .offset = 256,
        .flags = 0,
        .status = 512,
    };

    /* Step 1: xennet_get_responses() single-fetches and validates slot 1 */
    struct xen_rx_rsp rx1;
    rx1.offset = shared_ring_slot1.offset;
    rx1.flags = shared_ring_slot1.flags;
    rx1.status = shared_ring_slot1.status;

    if (rx1.offset < 0 ||
        (uint32_t)rx1.offset + (uint32_t)rx1.status > XEN_PAGE_BYTES) {
        free(neighbor);
        free(rx_page);
        _exit(3);
    }

    struct skb_frag_model nfrag;
    nfrag.page = rx_page;
#ifdef FIX_APPLIED
    /* 11329a fix: cache validated offset & status in nskb->frags[0] */
    nfrag.off = (uint32_t)rx1.offset;
    nfrag.size = (uint32_t)rx1.status;

    /* 11329a XDP bounds check: multislot / low-headroom / tailroom rejected */
    int slots = 2;
    int xdp_err = 0;
    if (!(slots == 1 &&
          (uint32_t)rx1.offset >= XDP_HEADROOM_BYTES &&
          (uint32_t)rx1.offset + (uint32_t)rx1.status <=
              XEN_PAGE_BYTES - SKB_SHINFO_ALIGNED)) {
        xdp_err = -EINVAL;
    }
    if (xdp_err != -EINVAL) {
        free(neighbor);
        free(rx_page);
        _exit(4);
    }
#else
    nfrag.off = 0;
    nfrag.size = 0;
#endif

    /* Backend mutates shared ring concurrently before xennet_fill_frags() */
    shared_ring_slot1.offset = 4064;
    shared_ring_slot1.status = 96; /* 4064 + 96 = 4160 > 4096 */

    /* Step 2: xennet_fill_frags() */
    uint32_t final_off;
    uint32_t final_size;
#ifdef FIX_APPLIED
    final_off = nfrag.off;
    final_size = nfrag.size;
#else
    struct xen_rx_rsp rx_refetch;
    rx_refetch.offset = shared_ring_slot1.offset;
    rx_refetch.status = shared_ring_slot1.status;
    final_off = (uint32_t)rx_refetch.offset;
    final_size = (uint32_t)rx_refetch.status;
#endif

    /* Downstream network stack reads skb fragment bytes [final_off..+size) */
    volatile uint32_t acc = 0;
    for (uint32_t i = 0; i < final_size; i++) {
        acc += nfrag.page[final_off + i];
    }
    (void)acc;

    if (final_off + final_size > XEN_PAGE_BYTES) {
        free(neighbor);
        free(rx_page);
        _exit(5);
    }

    free(neighbor);
    free(rx_page);
}

/* =========================================================================
 * 2. 11329b: xen-blkfront grants_used[] stale ptr + BLKIF_OP_DISCARD free
 * ========================================================================= */
#define MODEL_BLKIF_OP_READ    0U
#define MODEL_BLKIF_OP_DISCARD 5U
#define MODEL_INVALID_GREF     0xffffffffU

struct model_persistent_gnt {
    uint32_t gref;
    uint32_t pad;
    void *canary_slot;
    struct model_persistent_gnt *next;
};

struct model_blk_shadow {
    bool in_flight;
    uint8_t operation;
    union {
        struct {
            uint8_t nr_segments;
        } rw;
        struct {
            uint8_t nr_sectors_low;
        } discard;
    } u;
    struct model_persistent_gnt *grants_used[4];
};

__attribute__((noinline))
void model_11329b_blkfront_free_ring(void *ctx) {
    (void)ctx;
    struct model_persistent_gnt *free_pool = NULL;
    struct model_blk_shadow shadow;
    memset(&shadow, 0, sizeof(shadow));

    struct model_persistent_gnt *gnt =
        (struct model_persistent_gnt *)calloc(1, sizeof(*gnt));
    if (!gnt)
        _exit(2);
    gnt->gref = 42U;

    /* Submit RW request using 1 persistent/non-persistent grant */
    shadow.in_flight = true;
    shadow.operation = MODEL_BLKIF_OP_READ;
    shadow.u.rw.nr_segments = 1;
    shadow.grants_used[0] = gnt;

    /* blkif_completion(): return grant to rinfo->grants list */
    for (unsigned int i = 0; i < shadow.u.rw.nr_segments; i++) {
        shadow.grants_used[i]->gref = MODEL_INVALID_GREF;
        shadow.grants_used[i]->next = free_pool;
        free_pool = shadow.grants_used[i];
#ifdef FIX_APPLIED
        shadow.grants_used[i] = NULL;
#endif
    }
    shadow.in_flight = false;

    /* Reuse shadow slot for an in-flight BLKIF_OP_DISCARD */
    shadow.in_flight = true;
    shadow.operation = MODEL_BLKIF_OP_DISCARD;
    shadow.u.discard.nr_sectors_low = 1; /* aliases u.rw.nr_segments == 1 */

    /* blkif_free_ring(): 1) free grants on rinfo->grants list */
    while (free_pool) {
        struct model_persistent_gnt *cur = free_pool;
        free_pool = cur->next;
        poison_and_free(cur, sizeof(*cur));
    }

    /* blkif_free_ring(): 2) clean up in-flight shadow[] entries */
#ifdef FIX_APPLIED
    if (shadow.in_flight && shadow.operation != MODEL_BLKIF_OP_DISCARD) {
        for (unsigned int j = 0; j < shadow.u.rw.nr_segments; j++) {
            struct model_persistent_gnt *pg = shadow.grants_used[j];
            if (!pg)
                continue;
            shadow.grants_used[j] = NULL;
            free(pg);
        }
    }
#else
    if (shadow.in_flight) {
        for (unsigned int j = 0; j < shadow.u.rw.nr_segments; j++) {
            struct model_persistent_gnt *pg = shadow.grants_used[j];
            volatile uint32_t stale_gref = pg->gref;
            (void)stale_gref;
            free(pg);
        }
    }
#endif
}

/* =========================================================================
 * 3. 11329c (part 1): usbip_pad_iso() monotonic bounds & IN-only memmove
 * ========================================================================= */
struct model_iso_desc {
    uint32_t offset;
    uint32_t length;
    uint32_t actual_length;
    int status;
};

struct model_urb_iso {
    bool is_isoc;
    bool is_in;
    uint8_t *transfer_buffer;
    uint32_t transfer_buffer_length;
    uint32_t actual_length;
    int number_of_packets;
    int status;
    struct model_iso_desc iso_frame_desc[4];
};

__attribute__((noinline))
static void run_usbip_pad_iso(struct model_urb_iso *urb) {
    int np = urb->number_of_packets;
#ifdef FIX_APPLIED
    uint32_t actualoffset = urb->actual_length;
    uint32_t prev_end = 0;
    uint64_t total = 0;

    if (!urb->is_isoc || !urb->is_in)
        return;
    if (np <= 0 || urb->actual_length == 0)
        return;
    if (!urb->transfer_buffer ||
        urb->actual_length > urb->transfer_buffer_length) {
        urb->actual_length = 0;
        urb->status = -EPROTO;
        return;
    }
    for (int i = 0; i < np; i++) {
        uint32_t off = urb->iso_frame_desc[i].offset;
        uint32_t len = urb->iso_frame_desc[i].actual_length;
        if (off < prev_end || off > urb->transfer_buffer_length ||
            len > urb->transfer_buffer_length - off) {
            urb->actual_length = 0;
            urb->status = -EPROTO;
            return;
        }
        prev_end = off + len;
        total += len;
    }
    if (total != urb->actual_length) {
        urb->actual_length = 0;
        urb->status = -EPROTO;
        return;
    }
    for (int i = np - 1; i >= 0; i--) {
        uint32_t len = urb->iso_frame_desc[i].actual_length;
        uint32_t off = urb->iso_frame_desc[i].offset;
        actualoffset -= len;
        if (len > 0 && off != actualoffset) {
            memmove(urb->transfer_buffer + off,
                    urb->transfer_buffer + actualoffset, len);
        }
    }
#else
    int actualoffset = (int)urb->actual_length;
    if (!urb->is_isoc)
        return;
    if (np == 0 || urb->actual_length == 0)
        return;
    if (urb->actual_length == urb->transfer_buffer_length)
        return;
    for (int i = np - 1; i > 0; i--) {
        actualoffset -= (int)urb->iso_frame_desc[i].actual_length;
        memmove(urb->transfer_buffer + urb->iso_frame_desc[i].offset,
                urb->transfer_buffer + actualoffset,
                urb->iso_frame_desc[i].actual_length);
    }
#endif
}

__attribute__((noinline))
void model_11329c_usbip_pad_iso(void *ctx) {
    (void)ctx;
    uint8_t *buf = (uint8_t *)malloc(128);
    uint8_t *neighbor = (uint8_t *)malloc(128);
    if (!buf || !neighbor)
        _exit(2);
    memset(buf, 0x33, 128);
    poison_region_raw(neighbor, 128);

    struct model_urb_iso urb;
    memset(&urb, 0, sizeof(urb));
    urb.is_isoc = true;
    urb.is_in = true;
    urb.transfer_buffer = buf;
    urb.transfer_buffer_length = 128;
    urb.actual_length = 64;
    urb.number_of_packets = 2;
    urb.iso_frame_desc[0].offset = 0;
    urb.iso_frame_desc[0].actual_length = 32;
    urb.iso_frame_desc[1].offset = 160; /* OOB > 128 */
    urb.iso_frame_desc[1].actual_length = 32;

    run_usbip_pad_iso(&urb);

#ifdef FIX_APPLIED
    if (urb.status != -EPROTO || urb.actual_length != 0) {
        free(neighbor);
        free(buf);
        _exit(3);
    }
    /* Verify valid ISO IN unpack with packet 0 offset > 0 works */
    memset(buf, 0, 128);
    memset(buf + 0, 0xaa, 16);
    memset(buf + 16, 0xbb, 16);
    urb.status = 0;
    urb.actual_length = 32;
    urb.iso_frame_desc[0].offset = 16;
    urb.iso_frame_desc[0].actual_length = 16;
    urb.iso_frame_desc[1].offset = 64;
    urb.iso_frame_desc[1].actual_length = 16;
    run_usbip_pad_iso(&urb);
    if (urb.status != 0 || buf[16] != 0xaa || buf[64] != 0xbb) {
        free(neighbor);
        free(buf);
        _exit(4);
    }
#endif

    free(neighbor);
    free(buf);
}

/* =========================================================================
 * 4. 11329c (part 2): usbip_recv_xbuff() unsigned actual_length bounds
 * ========================================================================= */
__attribute__((noinline))
void model_11329c_usbip_recv_xbuff(void *ctx) {
    (void)ctx;
    uint32_t transfer_buffer_length = 128U;
    uint32_t actual_length = 0x80000020U; /* >= 2 GiB, negative if cast to int */
    bool is_out = false;
    int ret = 0;

#ifdef FIX_APPLIED
    if (actual_length > transfer_buffer_length ||
        actual_length > (uint32_t)INT_MAX) {
        actual_length = 0;
        ret = -EPIPE;
    } else if (!is_out && actual_length > 0) {
        ret = (int)actual_length;
    }
#else
    if (!is_out) {
        int size = (int)actual_length;
        if (!(size > 0)) {
            ret = 0; /* Bug: returns 0 with oversized urb->actual_length intact */
        } else if ((uint32_t)size > transfer_buffer_length) {
            ret = -EPIPE;
        }
    }
#endif

    /* Invariant required by USB core callers on success: actual_length <= len */
    if (ret >= 0 && actual_length > transfer_buffer_length) {
        _exit(1);
    }
}

/* =========================================================================
 * 5. 11329d: vhci_hcd rootport walk & TX/RX priv lifetime serialization
 * ========================================================================= */
#define MODEL_VHCI_HC_PORTS 8U

struct model_usb_dev {
    struct model_usb_dev *parent;
    uint8_t portnum;
};

struct model_vhci_priv {
    uint32_t seqnum;
    uint32_t pad;
    void *urb;
    void *canary_pad;
};

struct model_vhci_vdev {
    struct model_vhci_priv *tx_priv;
    struct model_vhci_priv *rx_head;
};

__attribute__((noinline))
static void vhci_rx_concurrent_ret_submit(struct model_vhci_vdev *vdev,
                                          uint32_t seqnum) {
    /* Wait/check tx_priv when 11329d fix is active */
    if (vdev->tx_priv && vdev->tx_priv->seqnum == seqnum)
        return;
    if (vdev->rx_head && vdev->rx_head->seqnum == seqnum) {
        struct model_vhci_priv *p = vdev->rx_head;
        vdev->rx_head = NULL;
        poison_and_free(p, sizeof(*p));
    }
}

__attribute__((noinline))
void model_11329d_vhci_tx_rx_and_port(void *ctx) {
    (void)ctx;
    /* Hierarchy: roothub (parent=NULL) -> ext_hub (port 2) -> leaf (port 12) */
    struct model_usb_dev roothub = {.parent = NULL, .portnum = 0};
    struct model_usb_dev ext_hub = {.parent = &roothub, .portnum = 2};
    struct model_usb_dev leaf_dev = {.parent = &ext_hub, .portnum = 12};

    uint8_t resolved_port = 0;
#ifdef FIX_APPLIED
    struct model_usb_dev *udev = &leaf_dev;
    if (udev->parent) {
        while (udev->parent->parent)
            udev = udev->parent;
        if (udev->portnum >= 1 && udev->portnum <= MODEL_VHCI_HC_PORTS)
            resolved_port = udev->portnum;
    }
    if (resolved_port != 2)
        _exit(2);
#else
    if (leaf_dev.portnum <= MODEL_VHCI_HC_PORTS)
        resolved_port = leaf_dev.portnum;
    (void)resolved_port;
#endif

    int dummy_urb = 0x1234;
    struct model_vhci_priv *priv =
        (struct model_vhci_priv *)calloc(1, sizeof(*priv));
    if (!priv)
        _exit(3);
    priv->seqnum = 77U;
    priv->urb = &dummy_urb;

    struct model_vhci_vdev vdev = {.tx_priv = NULL, .rx_head = NULL};
#ifdef FIX_APPLIED
    /* 11329d fix: hold in vdev.tx_priv off priv_rx until sendmsg completes */
    vdev.tx_priv = priv;
#else
    /* Pre-fix: dequeue_from_priv_tx moves priv onto priv_rx BEFORE sendmsg */
    vdev.rx_head = priv;
#endif

    /* Concurrent RX thread receives RET_SUBMIT for seqnum 77 mid-send */
    vhci_rx_concurrent_ret_submit(&vdev, 77U);

    /* TX thread still accesses priv during kernel_sendmsg */
    volatile uint32_t tx_seq = priv->seqnum;
    (void)tx_seq;

#ifdef FIX_APPLIED
    /* finish_priv_tx publishes to priv_rx, then RX thread frees cleanly */
    vdev.tx_priv = NULL;
    vdev.rx_head = priv;
    vhci_rx_concurrent_ret_submit(&vdev, 77U);
#endif
}

/* =========================================================================
 * 6. 39-MEDIUM S3-01: usbip-host stub_recv_cmd_unlink UAF after unlock
 * ========================================================================= */
struct model_stub_urb {
    int refcnt;
    int unlinked;
    void *canary_slot;
};

struct model_stub_priv {
    uint32_t seqnum;
    int num_urbs;
    int completed_urbs;
    int unlinking;
    struct model_stub_urb **urbs;
};

struct model_stub_sdev {
    struct model_stub_priv *active_priv;
};

__attribute__((noinline))
static void model_urb_put(struct model_stub_urb *u) {
    u->refcnt--;
    if (u->refcnt == 0) {
        poison_and_free(u, sizeof(*u));
    }
}

__attribute__((noinline))
static void stub_concurrent_complete_on_unlock(struct model_stub_sdev *sdev) {
    struct model_stub_priv *p = sdev->active_priv;
    if (!p)
        return;
    sdev->active_priv = NULL;
    for (int i = 0; i < p->num_urbs; i++)
        model_urb_put(p->urbs[i]);
    poison_and_free(p->urbs, (size_t)p->num_urbs * sizeof(*p->urbs));
    poison_and_free(p, sizeof(*p));
}

__attribute__((noinline))
void model_s3_01_usbip_host_unlink(void *ctx) {
    (void)ctx;
    struct model_stub_priv *priv =
        (struct model_stub_priv *)calloc(1, sizeof(*priv));
    if (!priv)
        _exit(2);
    priv->seqnum = 100U;
    priv->num_urbs = 2;
    priv->completed_urbs = 0;
    priv->urbs = (struct model_stub_urb **)calloc(2, sizeof(*priv->urbs));
    if (!priv->urbs)
        _exit(2);
    for (int i = 0; i < 2; i++) {
        priv->urbs[i] =
            (struct model_stub_urb *)calloc(1, sizeof(struct model_stub_urb));
        if (!priv->urbs[i])
            _exit(2);
        priv->urbs[i]->refcnt = 1;
    }
    struct model_stub_sdev sdev = {.active_priv = priv};

#ifdef FIX_APPLIED
    /* S3-01 fix: under priv_lock, snapshot & pin remaining URBs */
    int first = priv->completed_urbs;
    int nr_urbs = priv->num_urbs - first;
    struct model_stub_urb **pinned =
        (struct model_stub_urb **)calloc((size_t)nr_urbs, sizeof(*pinned));
    if (!pinned)
        _exit(2);
    for (int i = 0; i < nr_urbs; i++) {
        priv->urbs[first + i]->refcnt++;
        pinned[i] = priv->urbs[first + i];
    }
    priv->unlinking = 1;
    /* Unlock: concurrent stub_complete frees priv immediately */
    stub_concurrent_complete_on_unlock(&sdev);

    /* Unlink pinned URBs without touching freed priv */
    for (int i = 0; i < nr_urbs; i++) {
        pinned[i]->unlinked = 1;
        model_urb_put(pinned[i]);
    }
    free(pinned);
#else
    priv->unlinking = 1;
    /* Unlock: concurrent stub_complete frees priv immediately */
    stub_concurrent_complete_on_unlock(&sdev);

    /* Pre-fix bug: walks priv->completed_urbs .. priv->num_urbs after unlock */
    for (int i = priv->completed_urbs; i < priv->num_urbs; i++) {
        priv->urbs[i]->unlinked = 1;
    }
#endif
}

/* =========================================================================
 * 7. 39-MEDIUM S3-02: xen-pciback negative config-space offset (-0xff0/-0x1000)
 * ========================================================================= */
#define MODEL_PCI_CFG_SPACE_EXP_SIZE 4096

static inline int model_pciback_valid_request(int offset, int size) {
#ifdef FIX_APPLIED
    if ((size == 1 || size == 2 || size == 4) && (offset % size) == 0 &&
        offset >= 0 && offset <= MODEL_PCI_CFG_SPACE_EXP_SIZE - size)
        return 1;
    return 0;
#else
    if ((size == 1 || size == 2 || size == 4) && (offset % size) == 0)
        return 1;
    return 0;
#endif
}

__attribute__((noinline))
static uint32_t pciback_mmcfg_read_u32(const uint8_t *ecam_base, int offset) {
    uint32_t val = 0;
    const uint8_t *addr = ecam_base + (ptrdiff_t)offset;
    memcpy(&val, addr, sizeof(val));
    return val;
}

__attribute__((noinline))
void model_s3_02_pciback_conf_offset(void *ctx) {
    (void)ctx;
    uint8_t *ecam_page = (uint8_t *)calloc(1, MODEL_PCI_CFG_SPACE_EXP_SIZE);
    uint8_t *neighbor = (uint8_t *)malloc(128);
    if (!ecam_page || !neighbor)
        _exit(2);
    poison_region_raw(neighbor, 128);

    /* Negative offset -0xff0 aliases BAR0 on segment 0; -64/-0x1000 reads OOB ECAM */
    int neg_bar0_alias = -0xff0;
    if (model_pciback_valid_request(neg_bar0_alias, 4)) {
        int neg_ecam_off = -64;
        if (model_pciback_valid_request(neg_ecam_off, 4)) {
            volatile uint32_t leak = pciback_mmcfg_read_u32(ecam_page, neg_ecam_off);
            (void)leak;
        }
        free(neighbor);
        free(ecam_page);
        _exit(1);
    }

    /* Verify valid boundaries [0, 4092] still succeed */
    if (!model_pciback_valid_request(0, 4) ||
        !model_pciback_valid_request(0x10, 4) ||
        !model_pciback_valid_request(4092, 4) ||
        model_pciback_valid_request(4096, 4)) {
        free(neighbor);
        free(ecam_page);
        _exit(3);
    }

    free(neighbor);
    free(ecam_page);
}

/* =========================================================================
 * 8. 39-MEDIUM v4l2loopback usercopy BUG() & xen-blkback S3b-07 WARN_ON ud2
 * ========================================================================= */
static inline void model_hardened_usercopy_check(size_t copy_len,
                                                 size_t slab_len) {
    if (copy_len > slab_len) {
        /* mm/usercopy.c:102 usercopy_abort() -> BUG() -> ud2 (0f 0b) */
        __builtin_trap();
    }
}

__attribute__((noinline))
void model_s3_v4l2_usercopy_and_blkback_warn(void *ctx) {
    (void)ctx;
    const size_t buffer_size = 1024;
    uint8_t *frame_buf = (uint8_t *)calloc(1, buffer_size);
    uint8_t *user_dst = (uint8_t *)calloc(1, 2048);
    if (!frame_buf || !user_dst)
        _exit(2);

    /* Compressed format VIDIOC_QBUF supplies bytesused > buffer.length */
    uint32_t qbuf_bytesused = 2048U;
    size_t read_count = 2048U;

#ifdef FIX_APPLIED
    if (qbuf_bytesused > buffer_size)
        qbuf_bytesused = (uint32_t)buffer_size;
    size_t copy_len = read_count;
    if (copy_len > buffer_size)
        copy_len = buffer_size;
    if (copy_len > qbuf_bytesused)
        copy_len = qbuf_bytesused;
#else
    size_t copy_len = read_count < qbuf_bytesused ? read_count : qbuf_bytesused;
#endif

    model_hardened_usercopy_check(copy_len, buffer_size);
    memcpy(user_dst, frame_buf, copy_len);

    /* S3b-07: xen-blkback ring->active premature set before read_per_ring_refs */
    bool ring_active = false;
#ifndef FIX_APPLIED
    ring_active = true; /* Pre-fix: set in xen_blkif_alloc_rings() */
#endif
    bool read_refs_ok = false; /* Frontend omitted ring-ref/event-channel */
    if (read_refs_ok) {
        ring_active = true;
    } else if (ring_active) {
        /* xen_blkif_disconnect() WARN_ON(i != nr_reqs) -> ud2 */
        __builtin_trap();
    }

    free(user_dst);
    free(frame_buf);
}

/* =========================================================================
 * 9. 48-MEDIUM 0001 & 0003: usbip URB_NO_TRANSFER_DMA_MAP / negative len / SG
 * ========================================================================= */
#define MODEL_URB_NO_TRANSFER_DMA_MAP 0x0004U
#define MODEL_URB_FREE_BUFFER         0x0100U
#define MODEL_PIPE_CONTROL            2
#define MODEL_PIPE_BULK               3

__attribute__((noinline))
void model_p2_0001_0003_usbip_dma_flags(void *ctx) {
    (void)ctx;
    uint32_t wire_flags =
        MODEL_URB_NO_TRANSFER_DMA_MAP | MODEL_URB_FREE_BUFFER;
    uint64_t urb_transfer_dma = 0; /* zeroed by usb_alloc_urb() */

#ifdef FIX_APPLIED
    uint32_t urb_flags =
        wire_flags & ~(MODEL_URB_NO_TRANSFER_DMA_MAP | MODEL_URB_FREE_BUFFER);
#else
    uint32_t urb_flags = wire_flags;
#endif

    /* usb_hcd_map_urb_for_dma(): skips mapping if URB_NO_TRANSFER_DMA_MAP set */
    if (!(urb_flags & MODEL_URB_NO_TRANSFER_DMA_MAP)) {
        urb_transfer_dma = 0xffff8000ULL; /* IOMMU-mapped buffer IOVA */
    }

    /* 0003: negative transfer_buffer_length & control-pipe scatterlist */
    int32_t wire_neg_len = -64;
    int ctrl_pipe = MODEL_PIPE_CONTROL;
    bool ctrl_use_sg = true;
    bool rejected_bad_submit = false;
#ifdef FIX_APPLIED
    if (wire_neg_len < 0 ||
        (ctrl_use_sg && ctrl_pipe != MODEL_PIPE_BULK)) {
        rejected_bad_submit = true;
    }
#else
    (void)wire_neg_len;
    (void)ctrl_pipe;
    (void)ctrl_use_sg;
#endif

    if (urb_transfer_dma == 0 || !rejected_bad_submit) {
        _exit(1);
    }
}

/* =========================================================================
 * 10. 48-MEDIUM 0002: stub_rx priv->num_urbs 4-byte integer UAF read
 * ========================================================================= */
struct model_p2_stub_priv {
    void *canary_head;
    int num_urbs;
    int completed_urbs;
    void *canary_tail;
};

__attribute__((noinline))
static void p2_0002_sync_complete_and_free(struct model_p2_stub_priv *p) {
    /* Tweaked request completes synchronously and stub_tx frees priv;
     * on x86 HCDs stale p->num_urbs remains 1 (or 0). */
    poison_region_raw(&p->canary_head, sizeof(p->canary_head));
    poison_region_raw(&p->canary_tail, sizeof(p->canary_tail));
    free(p);
}

__attribute__((noinline))
void model_p2_0002_stub_rx_num_urbs(void *ctx) {
    (void)ctx;
    int num_urbs = 1;
    struct model_p2_stub_priv *priv =
        (struct model_p2_stub_priv *)calloc(1, sizeof(*priv));
    if (!priv)
        _exit(2);
    priv->num_urbs = num_urbs;

#ifdef FIX_APPLIED
    for (int i = 0; i < num_urbs; i++) {
        p2_0002_sync_complete_and_free(priv);
        priv = NULL;
    }
#else
    for (int i = 0; i < priv->num_urbs; i++) {
        p2_0002_sync_complete_and_free(priv);
    }
#endif
}

/* =========================================================================
 * 11. 48-MEDIUM 0004: stub_rx err_urb dangling priv->urbs UAF/double-free
 * ========================================================================= */
struct model_p2_0004_priv {
    int num_urbs;
    int **urbs;
};

__attribute__((noinline))
static void p2_0004_cleanup_urbs(struct model_p2_0004_priv *p) {
    for (int k = 0; k < p->num_urbs; k++) {
        int * volatile u = p->urbs[k];
        (void)u;
    }
    if (p->urbs) {
        free(p->urbs);
        p->urbs = NULL;
    }
}

__attribute__((noinline))
void model_p2_0004_stub_rx_err_urb(void *ctx) {
    (void)ctx;
    struct model_p2_0004_priv priv;
    memset(&priv, 0, sizeof(priv));
    int num_urbs = 2;

#ifdef FIX_APPLIED
    priv.urbs = (int **)calloc((size_t)num_urbs, sizeof(*priv.urbs));
    if (!priv.urbs)
        _exit(2);
    priv.num_urbs = num_urbs;
    int i = 0;
    priv.urbs[0] = (int *)calloc(1, sizeof(int));
    if (!priv.urbs[0])
        _exit(2);
    i = 1;
    /* Simulate ENOMEM on 2nd usb_alloc_urb() -> goto err_urb */
    while (i-- > 0)
        free(priv.urbs[i]);
    free(priv.urbs);
    priv.urbs = NULL;
    priv.num_urbs = 0;
#else
    priv.num_urbs = num_urbs;
    priv.urbs = (int **)calloc((size_t)num_urbs, sizeof(*priv.urbs));
    if (!priv.urbs)
        _exit(2);
    priv.urbs[0] = (int *)calloc(1, sizeof(int));
    if (!priv.urbs[0])
        _exit(2);
    /* Simulate ENOMEM on 2nd usb_alloc_urb() -> pre-fix err_urb */
    free(priv.urbs[0]);
    poison_and_free(priv.urbs, (size_t)num_urbs * sizeof(*priv.urbs));
    /* Bug: priv.urbs not NULLed and priv.num_urbs stays 2 on priv_init */
#endif

    p2_0004_cleanup_urbs(&priv);
}

/* =========================================================================
 * 12. 48-MEDIUM 0005: vhci_hcd give back unlinked URBs still on priv_tx
 * ========================================================================= */
__attribute__((noinline))
void model_p2_0005_vhci_unlinked_giveback(void *ctx) {
    (void)ctx;
    bool on_priv_tx = true;
    bool on_priv_rx = false;
    int urb_unlinked = -ECONNRESET;
    bool urb_given_back = false;

    /* Connection dies while URB is still queued on priv_tx (never sent):
     * vhci_cleanup_unlink_list() only checks priv_rx. */
    if (on_priv_rx && urb_unlinked) {
        on_priv_rx = false;
        urb_given_back = true;
    }

#ifdef FIX_APPLIED
    /* 0005 fix: vhci_giveback_unlinked_urbs() sweeps priv_tx and priv_rx */
    if (on_priv_tx && urb_unlinked) {
        on_priv_tx = false;
        urb_given_back = true;
    }
#endif

    if (!urb_given_back || on_priv_tx) {
        _exit(1);
    }
}

/* =========================================================================
 * 13a & 13b. 48-MEDIUM 0009 & 0010: xen-blkfront BUG_ON (ud2) -> graceful err
 * ========================================================================= */
#define MODEL_BLKIF_STATE_DISCONNECTED 0
#define MODEL_BLKIF_STATE_CONNECTED    1
#define MODEL_BLKIF_STATE_ERROR        3

struct model_blkfront_info {
    unsigned int nr_rings;
    int connected;
    void *gd;
};

__attribute__((noinline))
void model_p2_0009_blkfront_re_talk_bug_on(void *ctx) {
    (void)ctx;
    int dummy_disk = 1;
    struct model_blkfront_info info = {
        .nr_rings = 1,
        .connected = MODEL_BLKIF_STATE_DISCONNECTED,
        .gd = &dummy_disk,
    };

    /* talk_to_blkback() called after Closing -> Connected xenstore transition */
#ifdef FIX_APPLIED
    if (info.nr_rings)
        return; /* -EBUSY instead of negotiate_mq() BUG_ON(info->nr_rings) */
#endif
    /* negotiate_mq(): BUG_ON(info->nr_rings) -> ud2 (0f 0b) */
    if (info.nr_rings)
        __builtin_trap();
}

__attribute__((noinline))
void model_p2_0010_blkfront_error_reconnect_bug_on(void *ctx) {
    (void)ctx;
    int dummy_disk = 1;
    struct model_blkfront_info info = {
        .nr_rings = 1,
        .connected = MODEL_BLKIF_STATE_ERROR,
        .gd = &dummy_disk,
    };

    /* blkfront_connect() called again while in BLKIF_STATE_ERROR */
    switch (info.connected) {
    case MODEL_BLKIF_STATE_CONNECTED:
        return;
#ifdef FIX_APPLIED
    case MODEL_BLKIF_STATE_ERROR:
        return;
#endif
    default:
        break;
    }

    /* xlvbd_alloc_gendisk(): BUG_ON(info->gd != NULL) -> ud2 (0f 0b) */
    if (info.gd != NULL)
        __builtin_trap();
}

/* =========================================================================
 * 14a. 10-LOW / 39-MEDIUM S3-05: xen-pciback suspend_noirq NULL drvdata (+0x18)
 * ========================================================================= */
struct model_pcibk_dev_data {
    uint8_t pad[0x18];
    uint8_t flags; /* bit 2: pm_suspend, matching movzbl 0x18(%r12), %eax */
};

__attribute__((noinline))
void model_10low_pciback_suspend_null_drvdata(void *ctx) {
    struct model_pcibk_dev_data *dev_data =
        (struct model_pcibk_dev_data *)ctx; /* NULL when deferred init failed */

#ifdef FIX_APPLIED
    if (dev_data && (dev_data->flags & 0x04U)) {
        __asm__ __volatile__("" : : : "memory");
    }
#else
    volatile uint8_t f = dev_data->flags;
    if (f & 0x04U) {
        __asm__ __volatile__("" : : : "memory");
    }
#endif
}

/* =========================================================================
 * 14b. 10-LOW: qubes-core-libvirt <emulator type=...> UAF & g_autofree free
 * ========================================================================= */
static int model_emulator_type_from_string(const char *s) {
    if (strcmp(s, "qemu") == 0)
        return 0;
    if (strcmp(s, "stubdom-linux") == 0)
        return 1;
    return -1;
}

__attribute__((noinline))
static void libvirt_g_autofree_cleanup(char **ptr) {
    if (ptr && *ptr) {
        free(*ptr);
        *ptr = NULL;
    }
}

__attribute__((noinline))
void model_10low_libvirt_emulator_autofree(void *ctx) {
    (void)ctx;
    char *tmp = (char *)malloc(32);
    if (!tmp)
        _exit(2);
    memcpy(tmp, "invalid-emu", 12);

#ifdef FIX_APPLIED
    int emulator_type = model_emulator_type_from_string(tmp);
    if (emulator_type < 0) {
        /* Error return: g_autofree frees tmp once */
        libvirt_g_autofree_cleanup(&tmp);
        return;
    }
    /* g_clear_pointer(&tmp, g_free) */
    free(tmp);
    tmp = NULL;
    libvirt_g_autofree_cleanup(&tmp);
#else
    /* Pre-fix: manual g_free(tmp) without clearing tmp, followed by g_autofree */
    int parsed = model_emulator_type_from_string(tmp);
    (void)parsed;
    poison_and_free(tmp, 32);
    libvirt_g_autofree_cleanup(&tmp);
#endif
}

/* =========================================================================
 * Test Runner
 * ========================================================================= */
struct test_entry {
    const char *id;
    void (*fn)(void *);
    void *ctx;
};

int main(void) {
    const struct test_entry tests[] = {
        {"11329a_xennet_rx_single_fetch", model_11329a_xennet_rx, NULL},
        {"11329b_blkfront_grants_discard_free", model_11329b_blkfront_free_ring, NULL},
        {"11329c_usbip_pad_iso_bounds", model_11329c_usbip_pad_iso, NULL},
        {"11329c_usbip_recv_xbuff_unsigned", model_11329c_usbip_recv_xbuff, NULL},
        {"11329d_vhci_rootport_and_tx_rx_race", model_11329d_vhci_tx_rx_and_port, NULL},
        {"39_MED_S3_01_usbip_host_unlink_uaf", model_s3_01_usbip_host_unlink, NULL},
        {"39_MED_S3_02_pciback_negative_offset", model_s3_02_pciback_conf_offset, NULL},
        {"39_MED_v4l2_usercopy_and_blkback_warn", model_s3_v4l2_usercopy_and_blkback_warn, NULL},
        {"48_MED_0001_0003_usbip_dma_flags_sg", model_p2_0001_0003_usbip_dma_flags, NULL},
        {"48_MED_0002_stub_rx_num_urbs_read", model_p2_0002_stub_rx_num_urbs, NULL},
        {"48_MED_0004_stub_rx_err_urb_dangling", model_p2_0004_stub_rx_err_urb, NULL},
        {"48_MED_0005_vhci_unlinked_giveback", model_p2_0005_vhci_unlinked_giveback, NULL},
        {"48_MED_0009_blkfront_nr_rings_bug_on", model_p2_0009_blkfront_re_talk_bug_on, NULL},
        {"48_MED_0010_blkfront_err_state_bug_on", model_p2_0010_blkfront_error_reconnect_bug_on, NULL},
        {"10_LOW_S3_05_pciback_null_drvdata", model_10low_pciback_suspend_null_drvdata, NULL},
        {"10_LOW_libvirt_emulator_autofree", model_10low_libvirt_emulator_autofree, NULL},
    };

#ifdef FIX_APPLIED
    const char *mode = "POST-FIX (-DFIX_APPLIED)";
#else
    const char *mode = "PRE-FIX (unpatched)";
#endif
    printf("=== Lane 07 Linux Frontends/Backends/USBIP PC-Control Suite [%s] ===\n",
           mode);

    int failures = 0;
    size_t unknown_cnt = 0;
    size_t n = sizeof(tests) / sizeof(tests[0]);
    for (size_t i = 0; i < n; i++) {
        pc_guard_report_t r;
        if (pc_guard_run_forked(tests[i].fn, tests[i].ctx, &r) != 0) {
            fprintf(stderr, "ERROR: pc_guard_run_forked failed on %s\n",
                    tests[i].id);
            return 2;
        }
        pc_guard_print_report(tests[i].id, &r);
        if (r.pc_unknown) unknown_cnt++;

        /* Across ALL pre-fix and post-fix cases: zero canary hits & zero PC control! */
        if (r.canary_hits != 0 || r.pc_controlled != 0 || ((r.msg_valid || IS_FIX_APPLIED) && r.pc_in_rx_text != 1) ||
            r.indirect_branch_fault != 0) {
            fprintf(stderr,
                    "FAIL [%s]: unexpected PC control or canary hit!\n",
                    tests[i].id);
            return 3;
        }

#ifdef FIX_APPLIED
        if (r.exit_status != 0 || r.caught_sig != 0 || r.term_sig != 0) {
            fprintf(stderr,
                    "FAIL [POST-FIX %s]: expected clean exit=0, got exit=%d sig=%d\n",
                    tests[i].id, r.exit_status,
                    r.caught_sig ? r.caught_sig : r.term_sig);
            failures++;
        }
#else
        if (r.exit_status == 0) {
            fprintf(stderr,
                    "FAIL [PRE-FIX %s]: expected pre-fix defect failure, got exit=%d!\n",
                    tests[i].id, r.exit_status);
            failures++;
        }
#endif
    }

    if (failures != 0) {
        fprintf(stderr, "SUITE FAILED (%s): %d/%zu unexpected outcomes\n",
                mode, failures, n);
        return 1;
    }

    if (unknown_cnt > 0) {
        printf("SUITE PASS (%s): %zu/%zu cases verified (canary_hits=0, observed_PC_CONTROLLED_0=%zu, PC_CONTROLLED_UNKNOWN=%zu).\n",
               mode, n, n, n - unknown_cnt, unknown_cnt);
    } else {
        printf("SUITE PASS (%s): %zu/%zu cases verified (canary_hits=0, PC_CONTROLLED=0).\n",
               mode, n, n);
    }
    return 0;
}
