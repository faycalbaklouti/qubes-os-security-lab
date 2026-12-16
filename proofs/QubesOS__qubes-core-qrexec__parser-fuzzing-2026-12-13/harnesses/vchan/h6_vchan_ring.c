/*
 * qrexec-fuzz H6: libxenvchan ring handling under a hostile peer.  Targets Xen
 * 4.19.6 tools/libs/vchan (io.c with Qubes patch 0602, init.c client path;
 * both byte-identical in Fedora's xen-libs 4.21.2 used inside qubes) and the
 * qubes-core-vchan-xen 4.2.8 wrapper io.c.  The peer chooses ring-ref,
 * event-channel and the whole shared vchan_interface page (ring orders,
 * indices, live/notify bytes, grant list), and through u21_peer_hook() it may
 * rewrite any shared index or flag on every single read by the local side.
 * Oracles: ASan on exact-size ring and caller buffers, return values within
 * the documented ranges, in-page rings inside the mapped page.
 */
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <stdarg.h>
#include <sys/eventfd.h>
#include <xenctrl.h>
#include <xenstore.h>
#include <xenevtchn.h>
#include <xengnttab.h>
#include "libvchan.h"
#include "libvchan_private.h"

#define PAGE 4096
#define EVENT_PORT 7

static const uint8_t *dp;
static size_t dn;

static uint8_t d8(uint8_t dflt)
{
    if (!dn)
        return dflt;
    dn--;
    return *dp++;
}

static uint16_t d16(uint16_t dflt)
{
    if (dn < 2) {
        dn = 0;
        return dflt;
    }
    uint16_t v = (uint16_t)(dp[0] | (dp[1] << 8));
    dp += 2;
    dn -= 2;
    return v;
}

static uint32_t d32(uint32_t dflt)
{
    if (dn < 4) {
        dn = 0;
        return dflt;
    }
    uint32_t v;
    memcpy(&v, dp, 4);
    dp += 4;
    dn -= 4;
    return v;
}

static void _Noreturn fail(const char *msg)
{
    fprintf(stderr, "U21 ORACLE FAILURE: %s\n", msg);
    abort();
}

#define NALLOC 16
static void *allocs[NALLOC];

static void *track(void *p)
{
    for (int i = 0; i < NALLOC; i++) {
        if (!allocs[i]) {
            allocs[i] = p;
            return p;
        }
    }
    fail("harness: allocation table full");
}

static void untrack_free(void *p, const char *who)
{
    for (int i = 0; i < NALLOC; i++) {
        if (allocs[i] && allocs[i] == p) {
            allocs[i] = NULL;
            free(p);
            return;
        }
    }
    fprintf(stderr, "U21: %s freed a pointer the mapping stubs never handed out\n", who);
    fail("unmap/unshare of an unknown address");
}

static void free_all_tracked(void)
{
    for (int i = 0; i < NALLOC; i++) {
        free(allocs[i]);
        allocs[i] = NULL;
    }
}

static int hook_active;
static int evfd = -1;
static uint8_t peer_page[PAGE];
static char ring_ref_str[16], evtchn_str[16];
static int fake_handle;

void u21_peer_hook(struct libxenvchan *c)
{
    if (!hook_active || !c->ring)
        return;
    uint8_t d = d8(0xff);
    if (d == 0xff) {
        if (c->is_server)
            c->ring->cli_live = 0;
        else
            c->ring->srv_live = 0;
        return;
    }
    switch (d & 7) {
    case 2: c->read.shr->prod = d32(0); break;
    case 3: c->read.shr->cons = d32(0); break;
    case 4: c->write.shr->prod = d32(0); break;
    case 5: c->write.shr->cons = d32(0); break;
    case 6: {
        uint8_t v = d8(0);
        c->ring->cli_live = v & 3;
        c->ring->srv_live = (v >> 2) & 3;
        c->ring->cli_notify = (v >> 4) & 3;
        c->ring->srv_notify = v >> 6;
        break;
    }
    case 7: {
        uint32_t k = d16(0);
        if (d & 8)
            c->read.shr->prod = c->read.shr->cons + k % ((1u << c->read.order) + 1);
        else
            c->write.shr->cons = c->write.shr->prod - k % ((1u << c->write.order) + 1);
        break;
    }
    default:
        break;
    }
}

