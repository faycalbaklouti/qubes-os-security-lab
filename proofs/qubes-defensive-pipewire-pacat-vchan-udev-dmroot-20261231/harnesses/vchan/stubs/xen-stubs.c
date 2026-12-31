/* Minimal in-process stand-ins for XenStore, Xen control and libxenvchan. */
#include <assert.h>
#include <errno.h>
#include <fcntl.h>
#include <stdlib.h>
#include <string.h>
#include <unistd.h>
#include "xenstore.h"
#include "xenctrl.h"
#include "libxenvchan.h"

int stub_open_xs;
int stub_open_xc;
int stub_peer_alive;

struct xs_handle *xs_open(unsigned long flags)
{
    int p[2];
    char b = 'x';
    struct xs_handle *h;

    (void)flags;
    if (pipe(p) != 0)
        return NULL;
    fcntl(p[0], F_SETFL, O_NONBLOCK);
    /* one pending byte: the first poll() sees the domid watch fire */
    assert(write(p[1], &b, 1) == 1);
    h = calloc(1, sizeof(*h));
    h->fd = p[0];
    h->pipe_w = p[1];
    stub_open_xs++;
    return h;
}

void xs_close(struct xs_handle *h)
{
    if (!h)
        return;
    close(h->fd);
    close(h->pipe_w);
    free(h);
    stub_open_xs--;
}

bool xs_watch(struct xs_handle *h, const char *path, const char *token)
{
    (void)h; (void)path; (void)token;
    return true;
}

bool xs_unwatch(struct xs_handle *h, const char *path, const char *token)
{
    (void)h; (void)path; (void)token;
    return true;
}

int xs_fileno(struct xs_handle *h)
{
    return h->fd;
}

char **xs_check_watch(struct xs_handle *h)
{
    char b;

    if (read(h->fd, &b, 1) == 1) {
        char **vec = calloc(2, sizeof(char *));
        vec[0] = "domid";
        vec[1] = "domid";
        return vec;
    }
    errno = EAGAIN;
    return NULL;
}

void *xs_read(struct xs_handle *h, xs_transaction_t t, const char *path,
        unsigned int *len)
{
    (void)h; (void)t;
    if (strcmp(path, "domid") == 0) {
        *len = 1;
        return strdup("1");
    }
    /* the server has not created its entry yet */
    errno = ENOENT;
    *len = 0;
    return NULL;
}

bool xs_rm(struct xs_handle *h, xs_transaction_t t, const char *path)
{
    (void)h; (void)t; (void)path;
    return true;
}

char **xs_directory(struct xs_handle *h, xs_transaction_t t, const char *path,
        unsigned int *num)
{
    (void)h; (void)t; (void)path;
    *num = 0;
    return NULL;
}

xs_transaction_t xs_transaction_start(struct xs_handle *h)
{
    (void)h;
    return 1;
}

bool xs_transaction_end(struct xs_handle *h, xs_transaction_t t, bool abort)
{
    (void)h; (void)t; (void)abort;
    return true;
}

xc_interface *xc_interface_open(void *l, void *d, unsigned f)
{
    xc_interface *x = calloc(1, sizeof(*x));

    (void)l; (void)d; (void)f;
    x->fd = dup(0);
    stub_open_xc++;
    return x;
}

int xc_interface_close(xc_interface *xch)
{
    if (!xch)
        return 0;
    close(xch->fd);
    free(xch);
    stub_open_xc--;
    return 0;
}

int xc_domain_getinfo(xc_interface *xch, uint32_t first_domid,
        unsigned int max_doms, xc_dominfo_t *info)
{
    (void)xch; (void)max_doms;
    if (!stub_peer_alive) {
        errno = ESRCH;
        return -1;
    }
    info->domid = first_domid;
    info->dying = 0;
    return 1;
}

int xc_evtchn_status(xc_interface *xch, struct evtchn_status *st)
{
    (void)xch; (void)st;
    errno = ESRCH;
    return -1;
}

int xc_evtchn_notify(void *xce, int port)
{
    (void)xce; (void)port;
    return 0;
}

struct libxenvchan *libxenvchan_server_init(void *l, int d, const char *p,
        size_t r, size_t w)
{
    (void)l; (void)d; (void)p; (void)r; (void)w;
    return NULL;
}

struct libxenvchan *libxenvchan_client_init(void *l, int d, const char *p)
{
    (void)l; (void)d; (void)p;
    return NULL;
}

void libxenvchan_close(struct libxenvchan *c) { (void)c; }
int libxenvchan_write(struct libxenvchan *c, const void *d, size_t s) { (void)c; (void)d; (void)s; return -1; }
int libxenvchan_send(struct libxenvchan *c, const void *d, size_t s) { (void)c; (void)d; (void)s; return -1; }
int libxenvchan_read(struct libxenvchan *c, void *d, size_t s) { (void)c; (void)d; (void)s; return -1; }
int libxenvchan_recv(struct libxenvchan *c, void *d, size_t s) { (void)c; (void)d; (void)s; return -1; }
int libxenvchan_wait(struct libxenvchan *c) { (void)c; return -1; }
int libxenvchan_fd_for_select(struct libxenvchan *c) { (void)c; return -1; }
int libxenvchan_data_ready(struct libxenvchan *c) { (void)c; return 0; }
int libxenvchan_buffer_space(struct libxenvchan *c) { (void)c; return 0; }
int libxenvchan_is_open(struct libxenvchan *c) { (void)c; return 0; }
