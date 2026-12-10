/*
 * Harness for hw/usb/xen-usb.c (pvUSB "qusb" legacy backend).
 *
 * Links the real, ASan/UBSan-instrumented hw_usb_xen-usb.c.o object from a
 * QEMU master build tree.  Only the Xen grant-table / event-channel /
 * xenstore glue and the USB core are replaced by small fakes, so that the
 * backend's own request parsing runs unmodified.  The harness plays the
 * role of a pvUSB frontend: it fills the shared URB ring with requests and
 * kicks the backend through XenDevOps->event, exactly like an event-channel
 * notification would.
 *
 * SPDX-License-Identifier: CC0-1.0
 */
#include "qemu/osdep.h"
#include "qemu/module.h"
#include "qemu/memalign.h"
#include "qemu/config-file.h"
#include "qemu/main-loop.h"
#include "qemu/option.h"
#include "hw/usb/usb.h"
#include "hw/xen/xen-legacy-backend.h"
#include "monitor/qdev.h"
#include "qapi/error.h"
#include "hw/xen/interface/io/usbif.h"

#define URB_REF  10
#define CONN_REF 11
#define NUM_PORTS 8

/* ---- fakes for the Xen legacy backend glue ---------------------------- */

static const struct XenDevOps *qusb_ops;
static void *urb_page, *conn_page;
static int notifies;

int xen_be_register(const char *type, const struct XenDevOps *ops)
{
    if (!strcmp(type, "qusb")) {
        qusb_ops = ops;
    }
    return 0;
}

void xen_pv_printf(struct XenLegacyDevice *xendev, int msg_level,
                   const char *fmt, ...)
{
    va_list ap;

    if (msg_level > 1) {
        return;
    }
    va_start(ap, fmt);
    fprintf(stderr, "  [xen-usb backend] ");
    vfprintf(stderr, fmt, ap);
    va_end(ap);
}

void xen_be_set_max_grant_refs(struct XenLegacyDevice *xendev,
                               unsigned int nr_refs)
{
}

void *xen_be_map_grant_refs(struct XenLegacyDevice *xendev, uint32_t *refs,
                            unsigned int nr_refs, int prot)
{
    if (nr_refs == 1 && refs[0] == URB_REF) {
        return urb_page;
    }
    if (nr_refs == 1 && refs[0] == CONN_REF) {
        return conn_page;
    }
    return g_malloc0((size_t)nr_refs * XEN_PAGE_SIZE);
}

void xen_be_unmap_grant_refs(struct XenLegacyDevice *xendev, void *ptr,
                             uint32_t *refs, unsigned int nr_refs)
{
    if (ptr != urb_page && ptr != conn_page) {
        g_free(ptr);
    }
}

int xen_be_bind_evtchn(struct XenLegacyDevice *xendev)
{
    xendev->local_port = 1;
    return 0;
}

void xen_pv_unbind_evtchn(struct XenLegacyDevice *xendev)
{
}

int xen_pv_send_notify(struct XenLegacyDevice *xendev)
{
    notifies++;
    return 0;
}

int xenstore_read_be_int(struct XenLegacyDevice *xendev, const char *node,
                         int *ival)
{
    if (!strcmp(node, "num-ports")) {
        *ival = NUM_PORTS;
        return 0;
    }
    if (!strcmp(node, "usb-ver")) {
        *ival = USB_VER_USB20;
        return 0;
    }
    return -1;
}

int xenstore_read_fe_int(struct XenLegacyDevice *xendev, const char *node,
                         int *ival)
{
    if (!strcmp(node, "urb-ring-ref")) {
        *ival = URB_REF;
    } else if (!strcmp(node, "conn-ring-ref")) {
        *ival = CONN_REF;
    } else if (!strcmp(node, "event-channel")) {
        *ival = 5;
    } else {
        return -1;
    }
    return 0;
}

/* Toolstack assigns host device "1-1" to virtual port 1; others empty. */
char *xenstore_read_be_str(struct XenLegacyDevice *xendev, const char *node)
{
    return g_strdup(!strcmp(node, "port/1") ? "1-1" : "");
}

/* ---- fakes for QOM / qdev / USB core ----------------------------------- */

static QemuOptsList device_opts = {
    .name = "device",
    .implied_opt_name = "driver",
    .head = QTAILQ_HEAD_INITIALIZER(device_opts.head),
    .desc = { { } },
};

QemuOptsList *qemu_find_opts(const char *group)
{
    return &device_opts;
}

Object *object_dynamic_cast_assert(Object *obj, const char *typename,
                                   const char *file, int line,
                                   const char *func)
{
    return obj;
}

/* Only referenced by util/qemu-print.c from libqemuutil.a. */
Object *object_dynamic_cast(Object *obj, const char *typename)
{
    return NULL;
}

void object_unparent(Object *obj)
{
}

static USBDevice *host_dev;
static int packets_to_device;

