/*
 * Checks how libvchan reads the peer state from the shared ring page.
 *
 * The test includes the real vchan/io.c and replaces only the Xen libraries
 * below it with small stand-ins: a ring page that the test fills in like a
 * peer would, an event channel whose state can be set, and a xenstore watch
 * that is a pipe.
 *
 * Xen gives the "live" fields these meanings: 0 closed, 1 open, and 2 only in
 * the server's "cli_live", meaning that no client has connected yet. A client
 * that finds 2 in "srv_live" is looking at a value that its peer wrote, so it
 * must not take it for "still waiting".
 */
#include <stdbool.h>
#include <stdio.h>
#include <sys/epoll.h>

#include VCHAN_IO_SOURCE

static int failures;
static uint32_t evtchn_state = EVTCHNSTAT_interdomain;
static int xs_pipe[2];
static int evt_pipe[2];

#define CHECK(cond, what) do {                                          \
    int ok_ = !!(cond);                                                 \
    printf("%s: %s\n", ok_ ? "ok" : "FAIL", what);                      \
    if (!ok_)                                                           \
        failures++;                                                     \
} while (0)

/* stand-ins for libxenctrl */
#ifdef HAVE_XC_DOMAIN_GETINFO_SINGLE
int xc_domain_getinfo_single(xc_interface *xch, uint32_t domid,
        xc_domaininfo_t *info) {
    (void)xch; (void)domid;
    memset(info, 0, sizeof(*info));
    return 0;
}
#else
int xc_domain_getinfo(xc_interface *xch, uint32_t first_domid,
        unsigned int max_doms, xc_dominfo_t *info) {
    (void)xch; (void)max_doms;
    memset(info, 0, sizeof(*info));
    info->domid = first_domid;
    return 1;
}
#endif

int xc_evtchn_status(xc_interface *xch, xc_evtchn_status_t *status) {
    (void)xch;
    status->status = evtchn_state;
    return 0;
}

int xc_interface_close(xc_interface *xch) { (void)xch; return 0; }

/* stand-ins for libxenstore */
bool xs_watch(struct xs_handle *h, const char *path, const char *token) {
    (void)h; (void)path; (void)token;
    return true;
}
char **xs_check_watch(struct xs_handle *h) { (void)h; return NULL; }
int xs_fileno(struct xs_handle *h) { (void)h; return xs_pipe[0]; }
struct xs_handle *xs_open(unsigned long flags) { (void)flags; return NULL; }
void xs_close(struct xs_handle *h) { (void)h; }
bool xs_rm(struct xs_handle *h, xs_transaction_t t, const char *path) {
    (void)h; (void)t; (void)path;
    return true;
}
xs_transaction_t xs_transaction_start(struct xs_handle *h) {
    (void)h;
    return XBT_NULL;
}
bool xs_transaction_end(struct xs_handle *h, xs_transaction_t t, bool abort) {
    (void)h; (void)t; (void)abort;
    return true;
}
char **xs_directory(struct xs_handle *h, xs_transaction_t t, const char *path,
        unsigned int *num) {
    (void)h; (void)t; (void)path; (void)num;
    return NULL;
}

/* stand-ins for libxenvchan, with the ring semantics of the real one */
int libxenvchan_is_open(struct libxenvchan *ctrl) {
    return ctrl->is_server ? ctrl->ring->cli_live : ctrl->ring->srv_live;
}
int libxenvchan_fd_for_select(struct libxenvchan *ctrl) {
    (void)ctrl;
    return evt_pipe[0];
}
int libxenvchan_buffer_space(struct libxenvchan *ctrl) { (void)ctrl; return 0; }
int libxenvchan_data_ready(struct libxenvchan *ctrl) { (void)ctrl; return 0; }
int libxenvchan_read(struct libxenvchan *c, void *d, size_t s) {
    (void)c; (void)d; (void)s;
    return -1;
}
int libxenvchan_recv(struct libxenvchan *c, void *d, size_t s) {
    (void)c; (void)d; (void)s;
    return -1;
}
int libxenvchan_send(struct libxenvchan *c, const void *d, size_t s) {
    (void)c; (void)d; (void)s;
    return -1;
}
int libxenvchan_write(struct libxenvchan *c, const void *d, size_t s) {
    (void)c; (void)d; (void)s;
    return -1;
}
int libxenvchan_wait(struct libxenvchan *c) { (void)c; return 0; }
void libxenvchan_close(struct libxenvchan *c) { (void)c; }

static libvchan_t *make_vchan(bool server, uint8_t srv_live, uint8_t cli_live) {
    libvchan_t *ctrl = calloc(1, sizeof(*ctrl));
    struct libxenvchan *x = calloc(1, sizeof(*x));

    x->ring = calloc(1, sizeof(*x->ring));
    x->ring->srv_live = srv_live;
    x->ring->cli_live = cli_live;
    x->is_server = server;
    ctrl->xenvchan = x;
    ctrl->remote_domain = 7;
    ctrl->death_xs = (struct xs_handle *)ctrl; /* only passed to the stubs */
    ctrl->epoll_fd = epoll_create1(EPOLL_CLOEXEC);
    return ctrl;
}

static void free_vchan(libvchan_t *ctrl) {
    close(ctrl->epoll_fd);
    free(ctrl->xenvchan->ring);
    free(ctrl->xenvchan);
    free(ctrl);
}

int main(void) {
    libvchan_t *c;

    if (pipe(xs_pipe) || pipe(evt_pipe))
        return 2;

    /* normal use: a connected client arms the death watch */
    evtchn_state = EVTCHNSTAT_interdomain;
    c = make_vchan(false, 1, 1);
    libvchan__arm_death_watch(c);
    CHECK(c->death_watch_armed, "client with srv_live=1: death watch armed");
    CHECK(libvchan_is_open(c) == VCHAN_CONNECTED,
            "client with srv_live=1: connected");
    free_vchan(c);

    /* normal use: a server that waits for its client is waiting, no watch */
    evtchn_state = EVTCHNSTAT_unbound;
    c = make_vchan(true, 1, 2);
    libvchan__arm_death_watch(c);
    CHECK(!c->death_watch_armed, "server with cli_live=2: no death watch yet");
    CHECK(libvchan_is_open(c) == VCHAN_WAITING,
            "server with cli_live=2: waiting for the client");
    free_vchan(c);

    /* normal use: a connected server arms the death watch */
    evtchn_state = EVTCHNSTAT_interdomain;
    c = make_vchan(true, 1, 1);
    libvchan__arm_death_watch(c);
    CHECK(c->death_watch_armed, "server with cli_live=1: death watch armed");
    free_vchan(c);

    /* the server side writes 2 into srv_live and drops its event channel */
    evtchn_state = EVTCHNSTAT_unbound;
    c = make_vchan(false, 2, 1);
    libvchan__arm_death_watch(c);
    CHECK(c->death_watch_armed,
            "client with srv_live=2: death watch armed anyway");
    CHECK(libvchan_is_open(c) == VCHAN_DISCONNECTED,
            "client with srv_live=2 and a dead event channel: disconnected");
    free_vchan(c);

    printf("%s\n", failures ? "vchan peer state checks FAILED" :
            "vchan peer state checks passed");
    return failures != 0;
}