xenevtchn_handle *xenevtchn_open(struct xentoollog_logger *logger, unsigned int flags)
{
    (void)logger; (void)flags;
    return (xenevtchn_handle *)&fake_handle;
}
int xenevtchn_close(xenevtchn_handle *xce) { (void)xce; return 0; }
int xenevtchn_fd(xenevtchn_handle *xce) { (void)xce; return evfd; }
int xenevtchn_notify(xenevtchn_handle *xce, evtchn_port_t port) { (void)xce; (void)port; return 0; }
xenevtchn_port_or_error_t xenevtchn_bind_interdomain(xenevtchn_handle *xce, uint32_t domid,
                                                     evtchn_port_t remote_port)
{
    (void)xce; (void)domid; (void)remote_port;
    return EVENT_PORT;
}
xenevtchn_port_or_error_t xenevtchn_bind_unbound_port(xenevtchn_handle *xce, uint32_t domid)
{
    (void)xce; (void)domid;
    return -1;
}
int xenevtchn_unbind(xenevtchn_handle *xce, evtchn_port_t port) { (void)xce; (void)port; return 0; }
xenevtchn_port_or_error_t xenevtchn_pending(xenevtchn_handle *xce)
{
    (void)xce;
    return d8(0xff) == 0xff ? -1 : EVENT_PORT;
}
int xenevtchn_unmask(xenevtchn_handle *xce, evtchn_port_t port) { (void)xce; (void)port; return 0; }

xengnttab_handle *xengnttab_open(struct xentoollog_logger *logger, unsigned open_flags)
{
    (void)logger; (void)open_flags;
    return (xengnttab_handle *)&fake_handle;
}
int xengnttab_close(xengnttab_handle *xgt) { (void)xgt; return 0; }
void *xengnttab_map_grant_ref_notify(xengnttab_handle *xgt, uint32_t domid, uint32_t ref, int prot,
                                     uint32_t notify_offset, evtchn_port_t notify_port)
{
    (void)xgt; (void)domid; (void)ref; (void)prot; (void)notify_offset; (void)notify_port;
    void *p = track(malloc(PAGE));
    memcpy(p, peer_page, PAGE);
    return p;
}
void *xengnttab_map_domain_grant_refs(xengnttab_handle *xgt, uint32_t count, uint32_t domid,
                                      uint32_t *refs, int prot)
{
    (void)xgt; (void)domid; (void)prot;
    if (count == 0 || count > 256)
        fail("grant map with a page count outside 1..256");
    volatile uint32_t sum = 0;
    for (uint32_t i = 0; i < count; i++)
        sum += refs[i];
    return track(calloc(count, PAGE));
}
int xengnttab_unmap(xengnttab_handle *xgt, void *start_address, uint32_t count)
{
    (void)xgt; (void)count;
    untrack_free(start_address, "xengnttab_unmap");
    return 0;
}

xengntshr_handle *xengntshr_open(struct xentoollog_logger *logger, unsigned open_flags)
{
    (void)logger; (void)open_flags;
    return NULL;
}
int xengntshr_close(xengntshr_handle *xgs) { (void)xgs; return 0; }
void *xengntshr_share_page_notify(xengntshr_handle *xgs, uint32_t domid, uint32_t *ref, int writable,
                                  uint32_t notify_offset, evtchn_port_t notify_port)
{
    (void)xgs; (void)domid; (void)ref; (void)writable; (void)notify_offset; (void)notify_port;
    return NULL;
}
void *xengntshr_share_pages(xengntshr_handle *xgs, uint32_t domid, int count, uint32_t *refs,
                            int writable)
{
    (void)xgs; (void)domid; (void)count; (void)refs; (void)writable;
    return NULL;
}
int xengntshr_unshare(xengntshr_handle *xgs, void *start_address, uint32_t count)
{
    (void)xgs; (void)count;
    untrack_free(start_address, "xengntshr_unshare");
    return 0;
}