DeviceState *qdev_device_add(QemuOpts *opts, Error **errp)
{
    host_dev = g_new0(USBDevice, 1);
    host_dev->speed = USB_SPEED_HIGH;
    return DEVICE(host_dev);
}

void usb_device_reset(USBDevice *dev)
{
}

void usb_bus_new(USBBus *bus, size_t bus_size, USBBusOps *ops,
                 DeviceState *host)
{
}

void usb_bus_release(USBBus *bus)
{
}

void usb_register_port(USBBus *bus, USBPort *port, void *opaque, int index,
                       USBPortOps *ops, int speedmask)
{
    port->opaque = opaque;
    port->index = index;
    port->ops = ops;
    port->speedmask = speedmask;
}

void usb_unregister_port(USBBus *bus, USBPort *port)
{
}

USBEndpoint *usb_ep_get(USBDevice *dev, int pid, int ep)
{
    return &dev->ep_ctl;
}

void usb_packet_setup(USBPacket *p, int pid, USBEndpoint *ep,
                      unsigned int stream, uint64_t id, bool short_not_ok,
                      bool int_req)
{
    p->pid = pid;
    p->ep = ep;
    p->id = id;
    p->status = USB_RET_SUCCESS;
    p->actual_length = 0;
    p->state = USB_PACKET_SETUP;
}

void usb_handle_packet(USBDevice *dev, USBPacket *p)
{
    packets_to_device++;
    if (dev != host_dev) {
        fprintf(stderr, "  !! usb_handle_packet() called with dev=%p, which"
                " is not the attached device %p\n", (void *)dev,
                (void *)host_dev);
    }
    p->status = USB_RET_SUCCESS;
    p->state = USB_PACKET_COMPLETE;
}

void usb_cancel_packet(USBPacket *p)
{
    p->state = USB_PACKET_CANCELED;
}

/* ---- fake bottom half: run synchronously from the test loop ------------ */

struct QEMUBH {
    QEMUBHFunc *cb;
    void *opaque;
    bool pending;
};

static QEMUBH *qusb_bh;

QEMUBH *qemu_bh_new_full(QEMUBHFunc *cb, void *opaque, const char *name,
                         MemReentrancyGuard *reentrancy_guard)
{
    qusb_bh = g_new0(QEMUBH, 1);
    qusb_bh->cb = cb;
    qusb_bh->opaque = opaque;
    return qusb_bh;
}

void qemu_bh_schedule(QEMUBH *bh)
{
    if (bh != qusb_bh) {
        fprintf(stderr, "  !! qemu_bh_schedule() called with bh=%p, not the"
                " backend's bottom half %p (usbif->bh was overwritten)\n",
                (void *)bh, (void *)qusb_bh);
        exit(3);
    }
    bh->pending = true;
}

void qemu_bh_delete(QEMUBH *bh)
{
    g_free(bh);
}

static void run_bh(void)
{
    int n = 0;

    while (qusb_bh->pending && n++ < 16) {
        qusb_bh->pending = false;
        qusb_bh->cb(qusb_bh->opaque);
    }
}

/* ---- frontend side ------------------------------------------------------ */

static struct usbif_urb_front_ring urb_front;
static struct usbif_conn_front_ring conn_front;
static struct XenLegacyDevice *xendev;

static uint32_t mkpipe(unsigned port, unsigned dev, bool unlink)
{
    uint32_t pipe = (port & USBIF_PIPE_PORT_MASK) |
                    ((dev & USBIF_PIPE_DEV_MASK) << USBIF_PIPE_DEV_SHIFT) |
                    (USBIF_PIPE_TYPE_CTRL << USBIF_PIPE_TYPE_SHIFT);
    if (unlink) {
        pipe |= USBIF_PIPE_UNLINK;
    }
    return pipe;
}

static int submit(uint16_t id, uint32_t pipe, uint8_t bRequest,
                  uint16_t wValue, uint16_t unlink_id)
{
    struct usbif_urb_request *req;
    struct usbif_urb_response *rsp;
    RING_IDX i;
    int status = INT_MIN;

    req = RING_GET_REQUEST(&urb_front, urb_front.req_prod_pvt);
    memset(req, 0, sizeof(*req));
    req->id = id;
    req->pipe = pipe;
    if (pipe & USBIF_PIPE_UNLINK) {
        req->u.unlink.unlink_id = unlink_id;
    } else {
        req->u.ctrl[0] = 0x00;                  /* bRequestType */
        req->u.ctrl[1] = bRequest;
        req->u.ctrl[2] = wValue & 0xff;
        req->u.ctrl[3] = wValue >> 8;
    }
    urb_front.req_prod_pvt++;
    RING_PUSH_REQUESTS(&urb_front);

    qusb_ops->event(xendev);                    /* event-channel kick */
    run_bh();

    for (i = urb_front.rsp_cons; i != urb_front.sring->rsp_prod; i++) {
        rsp = RING_GET_RESPONSE(&urb_front, i);
        if (rsp->id == id) {
            status = rsp->status;
        }
    }
    urb_front.rsp_cons = urb_front.sring->rsp_prod;
    return status;
}

