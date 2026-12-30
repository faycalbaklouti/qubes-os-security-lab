/*
 * Stand-in for libvchan-xen. It has the symbols that vchan-sys binds, with the
 * semantics of libvchan on a Xen ring: one loopback ring whose size is the
 * write_min argument, blocking and non-blocking modes, packet mode (send, recv)
 * that fails when the request is larger than the ring, and stream mode (write,
 * read). A call that would block for good ends the process after three
 * seconds, so a hang shows up as a failure. No Xen is needed.
 */
#include <errno.h>
#include <limits.h>
#include <pthread.h>
#include <stdbool.h>
#include <stddef.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <time.h>

struct libvchan {
    pthread_mutex_t m;
    pthread_cond_t c;
    unsigned char *buf;
    size_t cap, head, len;
    bool blocking;
};
typedef struct libvchan libvchan_t;
static libvchan_t *last;

static void block(libvchan_t *v) {
    struct timespec t;
    clock_gettime(CLOCK_REALTIME, &t);
    t.tv_sec += 3;
    if (pthread_cond_timedwait(&v->c, &v->m, &t) == ETIMEDOUT) {
        fprintf(stderr, "stub: a blocking call waited for 3 seconds, giving up\n");
        abort();
    }
}
static void put(libvchan_t *v, const unsigned char *d, size_t n) {
    for (size_t i = 0; i < n; i++)
        v->buf[(v->head + v->len++) % v->cap] = d[i];
    pthread_cond_broadcast(&v->c);
}
static void take(libvchan_t *v, unsigned char *d, size_t n) {
    for (size_t i = 0; i < n; i++) {
        d[i] = v->buf[v->head];
        v->head = (v->head + 1) % v->cap;
        v->len--;
    }
    pthread_cond_broadcast(&v->c);
}
static size_t min(size_t a, size_t b) { return a < b ? a : b; }

libvchan_t *libvchan_server_init(int domain, int port, size_t read_min, size_t write_min) {
    libvchan_t *v = calloc(1, sizeof(*v));
    (void)domain; (void)port; (void)read_min;
    pthread_mutex_init(&v->m, NULL);
    pthread_cond_init(&v->c, NULL);
    v->cap = write_min;
    v->buf = malloc(v->cap);
    v->blocking = true;
    last = v;
    return v;
}
libvchan_t *libvchan_client_init(int domain, int port) {
    return libvchan_server_init(domain, port, 4096, 4096);
}
void libvchan_set_blocking(libvchan_t *v, bool blocking) { v->blocking = blocking; }
void libvchan_close(libvchan_t *v) { free(v->buf); free(v); last = NULL; }
int libvchan_is_open(libvchan_t *v) { (void)v; return 1; }
int libvchan_fd_for_select(libvchan_t *v) { (void)v; return 0; }
int libvchan_wait(libvchan_t *v) { (void)v; return 0; }
int libvchan_data_ready(libvchan_t *v) { return v->len; }
int libvchan_buffer_space(libvchan_t *v) { return v->cap - v->len; }

/* libvchan reports a transfer in an int, so a larger request is an error */
int libvchan_write(libvchan_t *v, const void *d, size_t size) {
    size_t pos = 0;
    if (size > INT_MAX) return -1;
    pthread_mutex_lock(&v->m);
    for (;;) {
        size_t n = min(v->cap - v->len, size - pos);
        put(v, (const unsigned char *)d + pos, n);
        pos += n;
        if (pos == size || !v->blocking) break;
        block(v);
    }
    pthread_mutex_unlock(&v->m);
    return pos;
}
int libvchan_send(libvchan_t *v, const void *d, size_t size) {
    int ret = size;
    if (size > INT_MAX) return -1;
    pthread_mutex_lock(&v->m);
    while (v->cap - v->len < size) {
        if (!v->blocking) { ret = 0; goto out; }
        if (size > v->cap) { ret = -1; goto out; }
        block(v);
    }
    put(v, d, size);
out:
    pthread_mutex_unlock(&v->m);
    return ret;
}
int libvchan_read(libvchan_t *v, void *d, size_t size) {
    int ret;
    if (size > INT_MAX) return -1;
    pthread_mutex_lock(&v->m);
    while (v->len == 0 && v->blocking)
        block(v);
    ret = min(v->len, size);
    take(v, d, ret);
    pthread_mutex_unlock(&v->m);
    return ret;
}
int libvchan_recv(libvchan_t *v, void *d, size_t size) {
    int ret = size;
    if (size > INT_MAX) return -1;
    pthread_mutex_lock(&v->m);
    while (v->len < size) {
        if (!v->blocking) { ret = 0; goto out; }
        if (size > v->cap) { ret = -1; goto out; }
        block(v);
    }
    take(v, d, size);
out:
    pthread_mutex_unlock(&v->m);
    return ret;
}
/* Model of a peer that moves the ring indexes after the reader looked at them */
void libvchan_stub_steal(size_t n) {
    pthread_mutex_lock(&last->m);
    n = min(n, last->len);
    last->head = (last->head + n) % last->cap;
    last->len -= n;
    pthread_mutex_unlock(&last->m);
}
