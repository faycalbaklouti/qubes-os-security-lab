/*
 * libvchan_close() with a full user event pipe.
 *
 * Build next to the library sources and run with VCHAN_SOCKET_DIR set to a
 * scratch directory:
 *
 *   gcc -g -Wall -Wextra -Werror -pthread -fsanitize=address,undefined \
 *       -I vchan vchan_socket_close_harness.c vchan/init.c vchan/io.c \
 *       vchan/ring.c vchan/socket.c -o harness
 */
#define _GNU_SOURCE
#include <errno.h>
#include <fcntl.h>
#include <stdio.h>
#include <stdlib.h>
#include <unistd.h>
#include "libvchan.h"
#include "libvchan_private.h"

static int is_open(int fd) {
    return fcntl(fd, F_GETFD) != -1;
}

int main(void) {
    /* Nobody connects, so the thread never reads the user event pipe. */
    libvchan_t *server = libvchan_server_init(0, 9201, 1024, 1024);
    if (!server) {
        fprintf(stderr, "libvchan_server_init failed\n");
        return 2;
    }

    char fill[4096] = {0};
    while (write(server->user_event_pipe[1], fill, sizeof(fill)) > 0)
        ;
    if (errno != EAGAIN) {
        fprintf(stderr, "the pipe did not fill up\n");
        return 2;
    }

    int user_pipe[2] = {server->user_event_pipe[0], server->user_event_pipe[1]};
    int socket_pipe[2] = {server->socket_event_pipe[0], server->socket_event_pipe[1]};
    int listen_fd = server->socket_fd;

    libvchan_close(server);

    int leaked = is_open(user_pipe[0]) + is_open(user_pipe[1]) +
                 is_open(socket_pipe[0]) + is_open(socket_pipe[1]) +
                 is_open(listen_fd);
    if (leaked) {
        printf("FAIL: libvchan_close() left %d descriptors open\n", leaked);
        return 1;
    }
    printf("OK: libvchan_close() released everything\n");
    return 0;
}
