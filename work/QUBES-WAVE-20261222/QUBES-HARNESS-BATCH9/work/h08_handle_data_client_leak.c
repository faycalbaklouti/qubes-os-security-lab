#define XC_WANT_COMPAT_EVTCHN_API
#include <errno.h>
#include <fcntl.h>
#include <poll.h>
#include <stdbool.h>
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <sys/wait.h>
#include <time.h>
#include <unistd.h>
#include <xenctrl.h>
#include <xenstore.h>
#include <libxenvchan.h>

#include "qrexec.h"
#include "libqrexec-utils.h"
#include "qrexec-agent.h"

void do_exec(const char *prog, const char *cmd, const char *user) {
    (void)prog; (void)cmd; (void)user;
    _exit(1);
}

_Noreturn void handle_vchan_error(const char *op) {
    LOG(ERROR, "Error while vchan %s, exiting", op);
    exit(1);
}

static char g_xs_dir[256];
static int g_local_domid = 5;
static int g_clock_timeout_mode = 0;
static int g_clock_calls = 0;
static int g_idle_pipe[2] = { -1, -1 };
static int g_libvchan_close_calls = 0;
static int g_xs_rm_calls = 0;
static int g_client_init_attempts = 0;

static void make_xs_file(const char *path, char *out, size_t out_sz) {
    char norm[256];
    if (path[0] == '/') {
        snprintf(norm, sizeof(norm), "%s", path);
    } else {
        snprintf(norm, sizeof(norm), "/local/domain/%d/%s", g_local_domid, path);
    }
    char *p = out;
    int n = snprintf(p, out_sz, "%s/", g_xs_dir);
    p += n;
    size_t rem = out_sz - (size_t)n;
    for (size_t i = 0; norm[i] && rem > 1; i++) {
        *p++ = (norm[i] == '/') ? '_' : norm[i];
        rem--;
    }
    *p = '\0';
}

static void xs_store_put(const char *path, const char *val) {
    char fpath[512];
    make_xs_file(path, fpath, sizeof(fpath));
    FILE *f = fopen(fpath, "wb");
    if (!f) abort();
    fwrite(val, 1, strlen(val), f);
    fclose(f);
}

static int xs_store_count_prefix(const char *prefix_norm) {
    char cmd[2048];
    char enc[256];
    size_t j = 0;
    for (size_t i = 0; prefix_norm[i] && j + 1 < sizeof(enc); i++) {
        enc[j++] = (prefix_norm[i] == '/') ? '_' : prefix_norm[i];
    }
    enc[j] = '\0';
    snprintf(cmd, sizeof(cmd), "ls -1 %s/%s* 2>/dev/null | wc -l", g_xs_dir, enc);
    FILE *p = popen(cmd, "r");
    if (!p) return -1;
    int cnt = 0;
    if (fscanf(p, "%d", &cnt) != 1) cnt = 0;
    pclose(p);
    return cnt;
}

struct xs_handle *__wrap_xs_open(unsigned long flags) {
    (void)flags;
    return (struct xs_handle *)malloc(16);
}

void __wrap_xs_close(struct xs_handle *h) {
    free(h);
}

void *__wrap_xs_read(struct xs_handle *h, xs_transaction_t t, const char *path, unsigned int *len) {
    (void)h; (void)t;
    if (strcmp(path, "domid") == 0) {
        char *s = NULL;
        if (asprintf(&s, "%d", g_local_domid) < 0) abort();
        if (len) *len = (unsigned int)strlen(s);
        return s;
    }
    char fpath[512];
    make_xs_file(path, fpath, sizeof(fpath));
    FILE *f = fopen(fpath, "rb");
    if (!f) {
        errno = ENOENT;
        return NULL;
    }
    char buf[256];
    size_t n = fread(buf, 1, sizeof(buf) - 1, f);
    fclose(f);
    buf[n] = '\0';
    char *res = strdup(buf);
    if (len) *len = (unsigned int)n;
    return res;
}

bool __wrap_xs_rm(struct xs_handle *h, xs_transaction_t t, const char *path) {
    (void)h; (void)t;
    g_xs_rm_calls++;
    char fpath[512];
    make_xs_file(path, fpath, sizeof(fpath));
    char cmd[2048];
    snprintf(cmd, sizeof(cmd), "rm -f %s %s_*", fpath, fpath);
    int r = system(cmd);
    (void)r;
    return true;
}

