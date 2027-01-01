/* Stand-in for libvchan-xen, only so that the test binaries of qubes-gui-rust
 * link. The tests use a mock vchan and never call these functions. */
#include <stddef.h>

void *libvchan_server_init(int d, int p, size_t r, size_t w) { (void)d; (void)p; (void)r; (void)w; return NULL; }
void *libvchan_client_init(int d, int p) { (void)d; (void)p; return NULL; }
int libvchan_write(void *c, const void *b, size_t n) { (void)c; (void)b; (void)n; return -1; }
int libvchan_send(void *c, const void *b, size_t n) { (void)c; (void)b; (void)n; return -1; }
int libvchan_read(void *c, void *b, size_t n) { (void)c; (void)b; (void)n; return -1; }
int libvchan_recv(void *c, void *b, size_t n) { (void)c; (void)b; (void)n; return -1; }
int libvchan_wait(void *c) { (void)c; return -1; }
void libvchan_close(void *c) { (void)c; }
int libvchan_fd_for_select(const void *c) { (void)c; return -1; }
int libvchan_is_open(const void *c) { (void)c; return 0; }
int libvchan_data_ready(const void *c) { (void)c; return 0; }
int libvchan_buffer_space(const void *c) { (void)c; return 0; }
