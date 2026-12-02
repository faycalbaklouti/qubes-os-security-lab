#define _GNU_SOURCE
#include <stdio.h>
#include <stdlib.h>
#include <stdint.h>
#include <string.h>
#include <stdbool.h>
#include <stdarg.h>
#include <errno.h>
#include <unistd.h>
#include <fcntl.h>
#include <dlfcn.h>
#include <glib.h>
#include <pulse/pulseaudio.h>
#include <pulse/glib-mainloop.h>

static int g_mode = 1;
static int g_iter = 0;
static int g_watch_fd_tracked = -1;
static int g_watch_fd_close_cnt = 0;
static int g_pa_op_alloc_cnt = 0;
static int g_pa_op_unref_cnt = 0;
static int g_fail_qdb_on_iter2 = 0;
static int g_terminate_stream_before_ready_iter2 = 0;
static int g_stop_after_iter = 2;

static int (*real_open)(const char *, int, ...) = NULL;
static int (*real_close)(int) = NULL;
static int (*real_unlink)(const char *) = NULL;

int open(const char *path, int flags, ...) {
    if (!real_open) real_open = dlsym(RTLD_NEXT, "open");
    mode_t mode = 0;
    if (flags & O_CREAT) {
        va_list ap;
        va_start(ap, flags);
        mode = va_arg(ap, mode_t);
        va_end(ap);
    }
    if (strncmp(path, "/var/run/qubes/pacat.", 21) == 0) {
        char buf[256];
        snprintf(buf, sizeof(buf), "/srv/qubes-lab/runs/2026-12-02-mc-hunt/v-m1m2/pacat_test.%d", getpid());
        return real_open(buf, flags, mode);
    }
    return real_open(path, flags, mode);
}

int unlink(const char *path) {
    if (!real_unlink) real_unlink = dlsym(RTLD_NEXT, "unlink");
    if (strncmp(path, "/var/run/qubes/pacat.", 21) == 0) {
        char buf[256];
        snprintf(buf, sizeof(buf), "/srv/qubes-lab/runs/2026-12-02-mc-hunt/v-m1m2/pacat_test.%d", getpid());
        return real_unlink(buf);
    }
    return real_unlink(path);
}

int close(int fd) {
    if (!real_close) real_close = dlsym(RTLD_NEXT, "close");
    if (fd >= 0 && fd == g_watch_fd_tracked) {
        g_watch_fd_close_cnt++;
        int rc = real_close(fd);
        fprintf(stderr, "  [TRACK] close(watch_qdb_fd=%d) #%d -> rc=%d errno=%d (%s)\n",
                fd, g_watch_fd_close_cnt, rc, errno, rc < 0 ? strerror(errno) : "OK");
        return rc;
    }
    return real_close(fd);
}

/* Mock libvchan */
struct libvchan {
    int port;
    int pipefd[2];
    int watchfd[2];
    int state;
    uint8_t buf[4096];
    size_t len;
};

static struct libvchan *g_play_vchan = NULL;
static struct libvchan *g_rec_vchan = NULL;

#define main pacat_orig_main
#include "pacat_src/pacat-simple-vchan.c"
#undef main

/* Helper to push a wake byte */
static void wake_fd(int fd) { char c = 'x'; ssize_t r = write(fd, &c, 1); (void)r; }

libvchan_t *libvchan_client_init_async(int domain, int port, int *watch_fd) {
    (void)domain;
    if (port == QUBES_PA_SINK_VCHAN_PORT) {
        g_iter++;
        fprintf(stderr, "\n=== [HARNESS] Starting main: iteration #%d ===\n", g_iter);
        if (g_iter > g_stop_after_iter) {
            fprintf(stderr, "=== [HARNESS] Reached stop_after_iter=%d cleanly (exiting 0) ===\n", g_stop_after_iter);
            _exit(0);
        }
    }
    struct libvchan *v = calloc(1, sizeof(*v));
    v->port = port;
    if (pipe(v->pipefd) != 0 || pipe(v->watchfd) != 0) abort();
    fcntl(v->pipefd[0], F_SETFL, O_NONBLOCK);
    fcntl(v->watchfd[0], F_SETFL, O_NONBLOCK);
    v->state = VCHAN_WAITING;
    *watch_fd = v->watchfd[0];
    /* Immediately signal watch_fd so async connect completes */
    wake_fd(v->watchfd[1]);
    if (port == QUBES_PA_SINK_VCHAN_PORT) g_play_vchan = v;
    else g_rec_vchan = v;
    return v;
}

