/*
 * Defensive unit/regression harness for H10-01:
 * Linux 6.18.64 drivers/block/xen-blkback/xenbus.c + drivers/xen/events/events_base.c
 * struct xenbus_device lifetime / reference-counting invariant check.
 */
#include <assert.h>
#include <errno.h>
#include <stdatomic.h>
#include <stdbool.h>
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>

enum xenbus_state {
    XenbusStateUnknown      = 0,
    XenbusStateInitialising = 1,
    XenbusStateInitWait     = 2,
    XenbusStateInitialised  = 3,
    XenbusStateConnected    = 4,
    XenbusStateClosing      = 5,
    XenbusStateClosed       = 6,
};

struct device {
    atomic_int kref;
    void *driver_data;
    void (*release)(struct device *dev);
    void (*bus_remove)(struct device *dev);
};

struct xenbus_device {
    const char *devicetype;
    const char *nodename;
    const char *otherend;
    int otherend_id;
    struct device dev;
    enum xenbus_state state;
    int online;
    atomic_int event_channels;
    atomic_int events;
    atomic_int spurious_events;
    unsigned int spurious_threshold;
};

#define container_of(ptr, type, member) \
    ((type *)((char *)(ptr) - __builtin_offsetof(type, member)))
#define to_xenbus_device(d) container_of(d, struct xenbus_device, dev)

#ifdef FIX_APPLIED
static void get_device(struct device *dev)
{
    int prev = atomic_fetch_add(&dev->kref, 1);
    assert(prev >= 1);
}
#endif

static void put_device(struct device *dev)
{
    if (atomic_fetch_sub(&dev->kref, 1) == 1) {
        if (dev->release)
            dev->release(dev);
    }
}

static void device_unregister(struct device *dev)
{
    if (dev->bus_remove)
        dev->bus_remove(dev);
    put_device(dev);
}

static void xenbus_dev_release(struct device *dev)
{
    struct xenbus_device *xendev = to_xenbus_device(dev);
    free(xendev);
}

enum xen_irq_type {
    IRQT_UNBOUND = 0,
    IRQT_EVTCHN  = 1,
};

struct irq_info {
    enum xen_irq_type type;
    int refcnt;
    atomic_int is_active;
    struct xenbus_device *interdomain; /* info->u.interdomain in events_base.c */
};

static struct irq_info *g_irq_table[16];

static int bind_interdomain_evtchn_to_irq_lateeoi(struct xenbus_device *dev, int irq)
{
    struct irq_info *info = calloc(1, sizeof(*info));
    assert(info != NULL);
    info->type = IRQT_EVTCHN;
    info->refcnt = 1;
    info->interdomain = dev;
#ifdef FIX_APPLIED
    if (dev)
        get_device(&dev->dev);
#endif
    if (dev)
        atomic_fetch_add(&dev->event_channels, 1);
    g_irq_table[irq] = info;
    return irq;
}

static void xen_irq_lateeoi(int irq)
{
    struct irq_info *info = g_irq_table[irq];
    if (info)
        atomic_store(&info->is_active, 0);
}

/* Models handle_irq_for_port() in drivers/xen/events/events_base.c:1674-1686 */
static void handle_irq_for_port(int irq)
{
    struct irq_info *info = g_irq_table[irq];
    struct xenbus_device *dev;

    if (!info)
        return;
    if (atomic_exchange(&info->is_active, 1))
        return;

    dev = (info->type == IRQT_EVTCHN) ? info->interdomain : NULL;
    if (dev)
        atomic_fetch_add(&dev->events, 1); /* UAF WRITE if dev was freed */
}

/* Models __unbind_from_irq() + delayed_free_irq() in events_base.c:983-999, 313-325 */
static void unbind_from_irqhandler(int irq)
{
    struct irq_info *info = g_irq_table[irq];
    assert(info != NULL);

    if (info->type == IRQT_EVTCHN && info->interdomain)
        atomic_fetch_sub(&info->interdomain->event_channels, 1); /* UAF WRITE if dev was freed */

    g_irq_table[irq] = NULL;
#ifdef FIX_APPLIED
    if (info->type == IRQT_EVTCHN && info->interdomain)
        put_device(&info->interdomain->dev);
#endif
    free(info);
}

struct xen_blkif;

struct xen_blkif_ring {
    struct xen_blkif *blkif;
    bool active;
    bool xenblkd_running;
    int irq;
    void *blk_ring;
    atomic_int inflight;
};

struct backend_info {
    struct xenbus_device *dev;
    struct xen_blkif *blkif;
    char *mode;
};

struct xen_blkif {
    struct backend_info *be;
    atomic_int refcnt;
    unsigned int nr_rings;
    struct xen_blkif_ring *rings;
};

static void xen_blkif_get(struct xen_blkif *blkif)
{
    atomic_fetch_add(&blkif->refcnt, 1);
}

static int xen_blkif_disconnect(struct xen_blkif *blkif)
{
    bool busy = false;
    for (unsigned int r = 0; r < blkif->nr_rings; r++) {
        struct xen_blkif_ring *ring = &blkif->rings[r];
        if (!ring->active)
            continue;
        ring->xenblkd_running = false;

        if (atomic_load(&ring->inflight) > 0) {
            busy = true;
            continue;
        }
        if (ring->irq) {
            unbind_from_irqhandler(ring->irq);
            ring->irq = 0;
        }
        if (ring->blk_ring) {
            /* xenbus_unmap_ring_vfree(blkif->be->dev, ring->blk_ring) */
            assert(blkif->be->dev->nodename != NULL); /* UAF READ if dev was freed */
            free(ring->blk_ring);
            ring->blk_ring = NULL;
        }
        ring->active = false;
    }
    if (busy)
        return -EBUSY;

    free(blkif->rings);
    blkif->rings = NULL;
    blkif->nr_rings = 0;
    return 0;
}

