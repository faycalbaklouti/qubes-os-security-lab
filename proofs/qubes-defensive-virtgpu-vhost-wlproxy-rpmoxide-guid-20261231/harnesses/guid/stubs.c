/*
 * libvchan is not installed where the harness is built. The checks never
 * reach a vchan call, so these only satisfy the linker.
 */
#include <libvchan.h>

int libvchan_write(libvchan_t *ctrl, const void *data, size_t size)
{
    (void)ctrl;
    (void)data;
    (void)size;
    return -1;
}

int libvchan_read(libvchan_t *ctrl, void *data, size_t size)
{
    (void)ctrl;
    (void)data;
    (void)size;
    return -1;
}

int libvchan_wait(libvchan_t *ctrl)
{
    (void)ctrl;
    return -1;
}

void libvchan_close(libvchan_t *ctrl)
{
    (void)ctrl;
}

int libvchan_is_open(libvchan_t *ctrl)
{
    (void)ctrl;
    return 0;
}

int libvchan_data_ready(libvchan_t *ctrl)
{
    (void)ctrl;
    return 0;
}

int libvchan_buffer_space(libvchan_t *ctrl)
{
    (void)ctrl;
    return 0;
}

int libvchan_fd_for_select(libvchan_t *ctrl)
{
    (void)ctrl;
    return -1;
}