int libvchan_client_init_async_finish(libvchan_t *ctrl, bool blocking) {
    (void)blocking;
    char c; (void)read(ctrl->watchfd[0], &c, 1);
    ctrl->state = VCHAN_CONNECTED;
    return 0;
}
int libvchan_wait(libvchan_t *ctrl) {
    char c; (void)read(ctrl->pipefd[0], &c, 1);
    return 0;
}
int libvchan_is_open(libvchan_t *ctrl) { return ctrl ? ctrl->state : 0; }
int libvchan_data_ready(libvchan_t *ctrl) { return ctrl ? (int)ctrl->len : 0; }
int libvchan_buffer_space(libvchan_t *ctrl) { (void)ctrl; return 2048; }
int libvchan_read(libvchan_t *ctrl, void *data, size_t size) {
    size_t n = (size < ctrl->len) ? size : ctrl->len;
    memcpy(data, ctrl->buf, n);
    memmove(ctrl->buf, ctrl->buf + n, ctrl->len - n);
    ctrl->len -= n;
    return (int)n;
}
int libvchan_write(libvchan_t *ctrl, const void *data, size_t size) { (void)ctrl;(void)data; return (int)size; }
int libvchan_fd_for_select(libvchan_t *ctrl) { return ctrl->pipefd[0]; }
void libvchan_close(libvchan_t *ctrl) {
    if (!ctrl) return;
    if (ctrl->pipefd[0] >= 0) close(ctrl->pipefd[0]);
    if (ctrl->pipefd[1] >= 0) close(ctrl->pipefd[1]);
    if (ctrl->watchfd[0] >= 0) close(ctrl->watchfd[0]);
    if (ctrl->watchfd[1] >= 0) close(ctrl->watchfd[1]);
    if (g_play_vchan == ctrl) g_play_vchan = NULL;
    if (g_rec_vchan == ctrl) g_rec_vchan = NULL;
    free(ctrl);
}

/* Mock QubesDB (matches real qubes-core-qubesdb/client/qdb-client.c:312-316 qdb_close!) */
qdb_handle_t qdb_open(const char *vmname) {
    (void)vmname;
    if (g_fail_qdb_on_iter2 && g_iter == 2) {
        fprintf(stderr, "  [MOCK] qdb_open() failing on iteration 2!\n");
        errno = ECONNREFUSED;
        return NULL;
    }
    struct qdb_handle *h = calloc(1, sizeof(*h));
    int p[2];
    if (pipe(p) != 0) abort();
    h->wfd = p[1];
    h->fd = p[0];
    return h;
}
void qdb_close(qdb_handle_t h) {
    if (!h) return;
    if (h->fd >= 0) close(h->fd); if (h->wfd >= 0) close(h->wfd);
    free(h);
}
bool qdb_watch(qdb_handle_t h, const char *path) { (void)path; h->is_watch = 1; return true; }
int qdb_watch_fd(qdb_handle_t h) {
    g_watch_fd_tracked = h->fd;
    g_watch_fd_close_cnt = 0;
    return h->fd;
}
char *qdb_read_watch(qdb_handle_t h) { (void)h; return NULL; }
char *qdb_read(qdb_handle_t h, const char *path, unsigned int *value_len) {
    (void)h; (void)path; (void)value_len;
    errno = ENOENT;
    return NULL;
}
bool qdb_write(qdb_handle_t h, const char *path, const char *value, unsigned int value_len) {
    (void)h; (void)path; (void)value; (void)value_len;
    return true;
}

/* Mock PulseAudio context/stream/operation while keeping REAL pa_glib_mainloop! */
struct pa_context {
    pa_mainloop_api *api;
    pa_context_state_t state;
    pa_context_notify_cb_t state_cb;
    void *state_ud;
    int ref;
};

struct pa_stream {
    pa_context *ctx;
    pa_stream_state_t state;
    pa_stream_notify_cb_t state_cb;
    void *state_ud;
    pa_stream_request_cb_t write_cb;
    void *write_ud;
    int ref;
    int corked;
};

struct pa_operation {
    int ref;
    pa_stream *s;
    pa_stream_success_cb_t cb;
    void *ud;
};

static pa_stream *g_active_play_stream = NULL;
static pa_operation *g_pending_drains[8];
static int g_num_pending_drains = 0;

static gboolean drive_scenario(gpointer data);

