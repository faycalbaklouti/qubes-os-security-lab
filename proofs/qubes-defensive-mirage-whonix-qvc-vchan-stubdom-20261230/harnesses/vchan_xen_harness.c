/*
 * libvchan_client_init_async_finish() with an empty event-channel entry.
 *
 * Xen and Xenstore are replaced by stubs that live in this file, so this runs
 * without Xen. Build next to the library sources:
 *
 *   gcc -g -O2 -Wall -Wextra -Werror -fsanitize=address,undefined -I vchan \
 *       vchan_xen_harness.c vchan/init.c -o harness
 */
#define _GNU_SOURCE
#include <errno.h>
#include <stdbool.h>
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <xenstore.h>
#include <xenctrl.h>
#include "libvchan.h"
#include "libvchan_private.h"

static int watch_step;
static int alive_checks;
static bool peer_dead;
static const char *event_channel_value; /* NULL: no entry */

struct xs_handle *xs_open(unsigned long flags) { (void)flags; return (struct xs_handle *)0x1234; }
void xs_close(struct xs_handle *h) { (void)h; }
int xs_fileno(struct xs_handle *h) { (void)h; return 3; }
bool xs_watch(struct xs_handle *h, const char *path, const char *tok) { (void)h; (void)path; (void)tok; return true; }
bool xs_unwatch(struct xs_handle *h, const char *path, const char *tok) { (void)h; (void)path; (void)tok; return true; }

char **xs_check_watch(struct xs_handle *h) {
    (void)h;
    if (watch_step == 0) {
        watch_step = 1;
        char **v = calloc(2, sizeof(char *));
        v[XS_WATCH_PATH] = (char *)"domid";
        v[XS_WATCH_TOKEN] = (char *)"domid";
        return v;
    }
    if (watch_step == 1) {
        /* the remote domain died */
        watch_step = 2;
        char **v = calloc(2, sizeof(char *));
        v[XS_WATCH_PATH] = (char *)"@releaseDomain";
        v[XS_WATCH_TOKEN] = (char *)"release";
        return v;
    }
    errno = EAGAIN;
    return NULL;
}

void *xs_read(struct xs_handle *h, xs_transaction_t t, const char *path, unsigned int *len) {
    (void)h; (void)t;
    if (strcmp(path, "domid") == 0) {
        *len = 1;
        return strdup("0");
    }
    if (!event_channel_value)
        return NULL;
    *len = strlen(event_channel_value);
    return strdup(event_channel_value);
}

xc_interface *xc_interface_open(xentoollog_logger *l1, xentoollog_logger *l2, unsigned flags) {
    (void)l1; (void)l2; (void)flags;
    return (xc_interface *)0x5678;
}
int xc_interface_close(xc_interface *xch) { (void)xch; return 0; }
struct libxenvchan *libxenvchan_client_init(struct xentoollog_logger *l, int dom, const char *p) {
    (void)l; (void)dom; (void)p;
    return NULL;
}
struct libxenvchan *libxenvchan_server_init(struct xentoollog_logger *l, int dom, const char *p, size_t r, size_t w) {
    (void)l; (void)dom; (void)p; (void)r; (void)w;
    return NULL;
}
void libxenvchan_close(struct libxenvchan *ctrl) { (void)ctrl; }
int xc_evtchn_notify(xenevtchn_handle *xce, evtchn_port_t port) { (void)xce; (void)port; return 0; }
void libvchan_close(libvchan_t *ctrl) { free(ctrl->xs_path); free(ctrl); }
void libvchan__watch_peer_death(libvchan_t *ctrl) { (void)ctrl; }
int libvchan__check_domain_alive(xc_interface *xch, int dom) {
    (void)xch; (void)dom;
    alive_checks++;
    return !peer_dead;
}

static int failures;

static void run(const char *name, const char *value, bool dead, int want_rc, int want_checks) {
    watch_step = 0;
    alive_checks = 0;
    peer_dead = dead;
    event_channel_value = value;
    int watch_fd;
    libvchan_t *ctrl = libvchan_client_init_async(42, 512, &watch_fd);
    if (!ctrl) {
        printf("FAIL %s: init failed\n", name);
        failures++;
        return;
    }
    int rc = libvchan_client_init_async_finish(ctrl, false);
    bool ok = rc == want_rc && alive_checks == want_checks;
    printf("%s %s: rc=%d (want %d), liveness checks=%d (want %d)\n",
           ok ? "ok  " : "FAIL", name, rc, want_rc, alive_checks, want_checks);
    failures += !ok;
    free(ctrl->xs_path);
    free(ctrl);
}

int main(void) {
    run("empty entry, peer dead", "", true, -1, 1);
    run("empty entry, peer alive", "", false, 1, 1);
    run("no entry, peer dead", NULL, true, -1, 1);
    run("entry present", "12", false, -1, 0); /* proceeds to libxenvchan_client_init */
    return failures != 0;
}
