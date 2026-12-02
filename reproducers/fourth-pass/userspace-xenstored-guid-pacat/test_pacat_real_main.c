/*
 * Defensive ASan/UBSan test driving REAL pacat_main() through its
 * quit: -> goto main; reconnect loop with real libpulse-mainloop-glib.
 */
#define _GNU_SOURCE
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <unistd.h>
#include <fcntl.h>
#include <sys/wait.h>

#define main pacat_main
#include "pacat-simple-vchan.c"
#undef main

static int test_mode = 0; /* 1=stale play_stdio_event UAF, 2=qdb_open fail double-free, 3=double-drain */
static int iteration = 0;
static int play_pipe[2] = {-1, -1};
static int rec_pipe[2] = {-1, -1};
static int play_state = VCHAN_WAITING, rec_state = VCHAN_WAITING;
static int double_close_count = 0;

/* Saved PA callbacks */
static pa_context_notify_cb_t saved_ctx_cb = NULL;
static void *saved_ctx_ud = NULL;
static pa_context_state_t cur_ctx_state = PA_CONTEXT_UNCONNECTED;

static pa_stream_notify_cb_t saved_play_stream_cb = NULL;
static void *saved_play_stream_ud = NULL;
static pa_stream_state_t cur_play_stream_state = PA_STREAM_UNCONNECTED;
static pa_stream *cur_play_stream = NULL;

static pa_stream_success_cb_t drain_cbs[4];
static void *drain_uds[4];
static int drain_count = 0;

/* ---- vchan stubs ---- */
int libvchan_wait(libvchan_t *ctrl) {
    char b;
    int fd = libvchan_fd_for_select(ctrl);
    if (fd >= 0) { ssize_t r = read(fd, &b, 1); (void)r; }
    return 0;
}
int libvchan_is_open(libvchan_t *ctrl) {
    if ((uintptr_t)ctrl == 1) return play_state;
    if ((uintptr_t)ctrl == 2) return rec_state;
    return VCHAN_DISCONNECTED;
}
int libvchan_data_ready(libvchan_t *ctrl) { (void)ctrl; return 0; }
int libvchan_read(libvchan_t *ctrl, void *data, size_t size) { (void)ctrl; (void)data; (void)size; return 0; }
int libvchan_write(libvchan_t *ctrl, const void *data, size_t size) { (void)ctrl; (void)data; return (int)size; }
int libvchan_buffer_space(libvchan_t *ctrl) { (void)ctrl; return 4096; }
int libvchan_fd_for_select(libvchan_t *ctrl) {
    if ((uintptr_t)ctrl == 1) return play_pipe[0];
    if ((uintptr_t)ctrl == 2) return rec_pipe[0];
    return -1;
}
void libvchan_close(libvchan_t *ctrl) { (void)ctrl; }
libvchan_t *libvchan_client_init_async(int domain, int port, EVTCHN *watch_fd) {
    (void)domain;
    if (port == QUBES_PA_SINK_VCHAN_PORT) {
        iteration++;
        play_state = VCHAN_WAITING;
        rec_state = VCHAN_WAITING;
        if (play_pipe[0] >= 0) { close(play_pipe[0]); close(play_pipe[1]); }
        if (rec_pipe[0] >= 0) { close(rec_pipe[0]); close(rec_pipe[1]); }
        if (pipe2(play_pipe, O_NONBLOCK) != 0 || pipe2(rec_pipe, O_NONBLOCK) != 0) abort();
        ssize_t r1 = write(play_pipe[1], "1", 1); (void)r1;
        ssize_t r2 = write(rec_pipe[1], "1", 1); (void)r2;
        *watch_fd = play_pipe[0];
        return (libvchan_t *)(uintptr_t)1;
    }
    *watch_fd = rec_pipe[0];
    return (libvchan_t *)(uintptr_t)2;
}
int libvchan_client_init_async_finish(libvchan_t *ctrl, bool blocking) {
    (void)blocking;
    libvchan_wait(ctrl);
    if ((uintptr_t)ctrl == 1) play_state = VCHAN_CONNECTED;
    if ((uintptr_t)ctrl == 2) rec_state = VCHAN_CONNECTED;
    return 0;
}

/* ---- QubesDB stubs (keep write-end open so watch fd never spins on POLLHUP) ---- */
struct fake_qdb { int fd; int wfd; };
qdb_handle_t qdb_open(char *vmname) {
    (void)vmname;
    if (test_mode == 2 && iteration >= 2) return NULL;
    struct fake_qdb *h = calloc(1, sizeof(*h));
    int p[2];
    if (pipe2(p, O_NONBLOCK) == 0) { h->fd = p[0]; h->wfd = p[1]; }
    else { h->fd = -1; h->wfd = -1; }
    return (qdb_handle_t)h;
}
void qdb_close(qdb_handle_t h) {
    struct fake_qdb *fh = (struct fake_qdb *)h;
    if (fh->fd >= 0) {
        if (close(fh->fd) < 0 && errno == EBADF) double_close_count++;
    }
    if (fh->wfd >= 0) close(fh->wfd);
    free(fh);
}
char *qdb_read(qdb_handle_t h, char *path, unsigned int *len) { (void)h; (void)path; (void)len; errno = ENOENT; return NULL; }
int qdb_write(qdb_handle_t h, char *path, char *value, unsigned int len) { (void)h; (void)path; (void)value; (void)len; return 1; }
int qdb_watch(qdb_handle_t h, char *path) { (void)h; (void)path; return 1; }
int qdb_watch_fd(qdb_handle_t h) { return ((struct fake_qdb *)h)->fd; }
char *qdb_read_watch(qdb_handle_t h) { (void)h; return NULL; }

