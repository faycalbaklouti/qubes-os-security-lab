/* Mocks for the Xen libraries used by C xenstored (xen.git staging). */
#define _GNU_SOURCE
#include <errno.h>
#include <stdbool.h>
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <xenevtchn.h>
#include <xengnttab.h>
#include <xenmanage.h>
#include <xen/io/xs_wire.h>

#define MAX_MOCK_DOMS 16
struct xenstore_domain_interface mock_rings[MAX_MOCK_DOMS];
bool mock_dom_alive[MAX_MOCK_DOMS];
bool mock_dom_dying[MAX_MOCK_DOMS];
static int poll_done;

void mock_reset_all(void)
{
	memset(mock_rings, 0, sizeof(mock_rings));
	memset(mock_dom_alive, 0, sizeof(mock_dom_alive));
	memset(mock_dom_dying, 0, sizeof(mock_dom_dying));
	mock_dom_alive[0] = true;
	poll_done = 0;
}

static int dummy;

xenmanage_handle *xenmanage_open(struct xentoollog_logger *l, unsigned int f)
{ (void)l; (void)f; return (xenmanage_handle *)&dummy; }
int xenmanage_close(xenmanage_handle *h) { (void)h; return 0; }

int xenmanage_get_domain_info(xenmanage_handle *h, unsigned int domid,
			      unsigned int *state, unsigned int *caps,
			      uint64_t *unique_id)
{
	(void)h;
	if (domid >= MAX_MOCK_DOMS || !mock_dom_alive[domid]) {
		errno = ENOENT;
		return -1;
	}
	if (state) {
		*state = XENMANAGE_GETDOMSTATE_STATE_EXIST;
		if (mock_dom_dying[domid])
			*state |= XENMANAGE_GETDOMSTATE_STATE_DYING |
				  XENMANAGE_GETDOMSTATE_STATE_SHUTDOWN;
	}
	if (caps)
		*caps = domid ? 0 : (XENMANAGE_GETDOMSTATE_CAP_CONTROL |
				     XENMANAGE_GETDOMSTATE_CAP_XENSTORE);
	if (unique_id)
		*unique_id = 1000 + domid;
	return 0;
}

int xenmanage_poll_changed_domain(xenmanage_handle *h, unsigned int *domid,
				  unsigned int *state, unsigned int *caps,
				  uint64_t *unique_id)
{
	if (poll_done) {
		errno = ENOENT;
		return -1;
	}
	poll_done = 1;
	*domid = 0;
	return xenmanage_get_domain_info(h, 0, state, caps, unique_id);
}

xengnttab_handle *xengnttab_open(struct xentoollog_logger *l, unsigned f)
{ (void)l; (void)f; return (xengnttab_handle *)&dummy; }
int xengnttab_close(xengnttab_handle *x) { (void)x; return 0; }
int xengnttab_set_max_grants(xengnttab_handle *x, uint32_t c)
{ (void)x; (void)c; return 0; }
void *xengnttab_map_grant_ref(xengnttab_handle *x, uint32_t domid,
			      uint32_t ref, int prot)
{
	(void)x; (void)ref; (void)prot;
	if (domid >= MAX_MOCK_DOMS || !mock_dom_alive[domid])
		return NULL;
	return &mock_rings[domid];
}
int xengnttab_unmap(xengnttab_handle *x, void *a, uint32_t c)
{ (void)x; (void)a; (void)c; return 0; }

xenevtchn_handle *xenevtchn_open(struct xentoollog_logger *l, unsigned f)
{ (void)l; (void)f; return (xenevtchn_handle *)&dummy; }
xenevtchn_handle *xenevtchn_fdopen(struct xentoollog_logger *l, int fd, unsigned f)
{ (void)l; (void)fd; (void)f; return (xenevtchn_handle *)&dummy; }
int xenevtchn_close(xenevtchn_handle *x) { (void)x; return 0; }
int xenevtchn_fd(xenevtchn_handle *x) { (void)x; return 3; }
int xenevtchn_notify(xenevtchn_handle *x, evtchn_port_t p)
{ (void)x; (void)p; return 0; }
xenevtchn_port_or_error_t xenevtchn_bind_interdomain(xenevtchn_handle *x,
						     uint32_t domid,
						     evtchn_port_t p)
{ (void)x; return 100 + domid * 10 + (p & 7); }
xenevtchn_port_or_error_t xenevtchn_bind_virq(xenevtchn_handle *x,
					      unsigned int v)
{ (void)x; (void)v; return 1; }
int xenevtchn_unbind(xenevtchn_handle *x, evtchn_port_t p)
{ (void)x; (void)p; return 0; }
xenevtchn_port_or_error_t xenevtchn_pending(xenevtchn_handle *x)
{ (void)x; return -1; }
int xenevtchn_unmask(xenevtchn_handle *x, evtchn_port_t p)
{ (void)x; (void)p; return 0; }

/* posix.c / lu_daemon.c replacements */
struct connection;
void *xenbus_map(void) { return &mock_rings[0]; }
void unmap_xenbus(void *i) { (void)i; }
evtchn_port_t get_domain_evtchn(unsigned int domid) { return 2 + domid; }
void early_init(bool lu, bool f, const char *p) { (void)lu; (void)f; (void)p; }
void late_init(bool lu) { (void)lu; }
void set_special_fds(void) {}
void handle_special_fds(void) {}
int get_socket_fd(void) { return -1; }
void set_socket_fd(int fd) { (void)fd; }
const char *xenstore_rundir(void) { return "/tmp"; }
void finish_daemonize(void) {}
struct connection *add_socket_connection(int fd) { (void)fd; return NULL; }
xenevtchn_handle *evtchn_fdopen(int fd) { (void)fd; return (xenevtchn_handle *)&dummy; }
int evtchn_rebind(int port) { return port; }
const char *lu_arch(const void *ctx, struct connection *conn, const char **vec,
		    int num)
{ (void)ctx; (void)conn; (void)vec; (void)num; return "unsupported"; }
char *lu_exec(const void *ctx, int argc, char **argv)
{ (void)ctx; (void)argc; (void)argv; return "unsupported"; }
void lu_get_dump_state(void *s) { (void)s; }
void lu_close_dump_state(void *s) { (void)s; }
FILE *lu_dump_open(const void *ctx) { (void)ctx; return NULL; }
void lu_dump_close(FILE *fp) { (void)fp; }
