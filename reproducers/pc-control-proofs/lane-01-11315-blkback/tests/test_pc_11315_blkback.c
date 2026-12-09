/*
 * Lane 01 (#11315 / H10-01): Cross-Boundary Program Counter (PC / RIP) Control
 * & Lifetime Invariance Verification Harness for Linux xen-blkback + events_base.
 *
 * Strictly non-weaponized defensive verification harness:
 *  - Models the exact 984-byte struct xenbus_device DWARF geometry (kmalloc-1k
 *    1024-byte slot: dev at +0x50, dev.driver_data at +0xc8, dev.release at +816,
 *    state at +864, event_channels at +960, events at +964) from Qubes OS 4.3.2
 *    dom0 kernel 6.18.64-1.qubes.fc41.x86_64.
 *  - Pre-fix (default):
 *      * Non-ASan pc_guard mode: immediately poisons all 1024 bytes of freed
 *        xendev upon xenbus_dev_release()/kfree() with pc_poison_with_canary_fn
 *        (subtest 1) and pc_poison_with_sentinel (subtest 2), then executes
 *        post-free handle_irq_for_port() and __unbind_from_irq(). Proves
 *        PC_CONTROLLED == 0, canary_hits == 0, pc_in_rx_text == 1, and that
 *        post-free memory side effects are strictly bounded 4-byte atomic
 *        counter updates at +960 (event_channels) and +964 (events).
 *      * ASan/UBSan mode: deterministically catches heap-use-after-free on both
 *        the __unbind_from_irq() (+960) and handle_irq_for_port() (+964) paths.
 *  - Post-fix (-DFIX_APPLIED, matching 11315-linux-xen-blkback-events-uaf.patch):
 *      * Proves get_device/put_device reference pinning across events_base.c
 *        (xen_irq_info_evtchn_setup, delayed_free_irq, rebind_evtchn_irq) and
 *        xen-blkback (be->dev, xen_blkif_free, xen_blkbk_remove) eliminates all
 *        post-free dereferences (0 post-free counter writes, 0 UAFs, 0 leaks,
 *        PC_CONTROLLED == 0).
 */

#include "../../common/pc_guard.h"

#include <assert.h>
#include <stdbool.h>
#include <stddef.h>
#include <sys/mman.h>

#if defined(__SANITIZE_ADDRESS__)
#define ASAN_ACTIVE 1
#elif defined(__has_feature)
#if __has_feature(address_sanitizer)
#define ASAN_ACTIVE 1
#endif
#endif

#define KMALLOC_1K_SLOT_SIZE 1024U
#define XENBUS_DEV_EXACT_SIZE 984U

enum xenbus_state {
    XenbusStateUnknown      = 0,
    XenbusStateInitialising = 1,
    XenbusStateInitWait     = 2,
    XenbusStateInitialised  = 3,
    XenbusStateConnected    = 4,
    XenbusStateClosing      = 5,
    XenbusStateClosed       = 6,
};

struct xenbus_device;

/* Exact 48-byte struct xenbus_watch layout (offsets +32..+79 in xenbus_device) */
struct xenbus_watch {
    void *list_next;
    void *list_prev;
    char *node;
    unsigned int nr_pending;
    unsigned int _pad0;
    bool (*will_handle)(struct xenbus_watch *w, const char *path, const char *token);
    void (*callback)(struct xenbus_watch *w, const char *path, const char *token);
};
_Static_assert(sizeof(struct xenbus_watch) == 48, "struct xenbus_watch must be 48 bytes");

/*
 * Exact 784-byte struct device layout (positioned at +0x50 in xenbus_device):
 *   kobj.kref    at device+56  (xenbus_device+136)
 *   driver       at device+104 (xenbus_device+184)
 *   driver_data  at device+120 (xenbus_device+200 == +0xc8)
 *   release      at device+736 (xenbus_device+816 == +0x330)
 */
struct device {
    uint8_t _kobj_prefix[56];
    atomic_int kref;
    uint32_t _kobj_state_bits;
    uint8_t _dev_pad_to_driver[40];
    void *driver;
    uint8_t _dev_pad_to_drvdata[8];
    void *driver_data;
    uint8_t _dev_pad_to_release[608];
    void (*release)(struct device *dev);
    void (*bus_remove)(struct xenbus_device *dev);
    int online;
    uint8_t _dev_tail_pad[28];
};
_Static_assert(sizeof(struct device) == 784, "struct device must be 784 bytes");
_Static_assert(offsetof(struct device, kref) == 56, "device.kref must be at +56");
_Static_assert(offsetof(struct device, driver_data) == 120, "device.driver_data must be at +120");
_Static_assert(offsetof(struct device, release) == 736, "device.release must be at +736");

/*
 * Exact 984-byte struct xenbus_device DWARF layout from Qubes 4.3.2 dom0
 * kernel 6.18.64-1.qubes.fc41.x86_64 (events_base.o / xen-blkback.ko).
 */