bool __wrap_xs_watch(struct xs_handle *h, const char *path, const char *token) {
    (void)h; (void)path; (void)token;
    return true;
}

bool __wrap_xs_unwatch(struct xs_handle *h, const char *path, const char *token) {
    (void)h; (void)path; (void)token;
    return true;
}

char **__wrap_xs_check_watch(struct xs_handle *h) {
    (void)h;
    errno = EAGAIN;
    return NULL;
}

int __wrap_xs_fileno(struct xs_handle *h) {
    (void)h;
    return 0;
}

char **__wrap_xs_directory(struct xs_handle *h, xs_transaction_t t, const char *path, unsigned int *num) {
    (void)h; (void)t; (void)path;
    if (num) *num = 0;
    return NULL;
}

xs_transaction_t __wrap_xs_transaction_start(struct xs_handle *h) { (void)h; return 1; }
bool __wrap_xs_transaction_end(struct xs_handle *h, xs_transaction_t t, bool abort_tx) { (void)h;(void)t;(void)abort_tx; return true; }

xc_interface *__wrap_xc_interface_open(xentoollog_logger *l, xentoollog_logger *d, unsigned f) {
    (void)l; (void)d; (void)f;
    return (xc_interface *)malloc(16);
}

int __wrap_xc_interface_close(xc_interface *xch) {
    free(xch);
    return 0;
}

int __wrap_xc_domain_getinfo(xc_interface *xch, uint32_t first_domid, unsigned int max_doms, xc_dominfo_t *info) {
    (void)xch; (void)max_doms;
    memset(info, 0, sizeof(*info));
    info->domid = first_domid;
    info->dying = 0;
    return 1;
}

int __wrap_xc_evtchn_notify(xc_evtchn *xce, evtchn_port_t port) { (void)xce; (void)port; return 0; }
int __wrap_xc_evtchn_status(xc_interface *xch, struct evtchn_status *s) { (void)xch; (void)s; return 0; }

struct libxenvchan *__wrap_libxenvchan_server_init(
    struct xentoollog_logger *logger, int domain, const char *xs_path, size_t rmin, size_t wmin)
{
    (void)logger; (void)domain; (void)rmin; (void)wmin;
    struct libxenvchan *vc = calloc(1, sizeof(*vc));
    if (!vc) abort();
    vc->is_server = 1;
    vc->blocking = 1;
    xs_store_put(xs_path, "");
    char sub[256];
    snprintf(sub, sizeof(sub), "%s/ring-ref", xs_path);
    xs_store_put(sub, "1001");
    snprintf(sub, sizeof(sub), "%s/event-channel", xs_path);
    xs_store_put(sub, "42");
    return vc;
}

struct libxenvchan *__wrap_libxenvchan_client_init(
    struct xentoollog_logger *logger, int domain, const char *xs_path)
{
    (void)logger; (void)domain; (void)xs_path;
    g_client_init_attempts++;
    errno = ENOENT;
    return NULL;
}

void __wrap_libxenvchan_close(struct libxenvchan *ctrl) { free(ctrl); }
int __wrap_libxenvchan_fd_for_select(struct libxenvchan *ctrl) { (void)ctrl; return g_idle_pipe[0]; }
int __wrap_libxenvchan_is_open(struct libxenvchan *ctrl) { (void)ctrl; return 2; }
int __wrap_libxenvchan_wait(struct libxenvchan *ctrl) { (void)ctrl; return 0; }
int __wrap_libxenvchan_data_ready(struct libxenvchan *ctrl) { (void)ctrl; return 0; }
int __wrap_libxenvchan_buffer_space(struct libxenvchan *ctrl) { (void)ctrl; return 4096; }
int __wrap_libxenvchan_recv(struct libxenvchan *ctrl, void *data, size_t size) { (void)ctrl; (void)data; (void)size; return -1; }
int __wrap_libxenvchan_send(struct libxenvchan *ctrl, const void *data, size_t size) { (void)ctrl; (void)data; (void)size; return (int)size; }
int __wrap_libxenvchan_read(struct libxenvchan *ctrl, void *data, size_t size) { (void)ctrl; (void)data; (void)size; return -1; }
int __wrap_libxenvchan_write(struct libxenvchan *ctrl, const void *data, size_t size) { (void)ctrl; (void)data; (void)size; return (int)size; }

