#include "h_internal.h"

#include <errno.h>
#include <poll.h>
#include <signal.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <unistd.h>

#define H_MAX_FDS      128
#define H_MAX_TIMERS   256
#define H_MAX_DEFERRED 256
#define H_ETIMES_WALK_LIMIT 64

typedef struct h_fd_reg {
    bool active;
    uint64_t seq;
    int fd;
    short events;
    void *for_libxl;
} h_fd_reg;

typedef struct h_timer_reg {
    bool active;
    uint64_t seq;
    int64_t abs_us;
    void *for_libxl;
} h_timer_reg;

typedef struct h_deferred_item {
    bool active;
    uint64_t seq;
    int64_t due_us;
    h_deferred_fn fn;
    void *arg;
} h_deferred_item;

static h_fd_reg g_fds[H_MAX_FDS];
static h_timer_reg g_timers[H_MAX_TIMERS];
static h_deferred_item g_deferred[H_MAX_DEFERRED];
static uint64_t g_next_seq = 1;
static h_loop_stats g_stats;

static void sigalrm_handler(int sig)
{
    (void)sig;
    const char msg[] = "HANG\n";
    ssize_t r = write(STDERR_FILENO, msg, sizeof(msg) - 1);
    (void)r;
    _exit(124);
}

void h_unexpected_call(const char *name)
{
    fprintf(stderr, "UNEXPECTED_STUB_CALL: %s\n", name ? name : "(null)");
    fflush(stderr);
    abort();
}

void h_loop_install_alarm(unsigned int seconds)
{
    struct sigaction sa;
    memset(&sa, 0, sizeof(sa));
    sa.sa_handler = sigalrm_handler;
    sigemptyset(&sa.sa_mask);
    sa.sa_flags = 0;
    sigaction(SIGALRM, &sa, NULL);
    alarm(seconds);
}

void h_loop_reset(void)
{
    memset(g_fds, 0, sizeof(g_fds));
    memset(g_timers, 0, sizeof(g_timers));
    memset(g_deferred, 0, sizeof(g_deferred));
    memset(&g_stats, 0, sizeof(g_stats));
    g_next_seq = 1;
}

void h_loop_init(void)
{
    h_loop_reset();
    h_time_init();
}

static int hook_fd_register(void *user, int fd, void **for_app_reg_out,
                            short events, void *for_libxl)
{
    (void)user;
    for (int i = 0; i < H_MAX_FDS; i++) {
        if (!g_fds[i].active) {
            g_fds[i].active = true;
            g_fds[i].seq = g_next_seq++;
            g_fds[i].fd = fd;
            g_fds[i].events = events;
            g_fds[i].for_libxl = for_libxl;
            *for_app_reg_out = &g_fds[i];
            return 0;
        }
    }
    fprintf(stderr, "h_loop: H_MAX_FDS exceeded\n");
    abort();
}

static int hook_fd_modify(void *user, int fd, void **for_app_reg_update,
                          short events)
{
    (void)user;
    h_fd_reg *reg = (h_fd_reg *)(*for_app_reg_update);
    if (!reg || !reg->active || reg->fd != fd) {
        fprintf(stderr, "h_loop: invalid fd_modify reg=%p fd=%d\n", (void *)reg, fd);
        abort();
    }
    reg->events = events;
    return 0;
}

static void hook_fd_deregister(void *user, int fd, void *for_app_reg)
{
    (void)user;
    h_fd_reg *reg = (h_fd_reg *)for_app_reg;
    if (!reg || !reg->active || reg->fd != fd) {
        fprintf(stderr, "h_loop: invalid fd_deregister reg=%p fd=%d\n", (void *)reg, fd);
        abort();
    }
    reg->active = false;
    reg->fd = -1;
    reg->events = 0;
    reg->for_libxl = NULL;
}