struct xenbus_device {
    const char *devicetype;                     /*   +0 (8)   */
    const char *nodename;                       /*   +8 (8)   */
    const char *otherend;                       /*  +16 (8)   */
    bool vanished;                              /*  +24 (1+3) */
    int otherend_id;                            /*  +28 (4)   */
    struct xenbus_watch otherend_watch;         /*  +32 (48)  */
    struct device dev __attribute__((aligned(8))); /* +80 (784) */
    enum xenbus_state state;                    /* +864 (4+4) */
    uint8_t down_completion[32] __attribute__((aligned(8))); /* +872 (32) */
    uint8_t work_item[32];                      /* +904 (32)  */
    uint8_t reclaim_sem[24];                    /* +936 (24)  */
    atomic_int event_channels;                  /* +960 (4)   */
    atomic_int events;                          /* +964 (4)   */
    atomic_int spurious_events;                 /* +968 (4)   */
    atomic_int jiffies_eoi_delayed;             /* +972 (4)   */
    unsigned int spurious_threshold;            /* +976 (4+4) */
} __attribute__((aligned(8)));

_Static_assert(sizeof(struct xenbus_device) == XENBUS_DEV_EXACT_SIZE,
               "struct xenbus_device must be 984 bytes");
_Static_assert(offsetof(struct xenbus_device, dev) == 0x50,
               "xenbus_device.dev must be at +0x50 (+80)");
_Static_assert(offsetof(struct xenbus_device, dev) + offsetof(struct device, driver_data) == 0xc8,
               "xenbus_device.dev.driver_data must be at +0xc8 (+200)");
_Static_assert(offsetof(struct xenbus_device, dev) + offsetof(struct device, release) == 816,
               "xenbus_device.dev.release must be at +816 (+0x330)");
_Static_assert(offsetof(struct xenbus_device, state) == 864,
               "xenbus_device.state must be at +864 (+0x360)");
_Static_assert(offsetof(struct xenbus_device, event_channels) == 960,
               "xenbus_device.event_channels must be at +960 (+0x3c0)");
_Static_assert(offsetof(struct xenbus_device, events) == 964,
               "xenbus_device.events must be at +964 (+0x3c4)");
_Static_assert(offsetof(struct xenbus_device, spurious_events) == 968,
               "xenbus_device.spurious_events must be at +968 (+0x3c8)");
_Static_assert(offsetof(struct xenbus_device, jiffies_eoi_delayed) == 972,
               "xenbus_device.jiffies_eoi_delayed must be at +972 (+0x3cc)");
_Static_assert(offsetof(struct xenbus_device, spurious_threshold) == 976,
               "xenbus_device.spurious_threshold must be at +976 (+0x3d0)");

#define container_of(ptr, type, member) \
    ((type *)((char *)(ptr) - offsetof(type, member)))
#define to_xenbus_device(d) container_of(d, struct xenbus_device, dev)

enum poison_mode {
    POISON_NONE = 0,
    POISON_CANARY_FN = 1,
    POISON_SENTINEL = 2,
};

struct slab_1k_tracker {
    void *page_base;
    size_t map_len;
    enum poison_mode mode;
    bool freed;
    int free_count;
    int live_xendevs;
    uint8_t post_poison_snapshot[KMALLOC_1K_SLOT_SIZE];
};

static struct slab_1k_tracker g_slot;

static struct xenbus_device *kzalloc_xendev_1k_slot(int online) {
    struct xenbus_device *xendev = NULL;
#if defined(ASAN_ACTIVE)
    xendev = (struct xenbus_device *)calloc(1, KMALLOC_1K_SLOT_SIZE);
    assert(xendev != NULL);
#else
    void *mem = mmap(NULL, 4096, PROT_READ | PROT_WRITE,
                     MAP_PRIVATE | MAP_ANONYMOUS, -1, 0);
    assert(mem != MAP_FAILED);
    memset(mem, 0, KMALLOC_1K_SLOT_SIZE);
    g_slot.page_base = mem;
    g_slot.map_len = 4096;
    g_slot.freed = false;
    g_slot.free_count = 0;
    xendev = (struct xenbus_device *)mem;
#endif
    g_slot.live_xendevs++;

    /* Trailing string storage inside the 1024-byte kmalloc-1k object (bytes 984..1009) */
    const char *nodename = "backend/vbd/68/51712";
    const char *devtype = "vbd";
    char *strbuf = (char *)xendev + sizeof(*xendev);
    memcpy(strbuf, nodename, strlen(nodename) + 1);
    xendev->nodename = strbuf;
    strbuf += strlen(nodename) + 1;
    memcpy(strbuf, devtype, strlen(devtype) + 1);
    xendev->devicetype = strbuf;

    xendev->otherend_id = 68;
    xendev->state = XenbusStateConnected;
    atomic_init(&xendev->dev.kref, 1);
    xendev->dev.online = online;
    atomic_init(&xendev->event_channels, 0);
    atomic_init(&xendev->events, 0);
    atomic_init(&xendev->spurious_events, 0);
    atomic_init(&xendev->jiffies_eoi_delayed, 0);
    xendev->spurious_threshold = 1;
    return xendev;
}