/* ---- wrapped PA functions ---- */
static gboolean drive_state_machine(gpointer data) {
    (void)data;
    struct userdata *u = (struct userdata *)saved_ctx_ud;
    if (test_mode == 1) {
        if (iteration == 1) {
            cur_ctx_state = PA_CONTEXT_READY;
            saved_ctx_cb(u->context, saved_ctx_ud);
            cur_play_stream_state = PA_STREAM_READY;
            saved_play_stream_cb(cur_play_stream, saved_play_stream_ud);
            /* Guest disconnects rec_ctrl -> quit(u, 0) -> quit: -> goto main; */
            rec_state = VCHAN_DISCONNECTED;
            ssize_t r = write(rec_pipe[1], "x", 1); (void)r;
        } else if (iteration == 2) {
            cur_ctx_state = PA_CONTEXT_READY;
            saved_ctx_cb(u->context, saved_ctx_ud);
            /* Play stream terminates before PA_STREAM_READY -> stream_state_callback
             * sees stale u->play_stdio_event from freed m1 and calls glib_io_free -> UAF! */
            cur_play_stream_state = PA_STREAM_TERMINATED;
            saved_play_stream_cb(cur_play_stream, saved_play_stream_ud);
            quit(u, 1);
        }
    } else if (test_mode == 2) {
        if (iteration == 1) {
            cur_ctx_state = PA_CONTEXT_READY;
            saved_ctx_cb(u->context, saved_ctx_ud);
            rec_state = VCHAN_DISCONNECTED;
            ssize_t r = write(rec_pipe[1], "x", 1); (void)r;
        } else {
            quit(u, 1);
        }
    } else if (test_mode == 3) {
        cur_ctx_state = PA_CONTEXT_READY;
        saved_ctx_cb(u->context, saved_ctx_ud);
        cur_play_stream_state = PA_STREAM_READY;
        saved_play_stream_cb(cur_play_stream, saved_play_stream_ud);
        play_state = VCHAN_DISCONNECTED;
        /* Fire vchan_play_callback twice while drain is in flight */
        vchan_play_callback(u->mainloop_api, u->play_stdio_event, play_pipe[0], PA_IO_EVENT_INPUT, u);
        if (u->play_stdio_event) {
            vchan_play_callback(u->mainloop_api, u->play_stdio_event, play_pipe[0], PA_IO_EVENT_INPUT, u);
        }
        for (int i = 0; i < drain_count; i++) {
            drain_cbs[i](cur_play_stream, i == 0 ? 1 : 0, drain_uds[i]);
        }
        quit(u, 1);
    }
    return G_SOURCE_REMOVE;
}