static void xen_blkif_free(struct xen_blkif *blkif)
{
    int rc = xen_blkif_disconnect(blkif);
    assert(rc == 0);
#ifdef FIX_APPLIED
    struct xenbus_device *xendev = blkif->be->dev;
#endif
    free(blkif->be->mode);
    free(blkif->be);
    free(blkif);
#ifdef FIX_APPLIED
    put_device(&xendev->dev);
#endif
}

static void xen_blkif_put(struct xen_blkif *blkif)
{
    if (atomic_fetch_sub(&blkif->refcnt, 1) == 1)
        xen_blkif_free(blkif);
}

static void xen_blkbk_remove(struct device *_dev)
{
    struct xenbus_device *dev = to_xenbus_device(_dev);
    struct backend_info *be = dev->dev.driver_data;
    dev->dev.driver_data = NULL;
    if (be && be->blkif) {
        (void)xen_blkif_disconnect(be->blkif); /* returns -EBUSY when inflight > 0 */
        xen_blkif_put(be->blkif);
    }
}

static bool xenbus_dev_is_online(struct xenbus_device *dev)
{
    return dev->online != 0;
}

static void frontend_changed(struct xenbus_device *dev, enum xenbus_state frontend_state)
{
    struct backend_info *be = dev->dev.driver_data;
    switch (frontend_state) {
    case XenbusStateClosed:
        xen_blkif_disconnect(be->blkif);
        dev->state = XenbusStateClosed;
        if (xenbus_dev_is_online(dev))
            break;
        /* fallthrough */
    case XenbusStateUnknown:
#ifdef FIX_APPLIED
        if (xenbus_dev_is_online(dev))
            break;
#endif
        device_unregister(&dev->dev);
        break;
    default:
        break;
    }
}

static struct xenbus_device *setup_connected_vbd(int online, struct xen_blkif_ring **out_ring)
{
    const char *nodename = "backend/vbd/68/51712";
    const char *type = "vbd";
    size_t extra = strlen(nodename) + 1 + strlen(type) + 1;
    struct xenbus_device *xendev = calloc(1, sizeof(*xendev) + extra);
    assert(xendev != NULL);

    char *p = (char *)(xendev + 1);
    strcpy(p, nodename);
    xendev->nodename = p;
    p += strlen(nodename) + 1;
    strcpy(p, type);
    xendev->devicetype = p;

    atomic_init(&xendev->dev.kref, 1);
    xendev->dev.release = xenbus_dev_release;
    xendev->dev.bus_remove = xen_blkbk_remove;
    xendev->state = XenbusStateConnected;
    xendev->online = online;

    struct backend_info *be = calloc(1, sizeof(*be));
    assert(be != NULL);
    be->dev = xendev;
#ifdef FIX_APPLIED
    get_device(&xendev->dev);
#endif
    be->mode = strdup("w");

    struct xen_blkif *blkif = calloc(1, sizeof(*blkif));
    assert(blkif != NULL);
    blkif->be = be;
    atomic_init(&blkif->refcnt, 1);
    blkif->nr_rings = 1;
    blkif->rings = calloc(1, sizeof(struct xen_blkif_ring));
    assert(blkif->rings != NULL);

    struct xen_blkif_ring *ring = &blkif->rings[0];
    ring->blkif = blkif;
    ring->active = true;
    ring->xenblkd_running = true;
    ring->blk_ring = calloc(1, 4096);
    ring->irq = bind_interdomain_evtchn_to_irq_lateeoi(xendev, 1);

    be->blkif = blkif;
    xendev->dev.driver_data = be;
    *out_ring = ring;
    return xendev;
}

int main(int argc, char **argv)
{
    bool test_irq_uaf = (argc > 1 && strcmp(argv[1], "irq") == 0);
    struct xen_blkif_ring *ring = NULL;
    struct xenbus_device *xendev = setup_connected_vbd(1, &ring);
    struct xen_blkif *blkif = ring->blkif;

    /* Step 1: In-flight BIO submitted; xen_blkif_schedule calls xen_irq_lateeoi */
    xen_blkif_get(blkif);
    atomic_fetch_add(&ring->inflight, 1);
    xen_irq_lateeoi(ring->irq);

    /* Step 2: Frontend transitions state to XenbusStateUnknown ("0" or XS_RM) */
    frontend_changed(xendev, XenbusStateUnknown);

    if (test_irq_uaf) {
        /* Step 3a: Incoming event channel notification while BIO is still in flight */
        handle_irq_for_port(1);
    }

    /* Step 3b: In-flight BIO completes (__end_block_io_op -> xen_blkif_put) */
    atomic_fetch_sub(&ring->inflight, 1);
    xen_blkif_put(blkif);

#ifdef FIX_APPLIED
    /* Also verify forced toolstack teardown (online=0) while BIO is in flight */
    xendev->online = 0;
    xen_blkif_get(blkif);
    atomic_fetch_add(&ring->inflight, 1);
    xen_irq_lateeoi(ring->irq);
    frontend_changed(xendev, XenbusStateUnknown);
    /* Device unregistered, but kref > 0 keeps xendev alive until IRQ unbind + blkif_free */
    handle_irq_for_port(1);
    atomic_fetch_sub(&ring->inflight, 1);
    xen_blkif_put(blkif);
    printf("PASS: FIX_APPLIED prevented all UAFs in both online=1 and online=0 paths.\n");
#endif
    return 0;
}
