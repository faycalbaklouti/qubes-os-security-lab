#ifndef STUB_LIBVCHAN_H
#define STUB_LIBVCHAN_H
#include <stddef.h>

typedef struct libvchan libvchan_t;

int libvchan_read(libvchan_t *ctrl, void *data, size_t size);
int libvchan_write(libvchan_t *ctrl, const void *data, size_t size);
int libvchan_buffer_space(libvchan_t *ctrl);
int libvchan_is_open(libvchan_t *ctrl);
int libvchan_fd_for_select(libvchan_t *ctrl);
int libvchan_wait(libvchan_t *ctrl);
libvchan_t *libvchan_server_init(int domain, int port, size_t read_min, size_t write_min);

#endif