pa_context *pa_context_new_with_proplist(pa_mainloop_api *mainloop, const char *name, const pa_proplist *proplist) {
    (void)name; (void)proplist;
    pa_context *c = calloc(1, sizeof(*c));
    c->api = mainloop;
    c->state = PA_CONTEXT_UNCONNECTED;
    c->ref = 1;
    return c;
}
void pa_context_set_state_callback(pa_context *c, pa_context_notify_cb_t cb, void *userdata) {
    c->state_cb = cb; c->state_ud = userdata;
}
pa_context_state_t pa_context_get_state(const pa_context *c) { return c->state; }
int pa_context_errno(const pa_context *c) { (void)c; return PA_ERR_KILLED; }
void pa_context_disconnect(pa_context *c) {
    c->state = PA_CONTEXT_TERMINATED;
    if (c->state_cb) c->state_cb(c, c->state_ud);
}
void pa_context_unref(pa_context *c) {
    if (--c->ref <= 0) free(c);
}
pa_operation *pa_context_drain(pa_context *c, pa_context_notify_cb_t cb, void *userdata) {
    (void)c; (void)cb; (void)userdata;
    return NULL; /* triggers immediate pa_context_disconnect */
}

static gboolean fire_ctx_ready(gpointer data) {
    pa_context *c = data;
    c->state = PA_CONTEXT_READY;
    if (c->state_cb) c->state_cb(c, c->state_ud);
    return G_SOURCE_REMOVE;
}

int pa_context_connect(pa_context *c, const char *server, pa_context_flags_t flags, const pa_spawn_api *api) {
    (void)server; (void)flags; (void)api;
    c->state = PA_CONTEXT_CONNECTING;
    g_idle_add(fire_ctx_ready, c);
    return 0;
}

pa_stream *pa_stream_new_with_proplist(pa_context *c, const char *name, const pa_sample_spec *ss, const pa_channel_map *map, pa_proplist *p) {
    (void)name; (void)ss; (void)map; (void)p;
    pa_stream *s = calloc(1, sizeof(*s));
    s->ctx = c;
    s->state = PA_STREAM_UNCONNECTED;
    s->ref = 1;
    return s;
}
void pa_stream_set_state_callback(pa_stream *p, pa_stream_notify_cb_t cb, void *userdata) { p->state_cb = cb; p->state_ud = userdata; }
void pa_stream_set_write_callback(pa_stream *p, pa_stream_request_cb_t cb, void *userdata) { p->write_cb = cb; p->write_ud = userdata; }
void pa_stream_set_read_callback(pa_stream *p, pa_stream_request_cb_t cb, void *userdata) { (void)p;(void)cb;(void)userdata; }
void pa_stream_set_suspended_callback(pa_stream *p, pa_stream_notify_cb_t cb, void *userdata) { (void)p;(void)cb;(void)userdata; }
void pa_stream_set_moved_callback(pa_stream *p, pa_stream_notify_cb_t cb, void *userdata) { (void)p;(void)cb;(void)userdata; }
void pa_stream_set_underflow_callback(pa_stream *p, pa_stream_notify_cb_t cb, void *userdata) { (void)p;(void)cb;(void)userdata; }
void pa_stream_set_overflow_callback(pa_stream *p, pa_stream_notify_cb_t cb, void *userdata) { (void)p;(void)cb;(void)userdata; }
void pa_stream_set_started_callback(pa_stream *p, pa_stream_notify_cb_t cb, void *userdata) { (void)p;(void)cb;(void)userdata; }
void pa_stream_set_event_callback(pa_stream *p, pa_stream_event_cb_t cb, void *userdata) { (void)p;(void)cb;(void)userdata; }
void pa_stream_set_buffer_attr_callback(pa_stream *p, pa_stream_notify_cb_t cb, void *userdata) { (void)p;(void)cb;(void)userdata; }
pa_stream_state_t pa_stream_get_state(const pa_stream *p) { return p->state; }
pa_context *pa_stream_get_context(const pa_stream *p) { return p->ctx; }
const pa_buffer_attr *pa_stream_get_buffer_attr(pa_stream *s) { (void)s; return &custom_bufattr; }
const pa_sample_spec *pa_stream_get_sample_spec(pa_stream *s) { (void)s; return &sample_spec; }
const pa_channel_map *pa_stream_get_channel_map(pa_stream *s) { (void)s; static pa_channel_map cm; pa_channel_map_init_stereo(&cm); return &cm; }
const char *pa_stream_get_device_name(const pa_stream *s) { (void)s; return "mock-sink"; }
uint32_t pa_stream_get_device_index(const pa_stream *s) { (void)s; return 0; }
int pa_stream_is_suspended(const pa_stream *s) { (void)s; return 0; }
int pa_stream_is_corked(const pa_stream *s) { return s ? s->corked : -1; }
size_t pa_stream_writable_size(const pa_stream *p) { (void)p; return 4096; }
int pa_stream_begin_write(pa_stream *p, void **data, size_t *nbytes) { (void)p; static char buf[4096]; *data = buf; if (*nbytes > 4096) *nbytes = 4096; return 0; }
int pa_stream_write(pa_stream *p, const void *data, size_t nbytes, pa_free_cb_t free_cb, int64_t offset, pa_seek_mode_t seek) { (void)p;(void)data;(void)nbytes;(void)free_cb;(void)offset;(void)seek; return 0; }
int pa_stream_cancel_write(pa_stream *p) { (void)p; return 0; }
int pa_stream_peek(pa_stream *p, const void **data, size_t *nbytes) { (void)p; *data = NULL; *nbytes = 0; return 0; }
int pa_stream_drop(pa_stream *p) { (void)p; return 0; }
int pa_stream_get_latency(pa_stream *p, pa_usec_t *r_usec, int *negative) { (void)p; *r_usec = 0; *negative = 0; return 0; }

