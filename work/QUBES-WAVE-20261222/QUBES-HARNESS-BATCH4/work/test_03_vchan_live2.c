#define _GNU_SOURCE
#define XC_WANT_COMPAT_EVTCHN_API
#include <assert.h>
#include <errno.h>
#include <poll.h>
#include <stdbool.h>
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <unistd.h>
#include <xenctrl.h>
#include <xenevtchn.h>
#include <xenstore.h>
#include "libvchan.h"
#include "libvchan_private.h"

struct xs_handle {
    int pipe_r;
    int pipe_w;
    int pending_watches;
};

static int g_vchan_pipe[2] = {-1, -1};
static struct xs_handle g_death_xs = {-1, -1, 0};

static bool g_privileged_domctl = true;
static bool g_peer_exists = true;
static bool g_peer_dying = false;
static uint32_t g_self_evtchn_status = EVTCHNSTAT_interdomain;
static int g_self_evtchn_queries = 0;
static int g_peer_alive_queries = 0;

static bool g_intercept_10s_poll = false;
static int g_10s_poll_calls = 0;
static int g_10s_poll_eintr_seen = 0;
static int g_10s_poll_nfds_last = 0;

int __real_poll(struct pollfd *fds, nfds_t nfds, int timeout);

int __wrap_poll(struct pollfd *fds, nfds_t nfds, int timeout) {
    if (g_intercept_10s_poll && nfds == 1 && timeout == 10000 &&
        fds[0].fd == g_vchan_pipe[0]) {
        g_10s_poll_calls++;
        g_10s_poll_nfds_last = (int)nfds;
        fds[0].revents = 0;
        if (g_10s_poll_calls == 1) {
            g_10s_poll_eintr_seen++;
            errno = EINTR;
            return -1;
        }
        if (g_10s_poll_calls < 4) {
            return 0;
        }
        g_peer_dying = true;
        return 0;
    }
    return __real_poll(fds, nfds, timeout);
}

int xenevtchn_fd(xenevtchn_handle *xce) {
    (void)xce;
    return g_vchan_pipe[0];
}

xenevtchn_port_or_error_t xenevtchn_pending(xenevtchn_handle *xce) {
    (void)xce;
    uint8_t b = 0;
    ssize_t n = read(g_vchan_pipe[0], &b, 1);
    (void)n;
    return 42;
}

int xenevtchn_unmask(xenevtchn_handle *xce, evtchn_port_t port) {
    (void)xce;
    (void)port;
    return 0;
}

int xc_domain_getinfo(xc_interface *xch, uint32_t first_domid,
                      unsigned int max_doms, xc_dominfo_t *info) {
    (void)xch;
    (void)max_doms;
    g_peer_alive_queries++;
    if (!g_privileged_domctl) {
        errno = EPERM;
        return -1;
    }
    if (!g_peer_exists) {
        errno = ESRCH;
        return -1;
    }
    memset(info, 0, sizeof(*info));
    info->domid = first_domid;
    info->dying = g_peer_dying ? 1 : 0;
    return 1;
}

int xc_evtchn_status(xc_interface *xch, xc_evtchn_status_t *status) {
    (void)xch;
    if (status->dom == DOMID_SELF) {
        g_self_evtchn_queries++;
        status->status = g_self_evtchn_status;
        return 0;
    }
    if (!g_peer_exists) {
        errno = ESRCH;
        return -1;
    }
    errno = EINVAL;
    return -1;
}

int xc_interface_close(xc_interface *xch) {
    (void)xch;
    return 0;
}

struct xs_handle *xs_open(unsigned long flags) {
    (void)flags;
    return &g_death_xs;
}

void xs_close(struct xs_handle *xsh) {
    (void)xsh;
}

bool xs_watch(struct xs_handle *h, const char *path, const char *token) {
    (void)path;
    (void)token;
    h->pending_watches = 1;
    uint8_t b = 1;
    ssize_t n = write(h->pipe_w, &b, 1);
    (void)n;
    return true;
}

int xs_fileno(struct xs_handle *h) {
    return h->pipe_r;
}

char **xs_check_watch(struct xs_handle *h) {
    if (h->pending_watches <= 0) {
        errno = EAGAIN;
        return NULL;
    }
    h->pending_watches--;
    uint8_t b = 0;
    ssize_t n = read(h->pipe_r, &b, 1);
    (void)n;
    char **vec = calloc(2, sizeof(char *));
    return vec;
}

bool xs_rm(struct xs_handle *h, xs_transaction_t t, const char *path) {
    (void)h;
    (void)t;
    (void)path;
    return true;
}

