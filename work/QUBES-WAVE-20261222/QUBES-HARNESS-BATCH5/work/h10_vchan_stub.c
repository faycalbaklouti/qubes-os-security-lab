
#include <errno.h>
#include <fcntl.h>
#include <poll.h>
#include <stdbool.h>
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <sys/socket.h>
#include <sys/un.h>
#include <unistd.h>
#include "libvchan.h"

struct libvchan {
    int fd;
    int open;
    int pending_connect;
    int connect_pipe[2];
};

static int connect_mock_socket(void) {
    const char *path = getenv("MOCK_VCHAN_SOCK");
    if (!path || !*path)
        return -1;
    int fd = socket(AF_UNIX, SOCK_STREAM, 0);
    if (fd < 0)
        return -1;
    struct sockaddr_un addr;
    memset(&addr, 0, sizeof(addr));
    addr.sun_family = AF_UNIX;
    strncpy(addr.sun_path, path, sizeof(addr.sun_path) - 1);
    if (connect(fd, (struct sockaddr *)&addr, sizeof(addr)) < 0) {
        close(fd);
        return -1;
    }
    return fd;
}

libvchan_t *libvchan_client_init_async(int domain, int port, int *watch_fd) {
    (void)domain;
    (void)port;
    libvchan_t *v = calloc(1, sizeof(*v));
    if (!v)
        return NULL;
    if (pipe(v->connect_pipe) < 0) {
        free(v);
        return NULL;
    }
    v->fd = -1;
    const char *mode = getenv("MOCK_VCHAN_CONNECT_MODE");
    if (mode && strcmp(mode, "never") == 0) {
        v->pending_connect = 1;
        *watch_fd = v->connect_pipe[0];
        return v;
    }
    v->fd = connect_mock_socket();
    if (v->fd < 0) {
        close(v->connect_pipe[0]);
        close(v->connect_pipe[1]);
        free(v);
        return NULL;
    }
    v->open = VCHAN_CONNECTED;
    char b = 'R';
    if (write(v->connect_pipe[1], &b, 1) != 1) {}
    *watch_fd = v->connect_pipe[0];
    return v;
}

int libvchan_client_init_async_finish(libvchan_t *ctrl, bool blocking) {
    (void)blocking;
    char b;
    if (read(ctrl->connect_pipe[0], &b, 1) <= 0)
        return -1;
    return ctrl->fd >= 0 ? 0 : -1;
}

libvchan_t *libvchan_client_init(int domain, int port) {
    (void)domain;
    (void)port;
    for (int tries = 0; tries < 200; tries++) {
        int fd = connect_mock_socket();
        if (fd >= 0) {
            libvchan_t *v = calloc(1, sizeof(*v));
            if (!v) {
                close(fd);
                return NULL;
            }
            v->fd = fd;
            v->open = VCHAN_CONNECTED;
            v->connect_pipe[0] = -1;
            v->connect_pipe[1] = -1;
            return v;
        }
        usleep(20000);
    }
    return NULL;
}

libvchan_t *libvchan_server_init(int domain, int port, size_t read_min, size_t write_min) {
    (void)domain; (void)port; (void)read_min; (void)write_min;
    return NULL;
}

int libvchan_recv(libvchan_t *ctrl, void *data, size_t size) {
    size_t got = 0;
    uint8_t *p = data;
    while (got < size) {
        ssize_t r = recv(ctrl->fd, p + got, size - got, 0);
        if (r < 0) {
            if (errno == EINTR) continue;
            ctrl->open = VCHAN_DISCONNECTED;
            return -1;
        }
        if (r == 0) {
            ctrl->open = VCHAN_DISCONNECTED;
            return -1;
        }
        got += (size_t)r;
    }
    return (int)got;
}

int libvchan_read(libvchan_t *ctrl, void *data, size_t size) {
    ssize_t r = recv(ctrl->fd, data, size, 0);
    if (r <= 0) {
        ctrl->open = VCHAN_DISCONNECTED;
        return -1;
    }
    return (int)r;
}

int libvchan_send(libvchan_t *ctrl, const void *data, size_t size) {
    size_t sent = 0;
    const uint8_t *p = data;
    while (sent < size) {
        ssize_t w = send(ctrl->fd, p + sent, size - sent, MSG_NOSIGNAL);
        if (w < 0) {
            if (errno == EINTR) continue;
            ctrl->open = VCHAN_DISCONNECTED;
            return -1;
        }
        sent += (size_t)w;
    }
    return (int)sent;
}

int libvchan_write(libvchan_t *ctrl, const void *data, size_t size) {
    ssize_t w = send(ctrl->fd, data, size, MSG_NOSIGNAL);
    if (w <= 0) {
        ctrl->open = VCHAN_DISCONNECTED;
        return -1;
    }
    return (int)w;
}

int libvchan_wait(libvchan_t *ctrl) {
    struct pollfd pfd = { .fd = ctrl->fd, .events = POLLIN | POLLHUP };
    return poll(&pfd, 1, -1) > 0 ? 0 : -1;
}

void libvchan_close(libvchan_t *ctrl) {
    if (!ctrl) return;
    if (ctrl->fd >= 0) close(ctrl->fd);
    if (ctrl->connect_pipe[0] >= 0) close(ctrl->connect_pipe[0]);
    if (ctrl->connect_pipe[1] >= 0) close(ctrl->connect_pipe[1]);
    free(ctrl);
}

int libvchan_fd_for_select(libvchan_t *ctrl) {
    return ctrl->fd;
}

int libvchan_is_open(libvchan_t *ctrl) {
    if (!ctrl || ctrl->fd < 0 || ctrl->open == VCHAN_DISCONNECTED)
        return VCHAN_DISCONNECTED;
    char peek_b;
    ssize_t r = recv(ctrl->fd, &peek_b, 1, MSG_PEEK | MSG_DONTWAIT);
    if (r == 0) {
        ctrl->open = VCHAN_DISCONNECTED;
        return VCHAN_DISCONNECTED;
    }
    if (r < 0 && errno != EAGAIN && errno != EWOULDBLOCK && errno != EINTR) {
        ctrl->open = VCHAN_DISCONNECTED;
        return VCHAN_DISCONNECTED;
    }
    return ctrl->open;
}

int libvchan_data_ready(libvchan_t *ctrl) {
    if (!ctrl || ctrl->fd < 0) return 0;
    struct pollfd pfd = { .fd = ctrl->fd, .events = POLLIN };
    if (poll(&pfd, 1, 0) > 0 && (pfd.revents & POLLIN)) {
        char buf[4096];
        ssize_t r = recv(ctrl->fd, buf, sizeof(buf), MSG_PEEK | MSG_DONTWAIT);
        return r > 0 ? (int)r : 0;
    }
    return 0;
}

int libvchan_buffer_space(libvchan_t *ctrl) {
    (void)ctrl;
    return 4096;
}
