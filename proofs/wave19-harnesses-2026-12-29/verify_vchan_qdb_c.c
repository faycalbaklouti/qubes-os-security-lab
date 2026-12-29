#define _GNU_SOURCE 1
#include <assert.h>
#include <errno.h>
#include <fcntl.h>
#include <poll.h>
#include <pthread.h>
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <time.h>
#include <unistd.h>

#include "libvchan.h"
#include "libvchan_private.h"
#include "qubesdb.h"

struct zero_write_ctx {
    libvchan_t *ctrl;
    volatile int started;
    volatile int finished;
    int ret;
};

static void *qubesdb_nonblock_zero_write_thread(void *arg)
{
    struct zero_write_ctx *ctx = arg;
    char dummy = 'A';
    ctx->started = 1;
    ctx->ret = libvchan_write(ctx->ctrl, &dummy, 0);
    ctx->finished = 1;
    return NULL;
}

int main(void)
{
    uint8_t backing_read[4096];
    uint8_t backing_write[4096];
    memset(backing_read, 0, sizeof(backing_read));
    memset(backing_write, 0x41, sizeof(backing_write));

    libvchan_t ctrl;
    memset(&ctrl, 0, sizeof(ctrl));
    assert(pthread_mutex_init(&ctrl.mutex, NULL) == 0);
    assert(pipe2(ctrl.user_event_pipe, O_NONBLOCK | O_CLOEXEC) == 0);
    assert(pipe2(ctrl.socket_event_pipe, O_NONBLOCK | O_CLOEXEC) == 0);

    ctrl.state = VCHAN_CONNECTED;
    ctrl.read_ring.data = backing_read;
    ctrl.read_ring.size = sizeof(backing_read);
    ctrl.read_ring.start = 0;
    ctrl.read_ring.count = 0;

    ctrl.write_ring.data = backing_write;
    ctrl.write_ring.size = sizeof(backing_write);
    ctrl.write_ring.start = 0;
    ctrl.write_ring.count = sizeof(backing_write);

    assert(libvchan_buffer_space(&ctrl) == 0);

    struct zero_write_ctx ctx = { .ctrl = &ctrl, .started = 0, .finished = 0, .ret = -99 };
    pthread_t th;
    assert(pthread_create(&th, NULL, qubesdb_nonblock_zero_write_thread, &ctx) == 0);

    struct pollfd pfd = { .fd = ctrl.user_event_pipe[0], .events = POLLIN, .revents = 0 };
    int prc = poll(&pfd, 1, 50);
    assert(prc == 0);
    assert(ctx.started == 1 && ctx.finished == 0);

    pthread_mutex_lock(&ctrl.mutex);
    ctrl.write_ring.count -= 1;
    pthread_mutex_unlock(&ctrl.mutex);
    uint8_t wake = 0;
    assert(write(ctrl.socket_event_pipe[1], &wake, 1) == 1);

    assert(pthread_join(th, NULL) == 0);
    assert(ctx.finished == 1 && ctx.ret == 0);

    close(ctrl.user_event_pipe[0]);
    close(ctrl.user_event_pipe[1]);
    close(ctrl.socket_event_pipe[0]);
    close(ctrl.socket_event_pipe[1]);
    pthread_mutex_destroy(&ctrl.mutex);

    assert(sizeof(struct qdb_hdr) == 72);
    printf("[PASS] C3 (W19-3-06 & W19-3-CLEAN-04): libvchan-socket libvchan_write(..., 0) blocks when ring is full, deadlocking qubesdb vchan_write_nonblock()\n");
    return 0;
}