pa_context *__wrap_pa_context_new_with_proplist(pa_mainloop_api *api, const char *name, const pa_proplist *pl) {
    (void)api; (void)name; (void)pl;
    return (pa_context *)malloc(16);
}
void __wrap_pa_context_set_state_callback(pa_context *c, pa_context_notify_cb_t cb, void *userdata) {
    (void)c; saved_ctx_cb = cb; saved_ctx_ud = userdata;
}
int __wrap_pa_context_connect(pa_context *c, const char *server, pa_context_flags_t flags, const pa_spawn_api *api) {
    (void)c; (void)server; (void)flags; (void)api;
    g_idle_add(drive_state_machine, NULL);
    return 0;
}
pa_context_state_t __wrap_pa_context_get_state(const pa_context *c) { (void)c; return cur_ctx_state; }
void __wrap_pa_context_disconnect(pa_context *c) {
    if (saved_ctx_cb) {
        cur_ctx_state = PA_CONTEXT_TERMINATED;
        saved_ctx_cb(c, saved_ctx_ud);
    }
}
void __wrap_pa_context_unref(pa_context *c) { free(c); }
pa_operation *__wrap_pa_context_drain(pa_context *c, pa_context_notify_cb_t cb, void *ud) {
    (void)c; (void)cb; (void)ud; return NULL;
}
pa_stream *__wrap_pa_stream_new_with_proplist(pa_context *c, const char *n, const pa_sample_spec *ss, const pa_channel_map *map, pa_proplist *p) {
    (void)c; (void)n; (void)ss; (void)map; (void)p;
    cur_play_stream = (pa_stream *)malloc(16);
    return cur_play_stream;
}
void __wrap_pa_stream_set_state_callback(pa_stream *s, pa_stream_notify_cb_t cb, void *ud) {
    (void)s; saved_play_stream_cb = cb; saved_play_stream_ud = ud;
}
void __wrap_pa_stream_set_write_callback(pa_stream *s, pa_stream_request_cb_t cb, void *ud) { (void)s; (void)cb; (void)ud; }
void __wrap_pa_stream_set_suspended_callback(pa_stream *s, pa_stream_notify_cb_t cb, void *ud) { (void)s; (void)cb; (void)ud; }
void __wrap_pa_stream_set_moved_callback(pa_stream *s, pa_stream_notify_cb_t cb, void *ud) { (void)s; (void)cb; (void)ud; }
void __wrap_pa_stream_set_underflow_callback(pa_stream *s, pa_stream_notify_cb_t cb, void *ud) { (void)s; (void)cb; (void)ud; }
void __wrap_pa_stream_set_overflow_callback(pa_stream *s, pa_stream_notify_cb_t cb, void *ud) { (void)s; (void)cb; (void)ud; }
void __wrap_pa_stream_set_started_callback(pa_stream *s, pa_stream_notify_cb_t cb, void *ud) { (void)s; (void)cb; (void)ud; }
void __wrap_pa_stream_set_event_callback(pa_stream *s, pa_stream_event_cb_t cb, void *ud) { (void)s; (void)cb; (void)ud; }
void __wrap_pa_stream_set_buffer_attr_callback(pa_stream *s, pa_stream_notify_cb_t cb, void *ud) { (void)s; (void)cb; (void)ud; }
int __wrap_pa_stream_connect_playback(pa_stream *s, const char *dev, const pa_buffer_attr *attr, pa_stream_flags_t f, const pa_cvolume *v, pa_stream *sync) {
    (void)s; (void)dev; (void)attr; (void)f; (void)v; (void)sync; return 0;
}
pa_stream_state_t __wrap_pa_stream_get_state(const pa_stream *s) { (void)s; return cur_play_stream_state; }
int __wrap_pa_stream_disconnect(pa_stream *s) {
    cur_play_stream_state = PA_STREAM_TERMINATED;
    if (saved_play_stream_cb) saved_play_stream_cb(s, saved_play_stream_ud);
    return 0;
}
void __wrap_pa_stream_unref(pa_stream *s) { free(s); }
pa_operation *__wrap_pa_stream_drain(pa_stream *s, pa_stream_success_cb_t cb, void *ud) {
    (void)s;
    if (drain_count < 4) {
        drain_cbs[drain_count] = cb;
        drain_uds[drain_count] = ud;
        drain_count++;
    }
    return (pa_operation *)malloc(8);
}
void __wrap_pa_operation_unref(pa_operation *o) { free(o); }
pa_context *__wrap_pa_stream_get_context(const pa_stream *s) { (void)s; return (pa_context *)(uintptr_t)0x100; }
int __wrap_pa_context_errno(const pa_context *c) { (void)c; return 0; }
const pa_buffer_attr *__wrap_pa_stream_get_buffer_attr(pa_stream *s) { (void)s; return NULL; }
const pa_sample_spec *__wrap_pa_stream_get_sample_spec(pa_stream *s) { (void)s; return &sample_spec; }
const pa_channel_map *__wrap_pa_stream_get_channel_map(pa_stream *s) { (void)s; static pa_channel_map cm; pa_channel_map_init_stereo(&cm); return &cm; }
const char *__wrap_pa_stream_get_device_name(const pa_stream *s) { (void)s; return "mock"; }
uint32_t __wrap_pa_stream_get_device_index(const pa_stream *s) { (void)s; return 0; }
int __wrap_pa_stream_is_suspended(const pa_stream *s) { (void)s; return 0; }

int __wrap_asprintf(char **strp, const char *fmt, ...) {
    va_list ap;
    va_start(ap, fmt);
    if (strcmp(fmt, "/var/run/qubes/pacat.%d") == 0) {
        int domid = va_arg(ap, int);
        va_end(ap);
        *strp = malloc(64);
        return snprintf(*strp, 64, "/tmp/pacat-test-%d-%d.pid", domid, getpid());
    }
    int r = vasprintf(strp, fmt, ap);
    va_end(ap);
    return r;
}

static void run_mode(int mode, const char *label) {
    pid_t pid = fork();
    if (pid == 0) {
        alarm(5);
        test_mode = mode;
        char *argv[] = {"pacat-simple-vchan", "42", "personal", NULL};
        int rc = pacat_main(3, argv);
        fprintf(stderr, "[%s] returned rc=%d double_close=%d\n", label, rc, double_close_count);
        _exit(rc);
    }
    int status = 0;
    waitpid(pid, &status, 0);
    fprintf(stderr, "=== %s: exited=%d code=%d sig=%d ===\n",
            label, WIFEXITED(status), WIFEXITED(status) ? WEXITSTATUS(status) : -1,
            WIFSIGNALED(status) ? WTERMSIG(status) : 0);
}

int main(void) {
    run_mode(1, "mode1_real_main_reconnect_play_stdio_uaf");
    run_mode(2, "mode2_real_main_reconnect_qdb_double_free");
    run_mode(3, "mode3_real_main_double_start_drain");
    return 0;
}