static int hook_timeout_register(void *user, void **for_app_reg_out,
                                 struct timeval abs, void *for_libxl)
{
    (void)user;
    for (int i = 0; i < H_MAX_TIMERS; i++) {
        if (!g_timers[i].active) {
            g_timers[i].active = true;
            g_timers[i].seq = g_next_seq++;
            g_timers[i].abs_us = h_tv_to_us(&abs);
            g_timers[i].for_libxl = for_libxl;
            *for_app_reg_out = &g_timers[i];
            return 0;
        }
    }
    fprintf(stderr, "h_loop: H_MAX_TIMERS exceeded\n");
    abort();
}

static int hook_timeout_modify(void *user, void **for_app_reg_update,
                               struct timeval abs)
{
    (void)user;
    h_timer_reg *reg = (h_timer_reg *)(*for_app_reg_update);
    if (!reg || !reg->active) {
        fprintf(stderr, "h_loop: invalid timeout_modify reg=%p\n", (void *)reg);
        abort();
    }
    reg->abs_us = h_tv_to_us(&abs);
    return 0;
}

static void hook_timeout_deregister(void *user, void *for_app_reg)
{
    (void)user;
    h_timer_reg *reg = (h_timer_reg *)for_app_reg;
    if (!reg || !reg->active) {
        fprintf(stderr, "h_loop: invalid timeout_deregister reg=%p\n", (void *)reg);
        abort();
    }
    reg->active = false;
    reg->for_libxl = NULL;
}

static const libxl_osevent_hooks g_osevent_hooks = {
    .fd_register = hook_fd_register,
    .fd_modify = hook_fd_modify,
    .fd_deregister = hook_fd_deregister,
    .timeout_register = hook_timeout_register,
    .timeout_modify = hook_timeout_modify,
    .timeout_deregister = hook_timeout_deregister,
};

void h_loop_register_libxl(libxl_ctx *ctx)
{
    h_osevent_register(ctx, &g_osevent_hooks, NULL);
}

void h_loop_schedule_deferred_ms(int64_t delay_ms, h_deferred_fn fn, void *arg)
{
    if (delay_ms < 0)
        delay_ms = 0;
    for (int i = 0; i < H_MAX_DEFERRED; i++) {
        if (!g_deferred[i].active) {
            g_deferred[i].active = true;
            g_deferred[i].seq = g_next_seq++;
            g_deferred[i].due_us = h_time_now_us() + delay_ms * 1000LL;
            g_deferred[i].fn = fn;
            g_deferred[i].arg = arg;
            return;
        }
    }
    fprintf(stderr, "h_loop: H_MAX_DEFERRED exceeded\n");
    abort();
}

void h_loop_run_deferred_until_us(int64_t target_us)
{
    for (;;) {
        int best = -1;
        for (int i = 0; i < H_MAX_DEFERRED; i++) {
            if (!g_deferred[i].active)
                continue;
            if (g_deferred[i].due_us > target_us)
                continue;
            if (best < 0 ||
                g_deferred[i].due_us < g_deferred[best].due_us ||
                (g_deferred[i].due_us == g_deferred[best].due_us &&
                 g_deferred[i].seq < g_deferred[best].seq)) {
                best = i;
            }
        }
        if (best < 0)
            break;
        int64_t due_us = g_deferred[best].due_us;
        h_deferred_fn fn = g_deferred[best].fn;
        void *arg = g_deferred[best].arg;
        g_deferred[best].active = false;
        g_deferred[best].fn = NULL;
        g_deferred[best].arg = NULL;
        h_time_advance_to_us(due_us);
        g_stats.deferred_dispatches++;
        fn(arg);
    }
}

static void record_etimes_violation(const char *where, const char *reason)
{
    g_stats.etimes_violations++;
    if (g_stats.etimes_violations == 1) {
        g_stats.etimes_first_step = g_stats.steps;
        snprintf(g_stats.etimes_first_reason, sizeof(g_stats.etimes_first_reason),
                 "%s@step=%d: %s", where ? where : "step", g_stats.steps, reason);
        printf("KEY etimes_violation_first %s\n", g_stats.etimes_first_reason);
        fflush(stdout);
    }
}

