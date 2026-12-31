#pragma once
#include <stddef.h>
#include <stdint.h>

struct ring_shared { int srv_live; };
struct ring_info { unsigned int order; };
struct libxenvchan {
    int blocking;
    int is_server;
    void *event;
    int event_port;
    struct ring_shared *ring;
    struct ring_info read, write;
};

struct libxenvchan *libxenvchan_server_init(void *l, int domain,
        const char *xs_path, size_t r, size_t w);
struct libxenvchan *libxenvchan_client_init(void *l, int domain,
        const char *xs_path);
void libxenvchan_close(struct libxenvchan *ctrl);
int libxenvchan_write(struct libxenvchan *ctrl, const void *data, size_t size);
int libxenvchan_send(struct libxenvchan *ctrl, const void *data, size_t size);
int libxenvchan_read(struct libxenvchan *ctrl, void *data, size_t size);
int libxenvchan_recv(struct libxenvchan *ctrl, void *data, size_t size);
int libxenvchan_wait(struct libxenvchan *ctrl);
int libxenvchan_fd_for_select(struct libxenvchan *ctrl);
int libxenvchan_data_ready(struct libxenvchan *ctrl);
int libxenvchan_buffer_space(struct libxenvchan *ctrl);
int libxenvchan_is_open(struct libxenvchan *ctrl);