static inline void cleanup_xendev_1k_slot_mapping(void) {
#if !defined(ASAN_ACTIVE)
    if (g_slot.page_base != NULL) {
        munmap(g_slot.page_base, g_slot.map_len);
        g_slot.page_base = NULL;
        g_slot.map_len = 0;
    }
#endif
}

/* Models xenbus_dev_release() in drivers/xen/xenbus/xenbus_probe.c:456-460 */
__attribute__((noinline))
static void xenbus_dev_release(struct device *dev) {
    if (!dev) {
        return;
    }
    struct xenbus_device *xendev = to_xenbus_device(dev);
    g_slot.live_xendevs--;
#if defined(ASAN_ACTIVE)
    free(xendev);
#else
    assert(!g_slot.freed);
    g_slot.freed = true;
    g_slot.free_count++;
    if (g_slot.mode == POISON_CANARY_FN) {
        pc_poison_with_canary_fn(xendev, KMALLOC_1K_SLOT_SIZE);
    } else if (g_slot.mode == POISON_SENTINEL) {
        pc_poison_with_sentinel(xendev, KMALLOC_1K_SLOT_SIZE);
    }
    memcpy(g_slot.post_poison_snapshot, xendev, KMALLOC_1K_SLOT_SIZE);
#endif
}

/* Models drivers/base/core.c:get_device / put_device / device_unregister */
__attribute__((noinline, used))
static struct device *get_device(struct device *dev) {
    if (dev) {
        int prev = atomic_fetch_add(&dev->kref, 1);
        assert(prev >= 1);
    }
    return dev;
}

__attribute__((noinline, used))
static void put_device(struct device *dev) {
    if (!dev) {
        return;
    }
    int prev = atomic_fetch_sub(&dev->kref, 1);
    assert(prev >= 1);
    if (prev == 1 && dev->release) {
        dev->release(dev);
    }
}

__attribute__((noinline, used))
static void device_unregister(struct device *dev) {
    struct xenbus_device *xendev = to_xenbus_device(dev);
    if (xendev->otherend_watch.node) {
        free(xendev->otherend_watch.node);
        xendev->otherend_watch.node = NULL;
        xendev->otherend_watch.will_handle = NULL;
        xendev->otherend_watch.callback = NULL;
    }
    if (dev->bus_remove) {
        dev->bus_remove(xendev);
    }
    put_device(dev);
}

static inline void *dev_get_drvdata(const struct device *dev) {
    return dev->driver_data;
}

static inline void dev_set_drvdata(struct device *dev, void *data) {
    dev->driver_data = data;
}

static inline bool xenbus_dev_is_online(const struct xenbus_device *dev) {
    return dev->dev.online != 0;
}

/*
 * Models xenbus_map_ring_valloc / xenbus_unmap_ring_vfree in
 * drivers/xen/xenbus/xenbus_client.c:745-869 (global xenbus_valloc_pages list).
 */
struct xenbus_map_node {
    void *vaddr;
    struct xenbus_map_node *next;
};

static struct xenbus_map_node *g_xenbus_valloc_pages = NULL;

static void *xenbus_map_ring_test_alloc(void) {
    void *area = calloc(1, 4096);
    struct xenbus_map_node *node = calloc(1, sizeof(*node));
    assert(area != NULL && node != NULL);
    node->vaddr = area;
    node->next = g_xenbus_valloc_pages;
    g_xenbus_valloc_pages = node;
    return area;
}

__attribute__((noinline, used))
static int xenbus_unmap_ring_vfree(struct xenbus_device *dev, void *vaddr) {
    struct xenbus_map_node **pp = &g_xenbus_valloc_pages;
    while (*pp) {
        if ((*pp)->vaddr == vaddr) {
            struct xenbus_map_node *found = *pp;
            *pp = found->next;
            free(found->vaddr);
            free(found);
            return 0;
        }
        pp = &(*pp)->next;
    }
    if (dev && dev->nodename) {
        fprintf(stderr, "xenbus_dev_error(%s): bad vaddr\n", dev->nodename);
    }
    return -ENOENT;
}

/*
 * Models drivers/xen/events/events_base.c (IRQT_EVTCHN == 4, matching events_base.o).
 */
enum xen_irq_type {
    IRQT_UNBOUND = 0,
    IRQT_PIRQ    = 1,
    IRQT_VIRQ    = 2,
    IRQT_IPI     = 3,
    IRQT_EVTCHN  = 4,
};

typedef unsigned int evtchn_port_t;

struct irq_info {
    enum xen_irq_type type;
    unsigned int irq;
    evtchn_port_t evtchn;
    unsigned short cpu;
    short refcnt;
    bool is_static;
    atomic_int is_active;
    bool rcu_queued;
    union {
        struct xenbus_device *interdomain;
    } u;
};

#define MAX_TEST_IRQS 32
static struct irq_info *g_irq_table[MAX_TEST_IRQS];
static struct irq_info *g_rcu_free_queue[MAX_TEST_IRQS];
static size_t g_rcu_free_count = 0;