void h_loop_check_etimes_now(libxl_ctx *ctx, const char *where)
{
    if (!ctx || g_stats.etimes_violations > 0)
        return;

    libxl__ev_time *seen[H_ETIMES_WALK_LIMIT];
    int count = 0;

    if (ctx->etimes.tqh_first == NULL) {
        if (ctx->etimes.tqh_last != &ctx->etimes.tqh_first)
            record_etimes_violation(where, "empty list but tqh_last != &tqh_first");
        return;
    }

    libxl__ev_time *node = ctx->etimes.tqh_first;
    libxl__ev_time **expected_prev = &ctx->etimes.tqh_first;

    while (node != NULL) {
        if (count >= H_ETIMES_WALK_LIMIT) {
            record_etimes_violation(where, "walk exceeded 64 nodes (cycle)");
            return;
        }
        for (int i = 0; i < count; i++) {
            if (seen[i] == node) {
                record_etimes_violation(where, "cycle detected in ctx->etimes");
                return;
            }
        }
        seen[count++] = node;

        if (node->entry.tqe_prev != expected_prev) {
            char buf[128];
            snprintf(buf, sizeof(buf),
                     "tqe_prev mismatch at idx=%d (self_loop=%d)",
                     count - 1, node->entry.tqe_next == node ? 1 : 0);
            record_etimes_violation(where, buf);
            return;
        }
        if (*(node->entry.tqe_prev) != node) {
            record_etimes_violation(where, "*node->entry.tqe_prev != node");
            return;
        }
        if (node->func == NULL) {
            record_etimes_violation(where, "registered node has func == NULL");
            return;
        }

        libxl__ev_time *next = node->entry.tqe_next;
        if (next != NULL) {
            if (next == node) {
                record_etimes_violation(where, "self-loop node->entry.tqe_next == node");
                return;
            }
            if (next->entry.tqe_prev != &node->entry.tqe_next) {
                record_etimes_violation(where, "next->entry.tqe_prev != &node->entry.tqe_next");
                return;
            }
        } else {
            if (ctx->etimes.tqh_last != &node->entry.tqe_next) {
                record_etimes_violation(where, "tail node but etimes.tqh_last != &node->entry.tqe_next");
                return;
            }
        }

        expected_prev = &node->entry.tqe_next;
        node = next;
    }
}