struct xs_handle *xs_open(unsigned long flags)
{
    (void)flags;
    return (struct xs_handle *)&fake_handle;
}
void xs_close(struct xs_handle *xsh) { (void)xsh; }
void *xs_read(struct xs_handle *h, xs_transaction_t t, const char *path, unsigned int *len)
{
    (void)h; (void)t;
    const char *v = strstr(path, "ring-ref") ? ring_ref_str : strstr(path, "event-channel") ? evtchn_str : NULL;
    if (!v)
        return NULL;
    if (len)
        *len = (unsigned)strlen(v);
    return strdup(v);
}
bool xs_write(struct xs_handle *h, xs_transaction_t t, const char *path, const void *data, unsigned int len)
{
    (void)h; (void)t; (void)path; (void)data; (void)len;
    return false;
}
char *xs_get_domain_path(struct xs_handle *h, unsigned int domid) { (void)h; (void)domid; return NULL; }
bool xs_set_permissions(struct xs_handle *h, xs_transaction_t t, const char *path,
                        struct xs_permissions *perms, unsigned int num_perms)
{
    (void)h; (void)t; (void)path; (void)perms; (void)num_perms;
    return false;
}
bool xs_rm(struct xs_handle *h, xs_transaction_t t, const char *path)
{
    (void)h; (void)t; (void)path;
    return true;
}
char **xs_directory(struct xs_handle *h, xs_transaction_t t, const char *path, unsigned int *num)
{
    (void)h; (void)t; (void)path;
    *num = 0;
    return NULL;
}
xs_transaction_t xs_transaction_start(struct xs_handle *h) { (void)h; return XBT_NULL; }
bool xs_transaction_end(struct xs_handle *h, xs_transaction_t t, bool abort_)
{
    (void)h; (void)t; (void)abort_;
    return true;
}

int xc_interface_close(xc_interface *xch) { (void)xch; return 0; }
int xc_evtchn_status(xc_interface *xch, xc_evtchn_status_t *status)
{
    (void)xch;
    status->status = (d8(0) & 1) ? EVTCHNSTAT_interdomain : EVTCHNSTAT_unbound;
    return 0;
}
int xc_domain_getinfo(xc_interface *xch, uint32_t first_domid, unsigned int max_doms, xc_dominfo_t *info)
{
    (void)xch; (void)max_doms;
    memset(info, 0, sizeof(*info));
    info->domid = first_domid;
    info->dying = d8(0) & 1;
    return 1;
}

static void check_range(long r, long lo, long hi, const char *what)
{
    if (r < lo || r > hi) {
        fprintf(stderr, "U21: %s returned %ld, expected %ld..%ld\n", what, r, lo, hi);
        fail("return value outside the documented range");
    }
}

static void *relocate_inpage(struct libxenvchan *c, struct libxenvchan_ring *r)
{
    if (r->order >= 12)
        return NULL;
    uint8_t *page = (uint8_t *)c->ring;
    uint8_t *buf = r->buffer;
    size_t size = (size_t)1 << r->order;
    if (buf < page + 1024 || buf + size > page + PAGE)
        fail("in-page ring outside the shared page");
    void *copy = malloc(size);
    memcpy(copy, buf, size);
    r->buffer = copy;
    return copy;
}

static struct libxenvchan *make_server(void)
{
    static const uint8_t orders[][2] = {
        {10, 11}, {11, 10}, {12, 12}, {10, 12}, {12, 11}, {13, 14}, {16, 12}, {20, 10},
    };
    uint8_t sel = d8(0) % 8;
    struct libxenvchan *c = calloc(1, sizeof(*c));
    c->is_server = 1;
    c->server_persist = d8(0) & 1;
    c->blocking = 0;
    c->event = (xenevtchn_handle *)&fake_handle;
    c->event_port = EVENT_PORT;
    c->ring = track(malloc(PAGE));
    memcpy(c->ring, peer_page, PAGE);
    c->read.order = orders[sel][0];
    c->write.order = orders[sel][1];
    c->read.shr = &c->ring->left;
    c->write.shr = &c->ring->right;
    c->ring->left_order = c->read.order;
    c->ring->right_order = c->write.order;
    c->read.buffer = track(malloc((size_t)1 << c->read.order));
    c->write.buffer = track(malloc((size_t)1 << c->write.order));
    return c;
}