/* Models delayed_free_irq() in drivers/xen/events/events_base.c:314-330 */
__attribute__((noinline, used))
static void delayed_free_irq(struct irq_info *info) {
    unsigned int irq = info->irq;
#ifdef FIX_APPLIED
    if (info->type == IRQT_EVTCHN && info->u.interdomain) {
        put_device(&info->u.interdomain->dev);
    }
#endif
    if (irq < MAX_TEST_IRQS) {
        g_irq_table[irq] = NULL;
    }
    free(info);
}

static void drain_rcu_delayed_free_irqs(void) {
    for (size_t i = 0; i < g_rcu_free_count; i++) {
        delayed_free_irq(g_rcu_free_queue[i]);
        g_rcu_free_queue[i] = NULL;
    }
    g_rcu_free_count = 0;
}

/* Models xen_irq_info_evtchn_setup() in drivers/xen/events/events_base.c:353-378 */
__attribute__((noinline, used))
static int xen_irq_info_evtchn_setup(struct irq_info *info,
                                     evtchn_port_t evtchn,
                                     struct xenbus_device *dev) {
#ifdef FIX_APPLIED
    struct xenbus_device *old_dev =
        (info->type == IRQT_EVTCHN) ? info->u.interdomain : NULL;
#endif
    assert(info->type == IRQT_UNBOUND || info->type == IRQT_EVTCHN);
    info->type = IRQT_EVTCHN;
    info->evtchn = evtchn;
    info->cpu = 0;

#ifdef FIX_APPLIED
    if (dev) {
        get_device(&dev->dev);
        atomic_fetch_add(&dev->event_channels, 1);
    }
    info->u.interdomain = dev;
    if (old_dev) {
        atomic_fetch_sub(&old_dev->event_channels, 1);
        put_device(&old_dev->dev);
    }
#else
    info->u.interdomain = dev;
    if (dev) {
        atomic_fetch_add(&dev->event_channels, 1);
    }
#endif
    return 0;
}

static int bind_interdomain_evtchn_to_irq_lateeoi(struct xenbus_device *dev,
                                                  unsigned int irq,
                                                  evtchn_port_t local_port) {
    assert(irq > 0 && irq < MAX_TEST_IRQS);
    struct irq_info *info = calloc(1, sizeof(*info));
    assert(info != NULL);
    info->irq = irq;
    info->refcnt = 1;
    atomic_init(&info->is_active, 0);
    int rc = xen_irq_info_evtchn_setup(info, local_port, dev);
    assert(rc == 0);
    g_irq_table[irq] = info;
    return (int)irq;
}

/* Models __unbind_from_irq() in drivers/xen/events/events_base.c:983-1035 */
__attribute__((noinline, used))
static void __unbind_from_irq(struct irq_info *info, unsigned int irq) {
    (void)irq;
    if (!info) {
        return;
    }
    if (info->refcnt > 0) {
        info->refcnt--;
        if (info->refcnt != 0) {
            return;
        }
    }
    if (info->evtchn != 0) {
        if (info->type == IRQT_EVTCHN) {
            struct xenbus_device *dev = info->u.interdomain;
            if (dev) {
                /* Offset +960 (+0x3c0): lock decl 0x3c0(%rax) */
                atomic_fetch_sub(&dev->event_channels, 1);
            }
        }
        info->evtchn = 0;
    }
    assert(g_rcu_free_count < MAX_TEST_IRQS);
    info->rcu_queued = true;
    g_rcu_free_queue[g_rcu_free_count++] = info;
}

static void unbind_from_irqhandler(unsigned int irq) {
    assert(irq < MAX_TEST_IRQS);
    __unbind_from_irq(g_irq_table[irq], irq);
}

/* Models handle_irq_for_port() in drivers/xen/events/events_base.c:1674-1705 */
__attribute__((noinline, used))
static void handle_irq_for_port(unsigned int irq) {
    if (irq >= MAX_TEST_IRQS) {
        return;
    }
    struct irq_info *info = g_irq_table[irq];
    if (!info || info->rcu_queued) {
        return;
    }
    if (atomic_exchange(&info->is_active, 1)) {
        return;
    }
    struct xenbus_device *dev =
        (info->type == IRQT_EVTCHN) ? info->u.interdomain : NULL;
    if (dev) {
        /* Offset +964 (+0x3c4): lock incl 0x3c4(%rax) */
        atomic_fetch_add(&dev->events, 1);
    }
}

/* Models rebind_evtchn_irq() in drivers/xen/events/events_base.c:1760-1785 */
__attribute__((noinline, used))
static void rebind_evtchn_irq(evtchn_port_t new_evtchn, unsigned int irq) {
    assert(irq < MAX_TEST_IRQS);
    struct irq_info *info = g_irq_table[irq];
    assert(info != NULL && info->type != IRQT_UNBOUND);
    info->irq = irq;
#ifdef FIX_APPLIED
    (void)xen_irq_info_evtchn_setup(
        info, new_evtchn,
        info->type == IRQT_EVTCHN ? info->u.interdomain : NULL);
#else
    (void)xen_irq_info_evtchn_setup(info, new_evtchn, NULL);
#endif
}

