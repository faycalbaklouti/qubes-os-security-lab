/*
 * The test links the GUI agent code but never opens a vchan. These stand in
 * for libvchan, which only a Xen qube provides, and stop the test if the code
 * under test ever reaches one of them.
 */
#include <stdio.h>
#include <stdlib.h>

#include <libvchan.h>

static _Noreturn void unexpected(const char *name) {
    fprintf(stderr, "unexpected call to %s\n", name);
    abort();
}

libvchan_t *libvchan_server_init(int domain, int port, size_t read_min,
        size_t write_min) {
    (void)domain; (void)port; (void)read_min; (void)write_min;
    unexpected(__func__);
}
int libvchan_write(libvchan_t *c, const void *d, size_t s) {
    (void)c; (void)d; (void)s;
    unexpected(__func__);
}
int libvchan_send(libvchan_t *c, const void *d, size_t s) {
    (void)c; (void)d; (void)s;
    unexpected(__func__);
}
int libvchan_read(libvchan_t *c, void *d, size_t s) {
    (void)c; (void)d; (void)s;
    unexpected(__func__);
}
int libvchan_wait(libvchan_t *c) { (void)c; unexpected(__func__); }
void libvchan_close(libvchan_t *c) { (void)c; unexpected(__func__); }
EVTCHN libvchan_fd_for_select(libvchan_t *c) { (void)c; unexpected(__func__); }
int libvchan_is_open(libvchan_t *c) { (void)c; unexpected(__func__); }
int libvchan_data_ready(libvchan_t *c) { (void)c; unexpected(__func__); }
