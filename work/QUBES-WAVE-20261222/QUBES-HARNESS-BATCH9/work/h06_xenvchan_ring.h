#ifndef H06_XENVCHAN_RING_H
#define H06_XENVCHAN_RING_H

#include <errno.h>
#include <fcntl.h>
#include <stdbool.h>
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <sys/mman.h>
#include <unistd.h>
#include <libxenvchan.h>
#include <libvchan.h>

struct fake_evtchn {
    int read_fd;
    int write_fd;
    uint32_t port;
};

struct libvchan {
    struct libxenvchan xenvchan;
    struct fake_evtchn evt;
    void *shm_base;
    size_t shm_len;
};

int __wrap_xenevtchn_notify(xenevtchn_handle *xce, evtchn_port_t port) {
    (void)port;
    struct fake_evtchn *ev = (struct fake_evtchn *)xce;
    char b = 1;
    ssize_t r = write(ev->write_fd, &b, 1);
    return (r == 1 || (r < 0 && errno == EAGAIN)) ? 0 : -1;
}

int __wrap_xenevtchn_fd(xenevtchn_handle *xce) {
    struct fake_evtchn *ev = (struct fake_evtchn *)xce;
    return ev->read_fd;
}

xenevtchn_port_or_error_t __wrap_xenevtchn_pending(xenevtchn_handle *xce) {
    struct fake_evtchn *ev = (struct fake_evtchn *)xce;
    char buf[64];
    ssize_t r = read(ev->read_fd, buf, sizeof(buf));
    if (r <= 0) return -1;
    return (xenevtchn_port_or_error_t)ev->port;
}

int __wrap_xenevtchn_unmask(xenevtchn_handle *xce, evtchn_port_t port) {
    (void)xce; (void)port;
    return 0;
}

static libvchan_t *h06_attach_shm_vchan(
    const char *shm_path, int order, bool is_server, int read_fd, int write_fd)
{
    size_t ring_bytes = (size_t)1U << order;
    size_t total_len = 4096 + 2 * ring_bytes;
    int fd = open(shm_path, O_RDWR);
    if (fd < 0) abort();
    void *base = mmap(NULL, total_len, PROT_READ | PROT_WRITE, MAP_SHARED, fd, 0);
    close(fd);
    if (base == MAP_FAILED) abort();

    libvchan_t *vc = calloc(1, sizeof(*vc));
    if (!vc) abort();
    vc->shm_base = base;
    vc->shm_len = total_len;
    vc->evt.read_fd = read_fd;
    vc->evt.write_fd = write_fd;
    vc->evt.port = 1;

    struct vchan_interface *ring = (struct vchan_interface *)base;
    void *left_buf = (char *)base + 4096;
    void *right_buf = (char *)base + 4096 + ring_bytes;

    vc->xenvchan.ring = ring;
    vc->xenvchan.event = (xenevtchn_handle *)&vc->evt;
    vc->xenvchan.event_port = 1;
    vc->xenvchan.is_server = is_server ? 1 : 0;
    vc->xenvchan.blocking = 1;
    vc->xenvchan.server_persist = 0;

    if (is_server) {
        vc->xenvchan.read.shr = &ring->left;
        vc->xenvchan.read.buffer = left_buf;
        vc->xenvchan.read.order = order;
        vc->xenvchan.write.shr = &ring->right;
        vc->xenvchan.write.buffer = right_buf;
        vc->xenvchan.write.order = order;
    } else {
        vc->xenvchan.read.shr = &ring->right;
        vc->xenvchan.read.buffer = right_buf;
        vc->xenvchan.read.order = order;
        vc->xenvchan.write.shr = &ring->left;
        vc->xenvchan.write.buffer = left_buf;
        vc->xenvchan.write.order = order;
    }
    return vc;
}

static void h06_mark_peer_closed(libvchan_t *vc) {
    if (!vc || !vc->xenvchan.ring) return;
    if (vc->xenvchan.is_server)
        vc->xenvchan.ring->srv_live = 0;
    else
        vc->xenvchan.ring->cli_live = 0;
    __wrap_xenevtchn_notify(vc->xenvchan.event, vc->xenvchan.event_port);
}

libvchan_t *libvchan_server_init(int d, int p, size_t r, size_t w) { (void)d;(void)p;(void)r;(void)w; return NULL; }
libvchan_t *libvchan_client_init(int d, int p) { (void)d;(void)p; return NULL; }
libvchan_t *libvchan_client_init_async(int d, int p, int *w) { (void)d;(void)p;(void)w; return NULL; }
int libvchan_client_init_async_finish(libvchan_t *c, bool b) { (void)c;(void)b; return -1; }
int libvchan_recv(libvchan_t *c, void *d, size_t s) { return libxenvchan_recv(&c->xenvchan, d, s); }
int libvchan_send(libvchan_t *c, const void *d, size_t s) { return libxenvchan_send(&c->xenvchan, d, s); }
int libvchan_read(libvchan_t *c, void *d, size_t s) { return libxenvchan_read(&c->xenvchan, d, s); }
int libvchan_write(libvchan_t *c, const void *d, size_t s) { return libxenvchan_write(&c->xenvchan, d, s); }
int libvchan_wait(libvchan_t *c) { return libxenvchan_wait(&c->xenvchan); }
void libvchan_close(libvchan_t *c) {
    if (!c) return;
    h06_mark_peer_closed(c);
    munmap(c->shm_base, c->shm_len);
    free(c);
}
int libvchan_fd_for_select(libvchan_t *c) { return libxenvchan_fd_for_select(&c->xenvchan); }
int libvchan_is_open(libvchan_t *c) { return libxenvchan_is_open(&c->xenvchan); }
int libvchan_data_ready(libvchan_t *c) { return libxenvchan_data_ready(&c->xenvchan); }
int libvchan_buffer_space(libvchan_t *c) { return libxenvchan_buffer_space(&c->xenvchan); }

#endif
