#include <errno.h>
#include <limits.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <sys/wait.h>
#include <unistd.h>

#include <qubesdb.h>
#include "qubesdb_internal.h"

extern void *__real_malloc(size_t size);
static int g_fail_malloc = 0;
static int g_malloc_calls = 0;

void *__wrap_malloc(size_t size) {
    if (g_fail_malloc) {
        errno = ENOMEM;
        return NULL;
    }
    g_malloc_calls++;
    return __real_malloc(size);
}

static char g_rx_buf[256];
static int g_rx_len = 0;
static int g_rx_pos = 0;

int libvchan_data_ready(libvchan_t *ctrl) {
    (void)ctrl;
    return g_rx_len - g_rx_pos;
}

int libvchan_recv(libvchan_t *ctrl, void *data, size_t size) {
    (void)ctrl;
    if ((int)size > g_rx_len - g_rx_pos)
        return -1;
    memcpy(data, g_rx_buf + g_rx_pos, size);
    g_rx_pos += (int)size;
    return (int)size;
}

int libvchan_buffer_space(libvchan_t *ctrl) {
    (void)ctrl;
    return 0;
}

int libvchan_write(libvchan_t *ctrl, const void *data, size_t size) {
    (void)ctrl;
    (void)data;
    (void)size;
    return 0;
}

void libvchan_close(libvchan_t *ctrl) {
    (void)ctrl;
}

int main(void) {
    struct db_daemon_data d;
    memset(&d, 0, sizeof(d));
    d.vchan = (libvchan_t *)0x1;
    d.remote_connected = 1;
    d.db = qubesdb_init(NULL);
    d.vchan_buffer = buffer_create();
    d.vchan_pending_hdr.type = QDB_INVALID_CMD;

    printf("=== Q44-G-0055-02: qubesdb d->vchan_buffer unbounded growth, ignored OOM, signed int overflow ===\n");

    struct qdb_hdr req;
    memset(&req, 0, sizeof(req));
    req.type = QDB_CMD_RM;
    strcpy(req.path, "/x");
    req.data_len = 0;

    int reallocs = 0;
    int prev_buf_size = d.vchan_buffer->buffer_size;
    int total_copied_bytes = 0;
    const int N = 2000;
    for (int i = 0; i < N; i++) {
        memcpy(g_rx_buf, &req, sizeof(req));
        g_rx_len = (int)sizeof(req);
        g_rx_pos = 0;
        int rc = handle_vchan_data(&d);
        if (rc != 1) {
            printf("UNEXPECTED handle_vchan_data rc=%d at i=%d\n", rc, i);
            return 1;
        }
        if (d.vchan_buffer->buffer_size != prev_buf_size) {
            reallocs++;
            total_copied_bytes += d.vchan_buffer->data_count;
            prev_buf_size = d.vchan_buffer->buffer_size;
        }
    }

    int db_entries = 0;
    for (struct qubesdb_entry *e = d.db->entries->next; e != d.db->entries; e = e->next)
        db_entries++;

    printf("[TEST A: RM flood with paused RX] requests=%d db_entries=%d vchan_buffer.data_count=%d buffer_size=%d linear_reallocs=%d cumulative_copied_bytes=%d\n",
           N, db_entries, d.vchan_buffer->data_count, d.vchan_buffer->buffer_size, reallocs, total_copied_bytes);

    int before_oom_count = d.vchan_buffer->data_count;
    int pad_to_edge = d.vchan_buffer->buffer_size - d.vchan_buffer->data_count;
    if (pad_to_edge > 0) {
        char *pad = calloc(1, (size_t)pad_to_edge);
        buffer_append(d.vchan_buffer, pad, pad_to_edge);
        free(pad);
        before_oom_count = d.vchan_buffer->data_count;
    }

    g_fail_malloc = 1;
    int wrc = write_vchan_or_client(&d, NULL, (char *)&req, (int)sizeof(req));
    g_fail_malloc = 0;
    int after_oom_count = d.vchan_buffer->data_count;
    printf("[TEST B: ignored buffer_append OOM] write_vchan_or_client_ret=%d (1=claimed success) data_count_before=%d data_count_after=%d (frame_dropped=%d)\n",
           wrc, before_oom_count, after_oom_count, before_oom_count == after_oom_count);

    fflush(stdout);
    pid_t pid = fork();
    int ubsan_hit = 0;
    if (pid == 0) {
        struct buffer b;
        char dummy[128];
        b.buffer = dummy;
        b.buffer_size = INT_MAX;
        b.data_offset = INT_MAX - 10;
        b.data_count = 0;
        buffer_append(&b, (char *)&req, (int)sizeof(req));
        _exit(0);
    } else if (pid > 0) {
        int status = 0;
        waitpid(pid, &status, 0);
        if (WIFEXITED(status) && WEXITSTATUS(status) != 0)
            ubsan_hit = 1;
        if (WIFSIGNALED(status))
            ubsan_hit = 1;
        printf("[TEST C: UBSan signed int overflow at buffer.c:63] child_exited=%d exit_code=%d signaled=%d ubsan_detected=%d\n",
               WIFEXITED(status), WIFEXITED(status) ? WEXITSTATUS(status) : -1,
               WIFSIGNALED(status) ? WTERMSIG(status) : 0, ubsan_hit);
    }

    buffer_free(d.vchan_buffer);
    qubesdb_destroy(d.db);

    int ok = (db_entries == 0 && d.vchan_buffer != NULL && reallocs > 10 &&
              wrc == 1 && before_oom_count == after_oom_count && ubsan_hit == 1);
    printf("RESULT: %s\n", ok ? "REPRODUCED" : "FAILED");
    return ok ? 0 : 1;
}