char **xs_directory(struct xs_handle *h, xs_transaction_t t, const char *path,
                    unsigned int *num) {
    (void)h;
    (void)t;
    (void)path;
    *num = 1;
    return calloc(1, sizeof(char *));
}

xs_transaction_t xs_transaction_start(struct xs_handle *h) {
    (void)h;
    return 1;
}

bool xs_transaction_end(struct xs_handle *h, xs_transaction_t t, bool abort_tx) {
    (void)h;
    (void)t;
    (void)abort_tx;
    return true;
}

static void fire_release_domain_watch(void) {
    g_death_xs.pending_watches++;
    uint8_t b = 1;
    ssize_t n = write(g_death_xs.pipe_w, &b, 1);
    assert(n == 1);
}

#if R44_BUILD
static void fire_vchan_evtchn(void) {
    uint8_t b = 1;
    ssize_t n = write(g_vchan_pipe[1], &b, 1);
    assert(n == 1);
}
#endif

static int fd_is_pollin(int fd) {
    struct pollfd p = {.fd = fd, .events = POLLIN, .revents = 0};
    int r = __real_poll(&p, 1, 0);
    return (r == 1 && (p.revents & POLLIN)) ? 1 : 0;
}

static void test_q43_d_0001_01_srv_live_2(void) {
    struct vchan_interface ring;
    struct libxenvchan xv;
    libvchan_t ctrl;
    memset(&ring, 0, sizeof(ring));
    memset(&xv, 0, sizeof(xv));
    memset(&ctrl, 0, sizeof(ctrl));

    xv.ring = &ring;
    xv.event = (xenevtchn_handle *)0x1;
    xv.event_port = 42;
    xv.is_server = 0;
    xv.blocking = 1;

    ctrl.xenvchan = &xv;
    ctrl.remote_domain = 9;
    ctrl.xc_handle = (xc_interface *)0x1;

    g_privileged_domctl = false;
    g_peer_exists = true;
    g_peer_dying = true;
    g_self_evtchn_status = EVTCHNSTAT_unbound;

    ring.cli_live = 1;
    ring.srv_live = 1;
    g_self_evtchn_queries = 0;
    int rc_ctrl = libvchan_is_open(&ctrl);
    printf("[Q43-D-0001-01 CONTROL srv_live=1 unpriv_client] libvchan_is_open=%d "
           "self_evtchn_queries=%d srv_live_after=%u\n",
           rc_ctrl, g_self_evtchn_queries, (unsigned)ring.srv_live);
    assert(rc_ctrl == VCHAN_DISCONNECTED);
    assert(g_self_evtchn_queries == 1);

    ring.cli_live = 1;
    ring.srv_live = 2;
    g_self_evtchn_queries = 0;
    int rc_atk = libvchan_is_open(&ctrl);
    printf("[Q43-D-0001-01 ATTACK srv_live=2 unpriv_client dying_peer] "
           "libxenvchan_is_open=%d libvchan_is_open=%d (truthy=%d) "
           "self_evtchn_queries=%d\n",
           libxenvchan_is_open(&xv), rc_atk, rc_atk != 0, g_self_evtchn_queries);
    assert(rc_atk == VCHAN_WAITING);
    assert(g_self_evtchn_queries == 0);

    g_privileged_domctl = true;
    g_peer_exists = true;
    g_peer_dying = false;
    g_self_evtchn_status = EVTCHNSTAT_unbound;
    ring.cli_live = 1;
    ring.srv_live = 2;
    g_self_evtchn_queries = 0;
    int rc_dom0_live = libvchan_is_open(&ctrl);
    printf("[Q43-D-0001-01 DOM0_CLIENT srv_live=2 live_peer_closed_evtchn] "
           "libvchan_is_open=%d self_evtchn_queries=%d\n",
           rc_dom0_live, g_self_evtchn_queries);
    assert(rc_dom0_live == VCHAN_WAITING);
    assert(g_self_evtchn_queries == 0);
}

