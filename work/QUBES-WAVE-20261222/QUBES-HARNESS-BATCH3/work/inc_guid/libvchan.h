#ifndef MOCK_LIBVCHAN_H
#define MOCK_LIBVCHAN_H
#include <stddef.h>
#include <stdint.h>
struct libvchan {
    unsigned char *rx_buf;
    size_t rx_len;
    size_t rx_pos;
    unsigned char *tx_buf;
    size_t tx_len;
    size_t tx_cap;
    int is_open;
    size_t max_read_call_size;
    int read_calls;
    void *last_read_dst;
    int saw_clipboard_requested_during_read;
    int *clipboard_requested_ptr;
};
typedef struct libvchan libvchan_t;
#define VCHAN_DISCONNECTED 0
#define VCHAN_CONNECTED 1
#define VCHAN_WAITING 2
libvchan_t *libvchan_server_init(int domain, int port, size_t read_min, size_t write_min);
libvchan_t *libvchan_client_init(int domain, int port);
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
