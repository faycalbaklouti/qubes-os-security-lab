#define _GNU_SOURCE
#include <stdio.h>
#include <stdlib.h>
#include <stdint.h>
#include <string.h>
#include <stdbool.h>
#include <errno.h>
#include <libxenvchan.h>

/* Mock controls */
static int mock_fail_evtchn_open = 0;
static int mock_fail_gntshr_share = 0;
static int mock_unshare_calls = 0;
static void *mock_unshare_ptrs[16];
static int mock_xs_rm_calls = 0;
static const char *mock_xs_rm_ptr = NULL;
static struct vchan_interface mock_ring_page;

static int dummy_gntshr = 1, dummy_gnttab = 1, dummy_evt = 1, dummy_xs = 1;

xengntshr_handle *xengntshr_open(struct xentoollog_logger *l, unsigned f) { (void)l; (void)f; return (xengntshr_handle *)&dummy_gntshr; }
int xengntshr_close(xengntshr_handle *h) { (void)h; return 0; }
void *xengntshr_share_page_notify(xengntshr_handle *h, uint32_t d, uint32_t *ref, int w, uint32_t off, uint32_t ep) {
    (void)h; (void)d; (void)w; (void)off; (void)ep;
    if (mock_fail_gntshr_share) return NULL;
    *ref = 77;
    memset(&mock_ring_page, 0, sizeof(mock_ring_page));
    return &mock_ring_page;
}
void *xengntshr_share_pages(xengntshr_handle *h, uint32_t d, int c, uint32_t *refs, int w) {
    (void)h; (void)d; (void)c; (void)refs; (void)w;
    return NULL;
}
int xengntshr_unshare(xengntshr_handle *h, void *start_address, uint32_t count) {
    (void)h;
    fprintf(stderr, "  [MOCK] xengntshr_unshare(ptr=%p, pages=%u)\n", start_address, count);
    if (mock_unshare_calls < 16) mock_unshare_ptrs[mock_unshare_calls++] = start_address;
    return 0;
}

xengnttab_handle *xengnttab_open(struct xentoollog_logger *l, unsigned f) { (void)l; (void)f; return (xengnttab_handle *)&dummy_gnttab; }
int xengnttab_close(xengnttab_handle *h) { (void)h; return 0; }
void *xengnttab_map_grant_ref_notify(xengnttab_handle *h, uint32_t d, uint32_t ref, int prot, uint32_t off, uint32_t ep) {
    (void)h; (void)d; (void)ref; (void)prot; (void)off; (void)ep;
    memset(&mock_ring_page, 0, sizeof(mock_ring_page));
    mock_ring_page.left_order = 10;
    mock_ring_page.right_order = 11;
    mock_ring_page.srv_live = 1;
    return &mock_ring_page;
}
void *xengnttab_map_domain_grant_refs(xengnttab_handle *h, uint32_t c, uint32_t d, uint32_t *refs, int prot) {
    (void)h; (void)c; (void)d; (void)refs; (void)prot; return NULL;
}
int xengnttab_unmap(xengnttab_handle *h, void *addr, uint32_t c) { (void)h; (void)addr; (void)c; return 0; }

xenevtchn_handle *xenevtchn_open(struct xentoollog_logger *l, unsigned f) {
    (void)l; (void)f;
    if (mock_fail_evtchn_open) return NULL;
    return (xenevtchn_handle *)&dummy_evt;
}
int xenevtchn_close(xenevtchn_handle *h) { (void)h; return 0; }
xenevtchn_port_or_error_t xenevtchn_bind_unbound_port(xenevtchn_handle *h, uint32_t d) { (void)h; (void)d; return 5; }
xenevtchn_port_or_error_t xenevtchn_bind_interdomain(xenevtchn_handle *h, uint32_t d, evtchn_port_t p) { (void)h; (void)d; (void)p; return 6; }
int xenevtchn_unbind(xenevtchn_handle *h, evtchn_port_t p) { (void)h; (void)p; return 0; }
int xenevtchn_unmask(xenevtchn_handle *h, evtchn_port_t p) { (void)h; (void)p; return 0; }
int xenevtchn_notify(xenevtchn_handle *h, evtchn_port_t p) { (void)h; (void)p; return 0; }
xenevtchn_port_or_error_t xenevtchn_pending(xenevtchn_handle *h) { (void)h; return -1; }
int xenevtchn_fd(xenevtchn_handle *h) { (void)h; return 99; }