static void xen_irq_lateeoi(unsigned int irq) {
    if (irq < MAX_TEST_IRQS && g_irq_table[irq]) {
        atomic_store(&g_irq_table[irq]->is_active, 0);
    }
}

/*
 * Models drivers/block/xen-blkback/xenbus.c structures & teardown lifecycle.
 */
struct xen_blkif;

struct xen_blkif_ring {
    struct xen_blkif *blkif;
    unsigned int irq;
    bool active;
    bool xenblkd_running;
    void *blk_ring;
    atomic_int inflight;
};

struct backend_info {
    struct xenbus_device *dev;
    struct xen_blkif *blkif;
    struct xenbus_watch backend_watch;
    char *mode;
};

struct xen_blkif {
    struct backend_info *be;
    atomic_int refcnt;
    unsigned int nr_rings;
    struct xen_blkif_ring *rings;
};

static bool g_fail_blkif_alloc = false;

static void xen_blkif_get(struct xen_blkif *blkif) {
    atomic_fetch_add(&blkif->refcnt, 1);
}

/* Models xen_blkif_disconnect() in drivers/block/xen-blkback/xenbus.c:302-360 */
__attribute__((noinline, used))
static int xen_blkif_disconnect(struct xen_blkif *blkif) {
    bool busy = false;

    for (unsigned int r = 0; r < blkif->nr_rings; r++) {
        struct xen_blkif_ring *ring = &blkif->rings[r];
        if (!ring->active) {
            continue;
        }
        /* kthread_stop(ring->xenblkd) stops late-EOI worker BEFORE returning -EBUSY */
        if (ring->xenblkd_running) {
            ring->xenblkd_running = false;
        }
        if (atomic_load(&ring->inflight) > 0) {
            busy = true;
            continue;
        }
        if (ring->irq) {
            unbind_from_irqhandler(ring->irq);
            ring->irq = 0;
        }
        if (ring->blk_ring) {
            int rc = xenbus_unmap_ring_vfree(blkif->be->dev, ring->blk_ring);
            assert(rc == 0);
            ring->blk_ring = NULL;
        }
        ring->active = false;
    }

    if (busy) {
        return -EBUSY;
    }

    free(blkif->rings);
    blkif->rings = NULL;
    blkif->nr_rings = 0;
    return 0;
}

/* Models xen_blkif_free() in drivers/block/xen-blkback/xenbus.c:361-375 */
__attribute__((noinline, used))
static void xen_blkif_free(struct xen_blkif *blkif) {
#ifdef FIX_APPLIED
    struct xenbus_device *dev = blkif->be->dev;
#endif
    int err = xen_blkif_disconnect(blkif);
    assert(err == 0);
    free(blkif->be->mode);
    free(blkif->be);
#ifdef FIX_APPLIED
    put_device(&dev->dev);
#endif
    free(blkif);
}

static void xen_blkif_put(struct xen_blkif *blkif) {
    if (atomic_fetch_sub(&blkif->refcnt, 1) == 1) {
        xen_blkif_free(blkif);
    }
}

/* Models xen_blkbk_remove() in drivers/block/xen-blkback/xenbus.c:547-577 */
__attribute__((noinline, used))
static void xen_blkbk_remove(struct xenbus_device *dev) {
    struct backend_info *be = (struct backend_info *)dev_get_drvdata(&dev->dev);
#ifdef FIX_APPLIED
    if (!be) {
        return;
    }
#else
    if (!be) {
        return;
    }
#endif
    if (be->backend_watch.node) {
        free(be->backend_watch.node);
        be->backend_watch.node = NULL;
    }
    dev_set_drvdata(&dev->dev, NULL);

    if (be->blkif) {
        /* Return value (-EBUSY when inflight > 0) is ignored */
        (void)xen_blkif_disconnect(be->blkif);
        xen_blkif_put(be->blkif);
    } else {
#ifdef FIX_APPLIED
        put_device(&dev->dev);
#endif
        free(be);
    }
}

/* Models xen_blkbk_probe() in drivers/block/xen-blkback/xenbus.c:648-715 */
__attribute__((noinline, used))
static int xen_blkbk_probe(struct xenbus_device *dev) {
    struct backend_info *be = calloc(1, sizeof(*be));
    assert(be != NULL);
    be->dev = dev;
#ifdef FIX_APPLIED
    get_device(&dev->dev);
#endif
    dev_set_drvdata(&dev->dev, be);

    if (g_fail_blkif_alloc) {
        xen_blkbk_remove(dev);
        return -ENOMEM;
    }

    struct xen_blkif *blkif = calloc(1, sizeof(*blkif));
    assert(blkif != NULL);
    atomic_init(&blkif->refcnt, 1);
    be->blkif = blkif;
    be->blkif->be = be;
    be->mode = strdup("w");
    be->backend_watch.node = strdup("backend/vbd/68/51712/physical-device");
    assert(be->mode != NULL && be->backend_watch.node != NULL);
    return 0;
}

