#define _GNU_SOURCE
#include <stdint.h>
#include <stdbool.h>
#include <stdlib.h>
#include <string.h>
#include <errno.h>
#include <unistd.h>
#include <xenctrl.h>
#include <xenevtchn.h>
#include <xengnttab.h>
#include <xen/io/xs_wire.h>

/* Per-domid fake shared xenstore pages and domain liveness */
#define MAX_MOCK_DOMS 16
struct xenstore_domain_interface mock_rings[MAX_MOCK_DOMS];
bool mock_dom_alive[MAX_MOCK_DOMS];
bool mock_dom_dying[MAX_MOCK_DOMS];
bool mock_dom_shutdown[MAX_MOCK_DOMS];

void mock_reset_all(void) {
    memset(mock_rings, 0, sizeof(mock_rings));
    memset(mock_dom_alive, 0, sizeof(mock_dom_alive));
    memset(mock_dom_dying, 0, sizeof(mock_dom_dying));
    memset(mock_dom_shutdown, 0, sizeof(mock_dom_shutdown));
    mock_dom_alive[0] = true;
}

static int dummy_xc = 1;
static int dummy_xgt = 1;
static int dummy_xce = 1;

xc_interface *xc_interface_open(xentoollog_logger *logger, xentoollog_logger *dombuild_logger, unsigned open_flags) {
    (void)logger; (void)dombuild_logger; (void)open_flags;
    return (xc_interface *)&dummy_xc;
}
int xc_interface_close(xc_interface *xch) { (void)xch; return 0; }

int xc_domain_getinfo_single(xc_interface *xch, uint32_t domid, xc_domaininfo_t *info) {
    (void)xch;
    if (domid >= MAX_MOCK_DOMS || !mock_dom_alive[domid]) {
        errno = ESRCH;
        return -1;
    }
    if (info) {
        memset(info, 0, sizeof(*info));
        info->domain = domid;
        if (mock_dom_dying[domid]) info->flags |= XEN_DOMINF_dying;
        if (mock_dom_shutdown[domid]) info->flags |= XEN_DOMINF_shutdown;
    }
    return 0;
}

xengnttab_handle *xengnttab_open(xentoollog_logger *logger, unsigned open_flags) {
    (void)logger; (void)open_flags;
    return (xengnttab_handle *)&dummy_xgt;
}
int xengnttab_close(xengnttab_handle *xgt) { (void)xgt; return 0; }
int xengnttab_set_max_grants(xengnttab_handle *xgt, uint32_t count) { (void)xgt; (void)count; return 0; }
void *xengnttab_map_grant_ref(xengnttab_handle *xgt, uint32_t domid, uint32_t ref, int prot) {
    (void)xgt; (void)ref; (void)prot;
    if (domid >= MAX_MOCK_DOMS || !mock_dom_alive[domid]) return NULL;
    return &mock_rings[domid];
}
int xengnttab_unmap(xengnttab_handle *xgt, void *start_address, uint32_t count) {
    (void)xgt; (void)start_address; (void)count;
    return 0;
}

xenevtchn_handle *xenevtchn_open(xentoollog_logger *logger, unsigned open_flags) {
    (void)logger; (void)open_flags;
    return (xenevtchn_handle *)&dummy_xce;
}
xenevtchn_handle *xenevtchn_fdopen(xentoollog_logger *logger, int fd, unsigned open_flags) {
    (void)logger; (void)fd; (void)open_flags;
    return (xenevtchn_handle *)&dummy_xce;
}
int xenevtchn_close(xenevtchn_handle *xce) { (void)xce; return 0; }
int xenevtchn_fd(xenevtchn_handle *xce) { (void)xce; return -1; }
int xenevtchn_notify(xenevtchn_handle *xce, evtchn_port_t port) { (void)xce; (void)port; return 0; }
xenevtchn_port_or_error_t xenevtchn_bind_interdomain(xenevtchn_handle *xce, uint32_t domid, evtchn_port_t remote_port) {
    (void)xce; (void)domid;
    return (xenevtchn_port_or_error_t)(100 + domid * 10 + (remote_port & 7));
}
xenevtchn_port_or_error_t xenevtchn_bind_virq(xenevtchn_handle *xce, unsigned int virq) {
    (void)xce; (void)virq;
    return 1;
}
int xenevtchn_unbind(xenevtchn_handle *xce, evtchn_port_t port) { (void)xce; (void)port; return 0; }
xenevtchn_port_or_error_t xenevtchn_pending(xenevtchn_handle *xce) { (void)xce; return -1; }
int xenevtchn_unmask(xenevtchn_handle *xce, evtchn_port_t port) { (void)xce; (void)port; return 0; }

/* Override xenbus_map / unmap_xenbus / get_xenbus_evtchn from posix.c?
   We provide our own osdep stubs so we do not open /proc/xen or sockets! */
void *xenbus_map(void) { return &mock_rings[0]; }
void unmap_xenbus(void *interface) { (void)interface; }
evtchn_port_t get_xenbus_evtchn(void) { return 2; }
void early_init(bool live_update, bool dofork, const char *pidfile) { (void)live_update; (void)dofork; (void)pidfile; }
void late_init(bool live_update) { (void)live_update; }
void set_special_fds(void) {}
void handle_special_fds(void) {}
int get_socket_fd(void) { return -1; }
void set_socket_fd(int fd) { (void)fd; }
const char *xenstore_rundir(void) { return "/tmp"; }
void finish_daemonize(void) {}
struct connection *add_socket_connection(int fd) { (void)fd; return NULL; }
