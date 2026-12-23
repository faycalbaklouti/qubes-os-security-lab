#ifndef MOCK_LIBVCHAN_H
#define MOCK_LIBVCHAN_H
#include <stddef.h>
typedef struct mock_libvchan {
    int open_state;
    int fd;
    int magic;
    int closed_count;
} libvchan_t;
int libvchan_is_open(libvchan_t *ctrl);
void libvchan_close(libvchan_t *ctrl);
int libvchan_write(libvchan_t *ctrl, const void *data, size_t size);
int libvchan_read(libvchan_t *ctrl, void *data, size_t size);
int libvchan_buffer_space(libvchan_t *ctrl);
int libvchan_data_ready(libvchan_t *ctrl);
int libvchan_fd_for_select(libvchan_t *ctrl);
int libvchan_wait(libvchan_t *ctrl);
#endif