static void connect_two_queues(struct xenbus_device *dev, struct xen_blkif *blkif) {
    blkif->nr_rings = 2;
    blkif->rings = calloc(2, sizeof(struct xen_blkif_ring));
    assert(blkif->rings != NULL);
    for (unsigned int q = 0; q < 2; q++) {
        struct xen_blkif_ring *ring = &blkif->rings[q];
        ring->blkif = blkif;
        ring->active = true;
        ring->xenblkd_running = true;
        atomic_init(&ring->inflight, 0);
        ring->blk_ring = xenbus_map_ring_test_alloc();
        /* Match live Trace 17 dom0 local ports 582 (0x246) and 583 (0x247) */
        ring->irq = (unsigned int)bind_interdomain_evtchn_to_irq_lateeoi(
            dev, 10U + q, 582U + q);
    }
}

/* Models frontend_changed() in drivers/block/xen-blkback/xenbus.c:815-880 */
__attribute__((noinline, used))
static void frontend_changed(struct xenbus_device *dev,
                             enum xenbus_state frontend_state) {
    struct backend_info *be = (struct backend_info *)dev_get_drvdata(&dev->dev);

    switch (frontend_state) {
    case XenbusStateClosed:
        if (be && be->blkif) {
            (void)xen_blkif_disconnect(be->blkif);
        }
        dev->state = XenbusStateClosed;
        if (xenbus_dev_is_online(dev)) {
            break;
        }
        __attribute__((fallthrough));
    case XenbusStateUnknown:
        device_unregister(&dev->dev);
        break;
    default:
        break;
    }
}

static struct xenbus_device *create_connected_vbd(int online,
                                                  struct xen_blkif **out_blkif) {
    struct xenbus_device *xendev = kzalloc_xendev_1k_slot(online);
    xendev->dev.release = xenbus_dev_release;
    xendev->dev.bus_remove = xen_blkbk_remove;
    xendev->otherend_watch.node = strdup("/local/domain/68/device/vbd/51712/state");
    assert(xendev->otherend_watch.node != NULL);

    int rc = xen_blkbk_probe(xendev);
    assert(rc == 0);
    struct backend_info *be = (struct backend_info *)dev_get_drvdata(&xendev->dev);
    assert(be != NULL && be->blkif != NULL);
    connect_two_queues(xendev, be->blkif);
    *out_blkif = be->blkif;
    return xendev;
}

#if !defined(ASAN_ACTIVE)
static void verify_poisoned_slot_deltas(const struct xenbus_device *xendev,
                                        int expected_evtchn_delta,
                                        int expected_events_delta) {
    const uint8_t *cur = (const uint8_t *)xendev;
    const uint8_t *snap = g_slot.post_poison_snapshot;

    /* Bytes [0..959] (including otherend_watch callbacks & dev.release at +816): untouched */
    for (size_t i = 0; i < offsetof(struct xenbus_device, event_channels); i++) {
        if (cur[i] != snap[i]) {
            fprintf(stderr, "UNEXPECTED post-free byte modification at +%zu\n", i);
            _exit(20);
        }
    }

    /* Offset +960 (event_channels, 4 bytes) and +964 (events, 4 bytes) */
    int32_t snap_ec = 0, cur_ec = 0, snap_ev = 0, cur_ev = 0;
    memcpy(&snap_ec, snap + 960, sizeof(int32_t));
    memcpy(&cur_ec, cur + 960, sizeof(int32_t));
    memcpy(&snap_ev, snap + 964, sizeof(int32_t));
    memcpy(&cur_ev, cur + 964, sizeof(int32_t));

    if (cur_ec - snap_ec != expected_evtchn_delta) {
        fprintf(stderr, "UNEXPECTED +960 delta: got %d expected %d\n",
                cur_ec - snap_ec, expected_evtchn_delta);
        _exit(21);
    }
    if (cur_ev - snap_ev != expected_events_delta) {
        fprintf(stderr, "UNEXPECTED +964 delta: got %d expected %d\n",
                cur_ev - snap_ev, expected_events_delta);
        _exit(22);
    }

    /* Bytes [968..1023]: untouched (kthread_stop prevented post-free lateeoi writes) */
    for (size_t i = offsetof(struct xenbus_device, spurious_events);
         i < KMALLOC_1K_SLOT_SIZE; i++) {
        if (cur[i] != snap[i]) {
            fprintf(stderr, "UNEXPECTED post-free trailing byte modification at +%zu\n", i);
            _exit(23);
        }
    }
}

