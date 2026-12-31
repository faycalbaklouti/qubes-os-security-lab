#include <stdint.h>
#include <stddef.h>
#include <stdlib.h>
#include <string.h>
#include <unistd.h>
#include <libvchan.h>

struct libvchan {
    int pipefd[2];
    int open_state;
};

static struct libvchan g_vchan;

libvchan_t *libvchan_server_init(int domain, int port, size_t read_min, size_t write_min) {
    (void)domain; (void)port; (void)read_min; (void)write_min;
    if (pipe(g_vchan.pipefd) < 0) return NULL;
    g_vchan.open_state = VCHAN_WAITING;
    return &g_vchan;
}
libvchan_t *libvchan_client_init(int domain, int port) {
    return libvchan_server_init(domain, port, 4096, 4096);
}
void libvchan_close(libvchan_t *ctrl) {
    if (!ctrl) return;
    close(ctrl->pipefd[0]);
    close(ctrl->pipefd[1]);
}
int libvchan_fd_for_select(libvchan_t *ctrl) {
    return ctrl ? ctrl->pipefd[0] : -1;
}
int libvchan_wait(libvchan_t *ctrl) { (void)ctrl; return 0; }
int libvchan_is_open(libvchan_t *ctrl) { return ctrl ? ctrl->open_state : 0; }
int libvchan_data_ready(libvchan_t *ctrl) { (void)ctrl; return 0; }
int libvchan_buffer_space(libvchan_t *ctrl) { (void)ctrl; return 4096; }
int libvchan_recv(libvchan_t *ctrl, void *data, size_t size) { (void)ctrl; (void)data; (void)size; return -1; }
int libvchan_read(libvchan_t *ctrl, void *data, size_t size) { (void)ctrl; (void)data; (void)size; return -1; }
int libvchan_write(libvchan_t *ctrl, const void *data, size_t size) { (void)ctrl; (void)data; return (int)size; }
int libvchan_send(libvchan_t *ctrl, const void *data, size_t size) { (void)ctrl; (void)data; return (int)size; }