struct xs_handle;
typedef uint32_t xs_transaction_t;
struct xs_permissions { unsigned int id; int perms; };
struct xs_handle *xs_open(unsigned long f) { (void)f; return (struct xs_handle *)&dummy_xs; }
void xs_close(struct xs_handle *h) { (void)h; }
void *xs_read(struct xs_handle *h, xs_transaction_t t, const char *path, unsigned int *len) {
    (void)h; (void)t;
    if (len) *len = 2;
    if (strstr(path, "ring-ref")) return strdup("10");
    if (strstr(path, "event-channel")) return strdup("5");
    return strdup("0");
}
bool xs_rm(struct xs_handle *h, xs_transaction_t t, const char *path) {
    (void)h; (void)t;
    mock_xs_rm_calls++;
    mock_xs_rm_ptr = path;
    fprintf(stderr, "  [MOCK] xs_rm(path=%p)\n", (const void *)path);
    return true;
}
xs_transaction_t xs_transaction_start(struct xs_handle *h) { (void)h; return 1; }
bool xs_transaction_end(struct xs_handle *h, xs_transaction_t t, bool abort) { (void)h; (void)t; (void)abort; return true; }
bool xs_write(struct xs_handle *h, xs_transaction_t t, const char *p, const void *d, unsigned int l) { (void)h; (void)t; (void)p; (void)d; (void)l; return true; }
bool xs_set_permissions(struct xs_handle *h, xs_transaction_t t, const char *p, struct xs_permissions *perms, unsigned int n) { (void)h; (void)t; (void)p; (void)perms; (void)n; return true; }

int main(int argc, char **argv) {
    int mode = (argc > 1) ? atoi(argv[1]) : 1;
    if (mode == 1) {
        fprintf(stderr, "[M2-03 mode 1] libxenvchan_server_init(65536, 65536) with init_evt_srv failure\n");
        mock_fail_evtchn_open = 1;
        struct libxenvchan *c = libxenvchan_server_init(NULL, 2, "/local/domain/0/test", 65536, 65536);
        fprintf(stderr, "  returned %p\n", (void *)c);
    } else if (mode == 2) {
        fprintf(stderr, "[M2-03 mode 2] libxenvchan_server_init(0, 0) with init_gnt_srv failure\n");
        mock_fail_gntshr_share = 1;
        struct libxenvchan *c = libxenvchan_server_init(NULL, 2, "/local/domain/0/test", 0, 0);
        fprintf(stderr, "  returned %p\n", (void *)c);
    } else if (mode == 3) {
        fprintf(stderr, "[M2-03 mode 3] libxenvchan_client_init() checking uninitialized ctrl->blocking\n");
        struct libxenvchan *c = libxenvchan_client_init(NULL, 2, "/local/domain/2/qmp");
        fprintf(stderr, "  ctrl=%p, ctrl->blocking=%u (ASAN malloc fill is 0xbe -> bitfield is 1!)\n",
                (void *)c, (unsigned)c->blocking);
        /* Verify libxenvchan_write takes blocking path (calls libxenvchan_wait -> xenevtchn_pending -> returns -1!) when ring is full */
        mock_ring_page.left.prod = 1024;
        mock_ring_page.left.cons = 0;
        int wret = libxenvchan_write(c, "A", 1);
        fprintf(stderr, "  libxenvchan_write on full ring returned %d (0=nonblocking, -1=entered blocking wait!)\n", wret);
        libxenvchan_close(c);
    }
    return 0;
}