int LLVMFuzzerTestOneInput(const uint8_t *data, size_t size)
{
    if (size < 4)
        return 0;
    if (evfd < 0) {
        evfd = eventfd(1, EFD_NONBLOCK);
        if (evfd < 0)
            abort();
    }
    dp = data;
    dn = size;
    hook_active = 0;
    uint8_t mode = d8(0);
    memset(peer_page, 0, sizeof(peer_page));
    size_t plen = d16(0) % (PAGE + 1);
    if (plen > dn)
        plen = dn;
    memcpy(peer_page, dp, plen);
    dp += plen;
    dn -= plen;

    struct libxenvchan *c;
    void *inpage_rd = NULL, *inpage_wr = NULL;
    if (mode & 1) {
        uint8_t rl = d8(0) % 12, el = d8(0) % 12;
        memset(ring_ref_str, 0, sizeof(ring_ref_str));
        memset(evtchn_str, 0, sizeof(evtchn_str));
        for (uint8_t i = 0; i < rl; i++)
            ring_ref_str[i] = (char)d8('1');
        for (uint8_t i = 0; i < el; i++)
            evtchn_str[i] = (char)d8('7');
        c = libxenvchan_client_init(NULL, 5, "/local/domain/5/data/vchan/0/512");
        if (!c) {
            free_all_tracked();
            return 0;
        }
        if (c->read.order < 10 || c->read.order > 20 || c->write.order < 10 || c->write.order > 20)
            fail("client accepted a ring order outside 10..20");
        if (c->read.order == c->write.order && c->read.order < 12)
            fail("client accepted two in-page rings of the same order");
        inpage_rd = relocate_inpage(c, &c->read);
        inpage_wr = relocate_inpage(c, &c->write);
    } else {
        c = make_server();
    }

    libvchan_t *lv = calloc(1, sizeof(*lv));
    lv->xenvchan = c;
    lv->remote_domain = 5;
    lv->xc_handle = (xc_interface *)&fake_handle;
    hook_active = 1;

    for (int ops = 0; ops < 256 && dn; ops++) {
        uint8_t op = d8(0);
        size_t sz = d16(0);
        if (op & 0x80)
            sz |= (size_t)d8(0) << 16;
        sz %= (2u << 20) + 1;
        uint8_t *buf = malloc(sz ? sz : 1);
        long rdsz = 1L << c->read.order, wrsz = 1L << c->write.order;
        long r;
        switch (op % 13) {
        case 0: r = libxenvchan_read(c, buf, sz); check_range(r, -1, (long)sz, "libxenvchan_read"); break;
        case 1:
            r = libxenvchan_recv(c, buf, sz);
            if (r != -1 && r != 0 && r != (long)sz)
                fail("libxenvchan_recv returned a partial count");
            break;
        case 2: r = libxenvchan_write(c, buf, sz); check_range(r, -1, (long)sz, "libxenvchan_write"); break;
        case 3:
            r = libxenvchan_send(c, buf, sz);
            if (r != -1 && r != 0 && r != (long)sz)
                fail("libxenvchan_send returned a partial count");
            break;
        case 4: r = libxenvchan_data_ready(c); check_range(r, 0, rdsz, "libxenvchan_data_ready"); break;
        case 5: r = libxenvchan_buffer_space(c); check_range(r, 0, wrsz, "libxenvchan_buffer_space"); break;
        case 6: (void)libxenvchan_is_open(c); break;
        case 7: (void)libxenvchan_wait(c); break;
        case 8: c->blocking = (op >> 4) & 1; break;
        case 9: r = libvchan_read(lv, buf, sz); check_range(r, -1, (long)sz, "libvchan_read"); break;
        case 10: r = libvchan_write(lv, buf, sz); check_range(r, -1, (long)sz, "libvchan_write"); break;
        case 11:
            r = libvchan_recv(lv, buf, sz);
            if (r != -1 && r != 0 && r != (long)sz)
                fail("libvchan_recv returned a partial count");
            r = libvchan_send(lv, buf, sz);
            if (r != -1 && r != 0 && r != (long)sz)
                fail("libvchan_send returned a partial count");
            break;
        case 12:
            check_range(libvchan_is_open(lv), 0, 2, "libvchan_is_open");
            check_range(libvchan_data_ready(lv), 0, rdsz, "libvchan_data_ready");
            check_range(libvchan_buffer_space(lv), 0, wrsz, "libvchan_buffer_space");
            (void)libvchan_wait(lv);
            break;
        }
        free(buf);
    }
    hook_active = 0;
    libvchan_close(lv);
    free(inpage_rd);
    free(inpage_wr);
    free_all_tracked();
    return 0;
}