int pa_stream_disconnect(pa_stream *s) {
    s->state = PA_STREAM_TERMINATED;
    if (s->state_cb) s->state_cb(s, s->state_ud);
    return 0;
}
void pa_stream_unref(pa_stream *s) {
    if (--s->ref <= 0) {
        if (g_active_play_stream == s) g_active_play_stream = NULL;
        free(s);
    }
}

static gboolean fire_stream_state(gpointer data) {
    pa_stream *s = data;
    if (g_terminate_stream_before_ready_iter2 && g_iter == 2) {
        fprintf(stderr, "  [MOCK] PA server terminates play_stream BEFORE PA_STREAM_READY on iteration 2!\n");
        s->state = PA_STREAM_TERMINATED;
        if (s->state_cb) s->state_cb(s, s->state_ud);
        return G_SOURCE_REMOVE;
    }
    s->state = PA_STREAM_READY;
    if (s->state_cb) s->state_cb(s, s->state_ud);
    g_idle_add(drive_scenario, s);
    return G_SOURCE_REMOVE;
}

int pa_stream_connect_playback(pa_stream *s, const char *dev, const pa_buffer_attr *attr, pa_stream_flags_t flags, const pa_cvolume *volume, pa_stream *sync_stream) {
    (void)dev;(void)attr;(void)flags;(void)volume;(void)sync_stream;
    s->state = PA_STREAM_CREATING;
    g_active_play_stream = s;
    g_idle_add(fire_stream_state, s);
    return 0;
}
int pa_stream_connect_record(pa_stream *s, const char *dev, const pa_buffer_attr *attr, pa_stream_flags_t flags) {
    (void)s;(void)dev;(void)attr;(void)flags; return 0;
}

pa_operation *pa_stream_cork(pa_stream *s, int b, pa_stream_success_cb_t cb, void *userdata) {
    if (s) s->corked = b;
    pa_operation *op = calloc(1, sizeof(*op));
    op->ref = 1; op->s = s; op->cb = cb; op->ud = userdata;
    g_pa_op_alloc_cnt++;
    return op;
}

static gboolean fire_drains(gpointer data) {
    (void)data;
    int n = g_num_pending_drains;
    g_num_pending_drains = 0;
    for (int i = 0; i < n; i++) {
        pa_operation *op = g_pending_drains[i];
        fprintf(stderr, "  [MOCK] Firing drain callback #%d/%d (s=%p)\n", i + 1, n, (void *)op->s);
        if (op->cb) op->cb(op->s, 1, op->ud);
        pa_operation_unref(op);
    }
    return G_SOURCE_REMOVE;
}

pa_operation *pa_stream_drain(pa_stream *s, pa_stream_success_cb_t cb, void *userdata) {
    pa_operation *op = calloc(1, sizeof(*op));
    op->ref = 2; /* 1 for caller, 1 for mock queue */
    op->s = s; op->cb = cb; op->ud = userdata;
    s->ref++;
    g_pa_op_alloc_cnt++;
    if (g_num_pending_drains < 8) {
        g_pending_drains[g_num_pending_drains++] = op;
        if (g_num_pending_drains == 1)
            g_timeout_add(50, fire_drains, NULL);
    }
    return op;
}