static void run_pc_guard_scenario_child(void *ctx) {
    enum poison_mode mode = *(const enum poison_mode *)ctx;
    memset(&g_slot, 0, sizeof(g_slot));
    g_slot.mode = mode;

    struct xen_blkif *blkif = NULL;
    struct xenbus_device *xendev = create_connected_vbd(1, &blkif);

    /* Step 1: Submit in-flight BIO on each queue; worker armed lateeoi */
    for (unsigned int q = 0; q < blkif->nr_rings; q++) {
        xen_blkif_get(blkif);
        atomic_fetch_add(&blkif->rings[q].inflight, 1);
        xen_irq_lateeoi(blkif->rings[q].irq);
    }

#ifdef FIX_APPLIED
    /* Verify rebind_evtchn_irq() balances device refcount & preserves interdomain */
    rebind_evtchn_irq(682U, blkif->rings[0].irq);
    assert(atomic_load(&xendev->dev.kref) == 4);
    assert(atomic_load(&xendev->event_channels) == 2);
#endif

    /*
     * Step 2: Guest writes "0" (XenbusStateUnknown) to device/vbd/<vdev>/state while
     * BIOs remain in flight -> xen_blkif_disconnect() returns -EBUSY.
     *  - Pre-fix: put_device() drops kref 1->0 synchronously -> xenbus_dev_release()
     *    frees xendev AND poisons all 1024 bytes with canary_fn or sentinel!
     *  - Post-fix: kref drops 4->3 -> xendev remains live until BIOs + RCU drain.
     */
    frontend_changed(xendev, XenbusStateUnknown);

#ifdef FIX_APPLIED
    assert(!g_slot.freed);
    assert(atomic_load(&xendev->dev.kref) == 3);
#else
    assert(g_slot.freed);
    assert(g_slot.free_count == 1);
#endif

    /* Step 3: Incoming event-channel upcalls arrive before IRQ unbind */
    handle_irq_for_port(10U);
    handle_irq_for_port(11U);

    /* Step 4: In-flight BIOs complete -> deferred xen_blkif_free() runs __unbind_from_irq() */
    for (unsigned int q = 0; q < 2; q++) {
        atomic_fetch_sub(&blkif->rings[q].inflight, 1);
        xen_blkif_put(blkif);
    }

#ifdef FIX_APPLIED
    /* blkif->be ref dropped (3->2), 2 RCU IRQ refs still keep xendev alive */
    assert(!g_slot.freed);
    assert(atomic_load(&xendev->dev.kref) == 2);
#endif

    /* Step 5: RCU grace period finishes -> delayed_free_irq() runs */
    drain_rcu_delayed_free_irqs();

#ifdef FIX_APPLIED
    /* Released ONLY now after all IRQ + blkif accesses completed: 0 post-free writes */
    assert(g_slot.freed);
    assert(g_slot.free_count == 1);
    assert(g_slot.live_xendevs == 0);
    verify_poisoned_slot_deltas(xendev, 0, 0);
#else
    /* Pre-fix: strictly -2 at +960 and +2 at +964, 0 canary hits, 0 other bytes touched */
    assert(pc_canary_hits() == 0);
    assert(g_slot.live_xendevs == 0);
    verify_poisoned_slot_deltas(xendev, -2, +2);
#endif

    cleanup_xendev_1k_slot_mapping();
}
#endif /* !ASAN_ACTIVE */

#ifdef FIX_APPLIED
static void verify_fix_additional_invariants(void) {
    /* 1. XenbusStateClosed with online=1 (!xenbus_dev_is_online guard) -> online=0 teardown */
    {
        struct xen_blkif *blkif = NULL;
        struct xenbus_device *xendev = create_connected_vbd(1, &blkif);
        frontend_changed(xendev, XenbusStateClosed);
        assert(g_slot.live_xendevs == 1);
        drain_rcu_delayed_free_irqs();
        assert(g_slot.live_xendevs == 1);

        xendev->dev.online = 0;
        frontend_changed(xendev, XenbusStateClosed);
        drain_rcu_delayed_free_irqs();
        assert(g_slot.live_xendevs == 0);
        cleanup_xendev_1k_slot_mapping();
    }

    /* 2. xen_irq_info_evtchn_setup(..., NULL) explicit old_dev release */
    {
        struct xenbus_device *xendev = kzalloc_xendev_1k_slot(1);
        xendev->dev.release = xenbus_dev_release;
        int irq = bind_interdomain_evtchn_to_irq_lateeoi(xendev, 15U, 590U);
        assert(atomic_load(&xendev->dev.kref) == 2);
        assert(atomic_load(&xendev->event_channels) == 1);

        (void)xen_irq_info_evtchn_setup(g_irq_table[irq], 591U, NULL);
        assert(atomic_load(&xendev->dev.kref) == 1);
        assert(atomic_load(&xendev->event_channels) == 0);

        unbind_from_irqhandler((unsigned int)irq);
        drain_rcu_delayed_free_irqs();
        put_device(&xendev->dev);
        assert(g_slot.live_xendevs == 0);
        cleanup_xendev_1k_slot_mapping();
    }

    /* 3. xen_blkbk_probe blkif allocation failure balances get_device/put_device */
    {
        struct xenbus_device *xendev = kzalloc_xendev_1k_slot(1);
        xendev->dev.release = xenbus_dev_release;
        g_fail_blkif_alloc = true;
        int err = xen_blkbk_probe(xendev);
        g_fail_blkif_alloc = false;
        assert(err == -ENOMEM);
        assert(atomic_load(&xendev->dev.kref) == 1);
        put_device(&xendev->dev);
        assert(g_slot.live_xendevs == 0);
        cleanup_xendev_1k_slot_mapping();
    }
}
#endif