static void setup_backend(void)
{
    struct usbif_urb_sring *us;
    struct usbif_conn_sring *cs;

    module_call_init(MODULE_INIT_XEN_BACKEND);
    if (!qusb_ops) {
        fprintf(stderr, "qusb backend did not register\n");
        exit(2);
    }

    urb_page = qemu_memalign(XEN_PAGE_SIZE, XEN_PAGE_SIZE);
    conn_page = qemu_memalign(XEN_PAGE_SIZE, XEN_PAGE_SIZE);
    us = urb_page;
    cs = conn_page;
    SHARED_RING_INIT(us);
    SHARED_RING_INIT(cs);
    FRONT_RING_INIT(&urb_front, us, XEN_PAGE_SIZE);
    FRONT_RING_INIT(&conn_front, cs, XEN_PAGE_SIZE);

    /* Same allocation as xen_be_get_xendev() in xen-legacy-backend.c. */
    xendev = g_malloc0(qusb_ops->size);
    xendev->type = "qusb";
    xendev->dom = 1;
    xendev->dev = 0;
    xendev->ops = qusb_ops;
    DEVICE(xendev)->id = g_strdup("qusb0");

    qusb_ops->alloc(xendev);
    if (qusb_ops->init(xendev) || qusb_ops->initialise(xendev)) {
        fprintf(stderr, "backend init/connect failed\n");
        exit(2);
    }
    run_bh();
    printf("backend connected: struct usbback_info is %zu bytes, "
           "host device attached on port 1\n", qusb_ops->size);
}

static const char *errname(int st)
{
    switch (st) {
    case 0: return "OK (0)";
    case -ENODEV: return "-ENODEV";
    case -EINVAL: return "-EINVAL";
    case INT_MIN: return "no response";
    default: return "other";
    }
}

int main(int argc, char **argv)
{
    const char *which = argc > 1 ? argv[1] : "all";
    int st;

    setvbuf(stdout, NULL, _IONBF, 0);
    setup_backend();

    /* Normal enumeration: address the device on port 1 as address 5. */
    st = submit(1, mkpipe(1, 0, false), USB_REQ_SET_ADDRESS, 5, 0);
    printf("[baseline] port 1, dev 0, SET_ADDRESS wValue=5      -> %s\n",
           errname(st));

    if (!strcmp(which, "port0") || !strcmp(which, "all")) {
        int before = packets_to_device;

        st = submit(2, mkpipe(0, 0, false), USB_REQ_GET_DESCRIPTOR, 0x100, 0);
        printf("[port0]    port 0, dev 0, GET_DESCRIPTOR           -> %s,"
               " packets passed to a USB device: %d\n", errname(st),
               packets_to_device - before);
        st = submit(3, mkpipe(0, 0, true), 0, 0, 77);
        printf("[port0]    port 0, dev 0, UNLINK id 77             -> %s\n",
               errname(st));
    }

    if (!strcmp(which, "addr0") || !strcmp(which, "all")) {
        /* devnum 0 path: (re)address the device with a 16-bit wValue. */
        st = submit(4, mkpipe(1, 5, false), USB_REQ_SET_ADDRESS, 0, 0);
        printf("[addr]     port 1, dev 5, SET_ADDRESS wValue=0      -> %s"
               " (device back to address 0)\n", errname(st));
        st = submit(5, mkpipe(1, 0, false), USB_REQ_SET_ADDRESS, 0x8000, 0);
        printf("[addr]     port 1, dev 0, SET_ADDRESS wValue=0x8000 -> %s\n",
               errname(st));
    }

    if (!strcmp(which, "ctrl")) {
        /* Ordinary control transfer to the addressed device. */
        st = submit(10, mkpipe(1, 5, false), USB_REQ_GET_STATUS, 0, 0);
        printf("[ctrl]     port 1, dev 5, GET_STATUS               -> %s\n",
               errname(st));
    }

    if (!strcmp(which, "addr128")) {
        /* Smallest out-of-range address: first slot after addr_table[]. */
        st = submit(8, mkpipe(1, 0, false), USB_REQ_SET_ADDRESS, 128, 0);
        printf("[addr]     port 1, dev 0, SET_ADDRESS wValue=128    -> %s\n",
               errname(st));
        /* Next event-channel kick schedules usbif->bh. */
        qusb_ops->event(xendev);
        run_bh();
        printf("[addr]     next event-channel kick                  -> bottom"
               " half intact\n");
    }

    if (!strcmp(which, "addrN") || !strcmp(which, "all")) {
        /* addressed-device path: device currently at address 5. */
        submit(6, mkpipe(1, 0, false), USB_REQ_SET_ADDRESS, 5, 0);
        st = submit(7, mkpipe(1, 5, false), USB_REQ_SET_ADDRESS, 300, 0);
        printf("[addr]     port 1, dev 5, SET_ADDRESS wValue=300    -> %s\n",
               errname(st));
    }

    qusb_ops->free(xendev);
    printf("done\n");
    return 0;
}