static int loop_step(libxl_ctx *ctx)
{
    struct pollfd pfds[H_MAX_FDS + 64];
    int libxl_map[H_MAX_FDS];
    int n_libxl = 0;

    int active_idx[H_MAX_FDS];
    int n_active = 0;
    for (int i = 0; i < H_MAX_FDS; i++) {
        if (g_fds[i].active)
            active_idx[n_active++] = i;
    }
    for (int i = 1; i < n_active; i++) {
        int key = active_idx[i];
        int j = i - 1;
        while (j >= 0 && g_fds[active_idx[j]].seq > g_fds[key].seq) {
            active_idx[j + 1] = active_idx[j];
            j--;
        }
        active_idx[j + 1] = key;
    }
    for (int i = 0; i < n_active; i++) {
        int idx = active_idx[i];
        if (g_fds[idx].events == 0)
            continue;
        pfds[n_libxl].fd = g_fds[idx].fd;
        pfds[n_libxl].events = g_fds[idx].events;
        pfds[n_libxl].revents = 0;
        libxl_map[n_libxl] = idx;
        n_libxl++;
    }

    int n_qmp = h_qmp_collect_pollfds(&pfds[n_libxl], 64);
    int total_pfds = n_libxl + n_qmp;

    if (total_pfds > 0) {
        int r;
        do {
            r = poll(pfds, (nfds_t)total_pfds, 0);
        } while (r < 0 && errno == EINTR);

        if (r > 0) {
            for (int i = 0; i < n_libxl; i++) {
                if (pfds[i].revents != 0) {
                    int idx = libxl_map[i];
                    if (g_fds[idx].active) {
                        void *for_libxl = g_fds[idx].for_libxl;
                        int fd = g_fds[idx].fd;
                        short ev = g_fds[idx].events;
                        short rev = pfds[i].revents;
                        g_stats.steps++;
                        g_stats.fd_dispatches++;
                        h_osevent_fire_fd(ctx, for_libxl, fd, ev, rev);
                        h_loop_check_etimes_now(ctx, "after-fd");
                        return 1;
                    }
                }
            }
            if (n_qmp > 0 && h_qmp_dispatch_pollfds(&pfds[n_libxl], n_qmp)) {
                g_stats.steps++;
                h_loop_check_etimes_now(ctx, "after-qmp");
                return 1;
            }
        }
    }

    int best_timer = -1;
    for (int i = 0; i < H_MAX_TIMERS; i++) {
        if (!g_timers[i].active)
            continue;
        if (best_timer < 0 ||
            g_timers[i].abs_us < g_timers[best_timer].abs_us ||
            (g_timers[i].abs_us == g_timers[best_timer].abs_us &&
             g_timers[i].seq < g_timers[best_timer].seq)) {
            best_timer = i;
        }
    }

    int best_def = -1;
    for (int i = 0; i < H_MAX_DEFERRED; i++) {
        if (!g_deferred[i].active)
            continue;
        if (best_def < 0 ||
            g_deferred[i].due_us < g_deferred[best_def].due_us ||
            (g_deferred[i].due_us == g_deferred[best_def].due_us &&
             g_deferred[i].seq < g_deferred[best_def].seq)) {
            best_def = i;
        }
    }

    if (best_timer < 0 && best_def < 0)
        return 0;

    bool pick_timer = false;
    if (best_timer >= 0 && best_def < 0) {
        pick_timer = true;
    } else if (best_timer >= 0 && best_def >= 0) {
        if (g_timers[best_timer].abs_us < g_deferred[best_def].due_us)
            pick_timer = true;
        else if (g_timers[best_timer].abs_us == g_deferred[best_def].due_us &&
                 g_timers[best_timer].seq < g_deferred[best_def].seq)
            pick_timer = true;
    }

    if (pick_timer) {
        int64_t abs_us = g_timers[best_timer].abs_us;
        void *for_libxl = g_timers[best_timer].for_libxl;
        g_timers[best_timer].active = false;
        g_timers[best_timer].for_libxl = NULL;

        h_time_advance_to_us(abs_us);
        g_stats.steps++;
        g_stats.timeout_dispatches++;
        h_osevent_fire_timeout(ctx, for_libxl);
        h_loop_check_etimes_now(ctx, "after-timeout");
        return 1;
    } else {
        int64_t due_us = g_deferred[best_def].due_us;
        h_deferred_fn fn = g_deferred[best_def].fn;
        void *arg = g_deferred[best_def].arg;
        g_deferred[best_def].active = false;
        g_deferred[best_def].fn = NULL;
        g_deferred[best_def].arg = NULL;

        h_time_advance_to_us(due_us);
        g_stats.steps++;
        g_stats.deferred_dispatches++;
        fn(arg);
        h_loop_check_etimes_now(ctx, "after-deferred");
        return 1;
    }
}

int h_loop_run_until_done(libxl_ctx *ctx, const volatile int *done_flag, int max_steps)
{
    while (!(*done_flag)) {
        if (g_stats.steps >= max_steps)
            return -1;
        int progressed = loop_step(ctx);
        if (!progressed)
            return (*done_flag) ? 0 : 1;
    }
    return 0;
}

int h_loop_run_until_idle(libxl_ctx *ctx, int max_steps)
{
    for (;;) {
        if (g_stats.steps >= max_steps)
            return -1;
        int progressed = loop_step(ctx);
        if (!progressed)
            return 0;
    }
}

extern void __real_libxl__ev_child_kill_deregister(libxl__ao *ao,
                                                   libxl__ev_child *ch,
                                                   int sig);
void __wrap_libxl__ev_child_kill_deregister(libxl__ao *ao,
                                            libxl__ev_child *ch,
                                            int sig);
void __wrap_libxl__ev_child_kill_deregister(libxl__ao *ao,
                                            libxl__ev_child *ch,
                                            int sig)
{
    if (ao == NULL && ch != NULL && !libxl__ev_child_inuse(ch))
        return;
    __real_libxl__ev_child_kill_deregister(ao, ch, sig);
}

const h_loop_stats *h_loop_get_stats(void)
{
    return &g_stats;
}