#if defined(ASAN_ACTIVE)
static void run_asan_scenario(bool trigger_irq_before_unbind) {
    struct xen_blkif *blkif = NULL;
    struct xenbus_device *xendev = create_connected_vbd(1, &blkif);

    for (unsigned int q = 0; q < blkif->nr_rings; q++) {
        xen_blkif_get(blkif);
        atomic_fetch_add(&blkif->rings[q].inflight, 1);
        xen_irq_lateeoi(blkif->rings[q].irq);
    }

#ifdef FIX_APPLIED
    rebind_evtchn_irq(682U, blkif->rings[0].irq);
#endif

    frontend_changed(xendev, XenbusStateUnknown);

    if (trigger_irq_before_unbind) {
        /* Pre-fix ASan: triggers heap-use-after-free at +964 in handle_irq_for_port */
        handle_irq_for_port(10U);
        handle_irq_for_port(11U);
    }

    for (unsigned int q = 0; q < 2; q++) {
        atomic_fetch_sub(&blkif->rings[q].inflight, 1);
        /* Pre-fix ASan: triggers heap-use-after-free at +960 in __unbind_from_irq */
        xen_blkif_put(blkif);
    }

    drain_rcu_delayed_free_irqs();
    assert(g_slot.live_xendevs == 0);
    cleanup_xendev_1k_slot_mapping();
}

#endif /* ASAN_ACTIVE */

static void noop_guard_child(void *ctx) {
    (void)ctx;
}

int main(int argc, char **argv) {
    if (argc > 1 && strcmp(argv[1], "guard_nop") == 0) {
        pc_guard_report_t nop_rep;
        return pc_guard_run_forked(noop_guard_child, NULL, &nop_rep);
    }

#if defined(ASAN_ACTIVE)
    bool irq_mode = (argc > 1 && strcmp(argv[1], "irq") == 0);
#ifdef FIX_APPLIED
    (void)irq_mode;
    run_asan_scenario(true);
    run_asan_scenario(false);
    verify_fix_additional_invariants();
    puts("ASAN_POST_FIX_PASS: 0 UAFs, 0 leaks, rebind_evtchn_irq & XenbusStateUnknown refcounts balanced.");
    return 0;
#else
    run_asan_scenario(irq_mode);
    fprintf(stderr, "FAIL: ASan pre-fix unexpectedly completed without catching UAF\n");
    return 1;
#endif
#else
    pc_guard_report_t rep_canary;
    pc_guard_report_t rep_sentinel;
    enum poison_mode m_canary = POISON_CANARY_FN;
    enum poison_mode m_sentinel = POISON_SENTINEL;

#ifdef FIX_APPLIED
    const char *tag_canary = "post_fix_poison_canary_fn_1024B";
    const char *tag_sentinel = "post_fix_poison_sentinel_1024B";
#else
    const char *tag_canary = "pre_fix_poison_canary_fn_1024B";
    const char *tag_sentinel = "pre_fix_poison_sentinel_1024B";
#endif

    if (pc_guard_run_forked(run_pc_guard_scenario_child, &m_canary, &rep_canary) != 0) {
        fprintf(stderr, "pc_guard_run_forked(canary) failed\n");
        return 2;
    }
    pc_guard_print_report(tag_canary, &rep_canary);
    if (rep_canary.exit_status != 0 || rep_canary.caught_sig != 0 ||
        rep_canary.term_sig != 0 || rep_canary.pc_in_rx_text != 1 ||
        rep_canary.indirect_branch_fault != 0 || rep_canary.canary_hits != 0 ||
        rep_canary.pc_controlled != 0) {
        fprintf(stderr, "FAIL: unexpected PC control or fault in %s\n", tag_canary);
        return 3;
    }

    if (pc_guard_run_forked(run_pc_guard_scenario_child, &m_sentinel, &rep_sentinel) != 0) {
        fprintf(stderr, "pc_guard_run_forked(sentinel) failed\n");
        return 4;
    }
    pc_guard_print_report(tag_sentinel, &rep_sentinel);
    if (rep_sentinel.exit_status != 0 || rep_sentinel.caught_sig != 0 ||
        rep_sentinel.term_sig != 0 || rep_sentinel.pc_in_rx_text != 1 ||
        rep_sentinel.indirect_branch_fault != 0 || rep_sentinel.canary_hits != 0 ||
        rep_sentinel.pc_controlled != 0) {
        fprintf(stderr, "FAIL: unexpected PC control or fault in %s\n", tag_sentinel);
        return 5;
    }

#ifdef FIX_APPLIED
    g_slot.mode = POISON_CANARY_FN;
    verify_fix_additional_invariants();
    puts("PC_GUARD_POST_FIX_PASS: PC_CONTROLLED=0 canary_hits=0 post_free_writes=0 kref_balanced=1");
#else
    puts("PC_GUARD_PRE_FIX_PASS: PC_CONTROLLED=0 canary_hits=0 pc_in_rx_text=1 (bounded +960/-2 and +964/+2 counter writes only)");
#endif
    return 0;
#endif
}