void pa_operation_unref(pa_operation *o) {
    if (!o) return;
    if (--o->ref <= 0) {
        g_pa_op_unref_cnt++;
        if (o->s) pa_stream_unref(o->s);
        free(o);
    }
}

static gboolean drive_scenario(gpointer data) {
    (void)data;
    if (g_mode == 1 || g_mode == 2 || g_mode == 3 || g_mode == 4) {
        /* Guest closes rec_ctrl -> triggers quit(u, 0) -> control_cleanup -> goto main */
        fprintf(stderr, "  [GUEST] Closing rec_ctrl (port 4714) on iter %d\n", g_iter);
        g_rec_vchan->state = VCHAN_DISCONNECTED;
        wake_fd(g_rec_vchan->pipefd[1]);
    } else if (g_mode == 5) {
        /* Guest spams 100 QUBES_PA_SINK_UNCORK_CMD messages on rec_ctrl, then closes rec_ctrl */
        uint32_t cmd = QUBES_PA_SINK_UNCORK_CMD;
        for (int i = 0; i < 100; i++) {
            memcpy(g_rec_vchan->buf + g_rec_vchan->len, &cmd, sizeof(cmd));
            g_rec_vchan->len += sizeof(cmd);
        }
        wake_fd(g_rec_vchan->pipefd[1]);
        /* Schedule close after processing */
        g_timeout_add(20, (GSourceFunc)({
            gboolean fn(gpointer p) {
                (void)p;
                fprintf(stderr, "  [CHECK] pa_operation alloc=%d unref=%d LEAKED=%d\n",
                        g_pa_op_alloc_cnt, g_pa_op_unref_cnt, g_pa_op_alloc_cnt - g_pa_op_unref_cnt);
                _exit(0);
            }
            fn;
        }), NULL);
    } else if (g_mode == 6) {
        /* Guest closes play_ctrl and sends TWO evtchn wakeups before drain completes! */
        fprintf(stderr, "  [GUEST] Closing play_ctrl and sending 2 evtchn wakeups\n");
        g_play_vchan->state = VCHAN_DISCONNECTED;
        wake_fd(g_play_vchan->pipefd[1]);
        wake_fd(g_play_vchan->pipefd[1]);
    }
    return G_SOURCE_REMOVE;
}

int main(int argc, char **argv) {
    g_mode = (argc > 1) ? atoi(argv[1]) : 1;
    real_open = dlsym(RTLD_NEXT, "open");
    real_close = dlsym(RTLD_NEXT, "close");
    real_unlink = dlsym(RTLD_NEXT, "unlink");

    if (g_mode == 1) {
        fprintf(stderr, "[M2-02 mode 1] Guest disconnect -> control_cleanup() FD double-close\n");
        g_stop_after_iter = 1;
    } else if (g_mode == 2) {
        fprintf(stderr, "[M2-02 mode 2] Guest-only disconnect/reconnect 3 iterations (healthy PA + QubesDB)\n");
        g_stop_after_iter = 3;
    } else if (g_mode == 3) {
        fprintf(stderr, "[M2-02 mode 3] Iter 1 guest disconnect -> goto main -> Iter 2 setup_control failure -> double-free\n");
        g_fail_qdb_on_iter2 = 1;
        g_stop_after_iter = 2;
    } else if (g_mode == 4) {
        fprintf(stderr, "[M2-02 mode 4] Iter 1 guest disconnect -> goto main -> Iter 2 PA_STREAM_TERMINATED before READY -> play_stdio_event UAF\n");
        g_terminate_stream_before_ready_iter2 = 1;
        g_stop_after_iter = 2;
    } else if (g_mode == 5) {
        fprintf(stderr, "[M2-02 mode 5] Guest-only 100x QUBES_PA_SINK_UNCORK_CMD -> pa_operation* heap leak\n");
        g_stop_after_iter = 1;
    } else if (g_mode == 6) {
        fprintf(stderr, "[M2-02 mode 6] Guest-only play_ctrl EOF x2 wakeups -> duplicate start_drain -> assert(s == u->play_stream) abort\n");
        g_stop_after_iter = 1;
    }

    char *fake_argv[] = { "pacat-simple-vchan", "2", "testvm", NULL };
    return pacat_orig_main(3, fake_argv);
}