void __real_libvchan_close(libvchan_t *ctrl);
void __wrap_libvchan_close(libvchan_t *ctrl) {
    g_libvchan_close_calls++;
    __real_libvchan_close(ctrl);
}

int __real_clock_gettime(clockid_t clk_id, struct timespec *tp);
int __wrap_clock_gettime(clockid_t clk_id, struct timespec *tp) {
    if (g_clock_timeout_mode && clk_id == CLOCK_MONOTONIC) {
        g_clock_calls++;
        tp->tv_sec = (g_clock_calls == 1) ? 1000 : 1200;
        tp->tv_nsec = 0;
        return 0;
    }
    return __real_clock_gettime(clk_id, tp);
}

int main(int argc, char **argv) {
    if (argc < 2) {
        fprintf(stderr, "Usage: %s <xs_dir>\n", argv[0]);
        return 2;
    }
    snprintf(g_xs_dir, sizeof(g_xs_dir), "%s", argv[1]);
    if (pipe2(g_idle_pipe, O_CLOEXEC) != 0) abort();

    g_local_domid = 5;
    fflush(stdout);
    pid_t pid = fork();
    if (pid < 0) abort();
    if (pid == 0) {
        g_clock_timeout_mode = 1;
        g_clock_calls = 0;
        handle_data_client(MSG_SERVICE_CONNECT, 9, 513, 0, 1, 65536, 0, NULL);
        _exit(0);
    }
    int st = 0;
    waitpid(pid, &st, 0);
    int child_rc = WIFEXITED(st) ? WEXITSTATUS(st) : -1;
    int nodes_513 = xs_store_count_prefix("/local/domain/5/data/vchan/9/513");
    printf("TEST1_TIMEOUT_EXIT: child_exit=%d leaked_xs_nodes_port513=%d\n", child_rc, nodes_513);

    g_local_domid = 9;
    int watch_fd = -1;
    g_client_init_attempts = 0;
    libvchan_t *cli_stale = libvchan_client_init_async(5, 513, &watch_fd);
    if (!cli_stale) abort();
    int stale_ret = libvchan_client_init_async_finish(cli_stale, true);
    printf("TEST2_STALE_PORT_REUSE: client_init_async_finish_ret=%d libxenvchan_client_init_attempts=%d (expected -1 immediate fail on stale key)\n",
           stale_ret, g_client_init_attempts);
    libvchan_close(cli_stale);

    g_local_domid = 5;
    g_libvchan_close_calls = 0;
    g_xs_rm_calls = 0;
    libvchan_t *srv_ctrl = libvchan_server_init(9, 514, 65536, 65536);
    if (!srv_ctrl) abort();
    int nodes_514_before = xs_store_count_prefix("/local/domain/5/data/vchan/9/514");
    libvchan_close(srv_ctrl);
    int nodes_514_after = xs_store_count_prefix("/local/domain/5/data/vchan/9/514");

    g_local_domid = 9;
    g_client_init_attempts = 0;
    libvchan_t *cli_clean = libvchan_client_init_async(5, 514, &watch_fd);
    if (!cli_clean) abort();
    int clean_ret = libvchan_client_init_async_finish(cli_clean, true);
    printf("TEST3_CONTROL_WITH_LIBVCHAN_CLOSE: nodes_before=%d nodes_after=%d xs_rm_calls=%d client_async_finish_ret=%d (1=wait cleanly) client_init_attempts=%d\n",
           nodes_514_before, nodes_514_after, g_xs_rm_calls, clean_ret, g_client_init_attempts);
    libvchan_close(cli_clean);

    g_local_domid = 5;
    int ports[5] = { 515, 517, 519, 521, 523 };
    for (int i = 0; i < 5; i++) {
        fflush(stdout);
        pid_t cp = fork();
        if (cp < 0) abort();
        if (cp == 0) {
            g_clock_timeout_mode = 1;
            g_clock_calls = 0;
            handle_data_client(MSG_SERVICE_CONNECT, 9, ports[i], 0, 1, 65536, 0, NULL);
            _exit(0);
        }
        waitpid(cp, &st, 0);
    }
    int total_leaked = xs_store_count_prefix("/local/domain/5/data/vchan/9/");
    printf("TEST4_MULTI_PORT_LEAK: timed_out_ports=6 total_leaked_xs_entries=%d (3 per port)\n", total_leaked);
    close(g_idle_pipe[0]);
    close(g_idle_pipe[1]);
    return 0;
}
