#ifndef MOCK_QREXEC_LIBVCHAN_H
#define MOCK_QREXEC_LIBVCHAN_H
#include <stdbool.h>
#include <stddef.h>
#define VCHAN_CONNECTED 1
#define VCHAN_DISCONNECTED 0
#define VCHAN_WAITING 2
typedef struct mock_vchan {
    unsigned char *rx_buf;
    size_t rx_len;
    size_t rx_pos;
    size_t read_ring_size;
    size_t write_ring_size;
    int is_open;
    int send_calls;
    size_t failed_send_size;
    size_t failed_recv_size;
} libvchan_t;
libvchan_t *libvchan_server_init(int domain, int port, size_t read_min, size_t write_min);
libvchan_t *libvchan_client_init(int domain, int port);
libvchan_t *libvchan_client_init_async(int domain, int port, int *watch_fd);
int libvchan_client_init_async_finish(libvchan_t *ctrl, bool blocking);
int libvchan_is_open(libvchan_t *ctrl);
void libvchan_close(libvchan_t *ctrl);
int libvchan_write(libvchan_t *ctrl, const void *data, size_t size);
int libvchan_send(libvchan_t *ctrl, const void *data, size_t size);
int libvchan_read(libvchan_t *ctrl, void *data, size_t size);
int libvchan_recv(libvchan_t *ctrl, void *data, size_t size);
int libvchan_buffer_space(libvchan_t *ctrl);
int libvchan_data_ready(libvchan_t *ctrl);
int libvchan_fd_for_select(libvchan_t *ctrl);
int libvchan_wait(libvchan_t *ctrl);
#endif