static void test_q44_g_0002_01_cli_live_2(void) {
    struct vchan_interface ring;
    struct libxenvchan xv;
    libvchan_t ctrl;
    memset(&ring, 0, sizeof(ring));
    memset(&xv, 0, sizeof(xv));
    memset(&ctrl, 0, sizeof(ctrl));

    xv.ring = &ring;
    xv.event = (xenevtchn_handle *)0x1;
    xv.event_port = 42;
    xv.is_server = 1;
    xv.server_persist = 0;
    xv.blocking = 1;

    ctrl.xenvchan = &xv;
    ctrl.remote_domain = 7;
    ctrl.xc_handle = (xc_interface *)0x1;

    g_privileged_domctl = true;
    g_peer_exists = true;
    g_peer_dying = false;
    g_self_evtchn_status = EVTCHNSTAT_interdomain;

    ring.srv_live = 1;
    ring.cli_live = 2;

#if R44_BUILD
    libvchan__watch_peer_death(&ctrl);
    assert(ctrl.death_xs != NULL);
    assert(!ctrl.death_watch_armed);

    ring.cli_live = 1;
    fire_vchan_evtchn();
    int w0 = libvchan_wait(&ctrl);
    assert(w0 == 0);
    assert(ctrl.death_watch_armed);

    int sel_fd = libvchan_fd_for_select(&ctrl);
    fire_release_domain_watch();
    assert(fd_is_pollin(sel_fd) == 1);
    g_intercept_10s_poll = true;
    g_10s_poll_calls = 0;
    int w_ctrl = libvchan_wait(&ctrl);
    printf("[Q44-G-0002-01 R44_CONTROL cli_live=1 @releaseDomain] "
           "sel_fd_pollin_after=%d wait_rc=%d 10s_poll_loops=%d\n",
           fd_is_pollin(sel_fd), w_ctrl, g_10s_poll_calls);
    assert(w_ctrl == 0);
    assert(g_10s_poll_calls == 0);

    ring.cli_live = 2;
    fire_release_domain_watch();
    int pollin_before = fd_is_pollin(sel_fd);
    int vchan_pollin = fd_is_pollin(g_vchan_pipe[0]);
    g_10s_poll_calls = 0;
    g_10s_poll_eintr_seen = 0;
    g_10s_poll_nfds_last = 0;
    int w_atk = libvchan_wait(&ctrl);
    int watch_still_unread = fd_is_pollin(g_death_xs.pipe_r);
    printf("[Q44-G-0002-01 R44_ATTACK cli_live=2 @releaseDomain] "
           "sel_fd_pollin=%d vchan_fd_pollin=%d 10s_poll_loops=%d "
           "poll_nfds=%d survived_EINTR=%d watch_fd_still_unread=%d exit_on_kill_rc=%d\n",
           pollin_before, vchan_pollin, g_10s_poll_calls,
           g_10s_poll_nfds_last, g_10s_poll_eintr_seen, watch_still_unread, w_atk);
    assert(pollin_before == 1);
    assert(vchan_pollin == 0);
    assert(g_10s_poll_calls == 4);
    assert(g_10s_poll_nfds_last == 1);
    assert(g_10s_poll_eintr_seen == 1);
    assert(watch_still_unread == 1);
    assert(w_atk == -1);
    close(ctrl.epoll_fd);
    g_intercept_10s_poll = false;
#else
    ring.cli_live = 2;
    int sel_fd = libvchan_fd_for_select(&ctrl);
    fire_release_domain_watch();
    int woke_on_release = fd_is_pollin(sel_fd);
    uint8_t drain = 0;
    ssize_t dn = read(g_death_xs.pipe_r, &drain, 1);
    (void)dn;
    g_death_xs.pending_watches = 0;

    g_intercept_10s_poll = true;
    g_10s_poll_calls = 0;
    g_10s_poll_eintr_seen = 0;
    int w_r43 = libvchan_wait(&ctrl);
    printf("[Q44-G-0002-01 R43_CHECK cli_live=2] "
           "woke_on_other_releaseDomain=%d direct_libvchan_wait_10s_loops=%d "
           "survived_EINTR=%d exit_on_kill_rc=%d\n",
           woke_on_release, g_10s_poll_calls, g_10s_poll_eintr_seen, w_r43);
    assert(woke_on_release == 0);
    assert(g_10s_poll_calls == 4);
    assert(g_10s_poll_eintr_seen == 1);
    assert(w_r43 == -1);
    g_intercept_10s_poll = false;
#endif
}

int main(void) {
    assert(pipe(g_vchan_pipe) == 0);
    int xs_p[2];
    assert(pipe(xs_p) == 0);
    g_death_xs.pipe_r = xs_p[0];
    g_death_xs.pipe_w = xs_p[1];

    printf("=== BUILD TARGET R44_BUILD=%d ===\n", R44_BUILD);
    test_q43_d_0001_01_srv_live_2();
    test_q44_g_0002_01_cli_live_2();

    close(g_vchan_pipe[0]);
    close(g_vchan_pipe[1]);
    close(xs_p[0]);
    close(xs_p[1]);
    return 0;
}
