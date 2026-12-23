#include "libvchan.h"
libvchan_t *libvchan_server_init(int d, int p, size_t r, size_t w) { (void)d;(void)p;(void)r;(void)w; return NULL; }
libvchan_t *libvchan_client_init(int d, int p) { (void)d;(void)p; return NULL; }
libvchan_t *libvchan_client_init_async(int d, int p, int *wf) { (void)d;(void)p;(void)wf; return NULL; }
int libvchan_client_init_async_finish(libvchan_t *c, bool b) { (void)c;(void)b; return -1; }
int libvchan_is_open(libvchan_t *c) { (void)c; return 0; }
void libvchan_close(libvchan_t *c) { (void)c; }
int libvchan_write(libvchan_t *c, const void *d, size_t s) { (void)c;(void)d;(void)s; return -1; }
int libvchan_send(libvchan_t *c, const void *d, size_t s) { (void)c;(void)d;(void)s; return -1; }
int libvchan_read(libvchan_t *c, void *d, size_t s) { (void)c;(void)d;(void)s; return -1; }
int libvchan_recv(libvchan_t *c, void *d, size_t s) { (void)c;(void)d;(void)s; return -1; }
int libvchan_buffer_space(libvchan_t *c) { (void)c; return 0; }
int libvchan_data_ready(libvchan_t *c) { (void)c; return 0; }
int libvchan_fd_for_select(libvchan_t *c) { (void)c; return -1; }
int libvchan_wait(libvchan_t *c) { (void)c; return 0; }
