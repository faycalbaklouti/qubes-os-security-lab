#include <errno.h>
#include <fcntl.h>
#include <poll.h>
#include <pthread.h>
#include <signal.h>
#include <stdbool.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <sys/prctl.h>
#include <sys/socket.h>
#include <sys/stat.h>
#include <sys/un.h>
#include <sys/wait.h>
#include <unistd.h>

#define main qrexec_daemon_orig_main
#include "qrexec-daemon.c"
#undef main

struct libvchan {
    int mode;
    int wait_pipe[2];
    int open_state;
    int recv_offset;
    unsigned char fake_hello[sizeof(struct msg_header)];
};

static int g_vchan_mode = 0;

libvchan_t *libvchan_server_init(int d, int p, size_t r, size_t w) { (void)d;(void)p;(void)r;(void)w; return NULL; }
libvchan_t *libvchan_client_init(int d, int p) { (void)d;(void)p; return NULL; }

libvchan_t *libvchan_client_init_async(int d, int p, int *watch_fd) {
    (void)d; (void)p;
    if (g_vchan_mode == 1) {
        return NULL;
    }
    libvchan_t *c = calloc(1, sizeof(*c));
    if (!c) abort();
    c->mode = g_vchan_mode;
    c->open_state = 1;
    if (pipe2(c->wait_pipe, O_CLOEXEC) != 0) abort();
    char b = 'X';
    if (write(c->wait_pipe[1], &b, 1) != 1) abort();
    *watch_fd = c->wait_pipe[0];
    struct msg_header bad_hdr = { .type = 0xdeadbeefU, .len = sizeof(struct peer_info) };
    memcpy(c->fake_hello, &bad_hdr, sizeof(bad_hdr));
    return c;
}

int libvchan_client_init_async_finish(libvchan_t *c, bool blocking) {
    (void)blocking;
    return c->mode == 2 ? -1 : 0;
}

int libvchan_read(libvchan_t *c, void *data, size_t size) {
    if (c->mode == 3) {
        size_t rem = sizeof(c->fake_hello) - (size_t)c->recv_offset;
        if (rem == 0) return -1;
        size_t take = size < rem ? size : rem;
        memcpy(data, c->fake_hello + c->recv_offset, take);
        c->recv_offset += (int)take;
        return (int)take;
    }
    return -1;
}

int libvchan_recv(libvchan_t *c, void *data, size_t size) {
    return libvchan_read(c, data, size);
}

int libvchan_write(libvchan_t *c, const void *data, size_t size) {
    (void)c; (void)data;
    return (int)size;
}

int libvchan_send(libvchan_t *c, const void *data, size_t size) {
    (void)c; (void)data;
    return (int)size;
}

int libvchan_wait(libvchan_t *c) { (void)c; return 0; }

void libvchan_close(libvchan_t *c) {
    if (!c) return;
    if (c->wait_pipe[0] >= 0) close(c->wait_pipe[0]);
    if (c->wait_pipe[1] >= 0) close(c->wait_pipe[1]);
    free(c);
}

int libvchan_fd_for_select(libvchan_t *c) { return c ? c->wait_pipe[0] : -1; }
int libvchan_is_open(libvchan_t *c) { return c ? c->open_state : 0; }
int libvchan_data_ready(libvchan_t *c) { return (c && c->mode == 3) ? (int)(sizeof(c->fake_hello) - (size_t)c->recv_offset) : 0; }
int libvchan_buffer_space(libvchan_t *c) { (void)c; return 4096; }

static volatile sig_atomic_t g_stop_srv = 0;
static int g_listen_fd = -1;

static void *daemon_sock_thread(void *arg) {
    (void)arg;
    int port_seq = 513;
    while (!g_stop_srv) {
        int cfd = accept(g_listen_fd, NULL, NULL);
        if (cfd < 0) {
            if (errno == EINTR) continue;
            break;
        }
        struct msg_header hdr = { .type = MSG_HELLO, .len = sizeof(struct peer_info) };
        struct peer_info info = { .version = QREXEC_CLIENT_PROTOCOL_VERSION };
        if (write_all(cfd, &hdr, sizeof(hdr)) && write_all(cfd, &info, sizeof(info))) {
            struct msg_header chdr;
            struct peer_info cinfo;
            if (read_all(cfd, &chdr, sizeof(chdr)) && read_all(cfd, &cinfo, sizeof(cinfo))) {
                struct msg_header nhdr;
                struct exec_params eparams;
                struct service_params sparams;
                if (read_all(cfd, &nhdr, sizeof(nhdr)) &&
                    read_all(cfd, &eparams, sizeof(eparams)) &&
                    read_all(cfd, &sparams, sizeof(sparams))) {
                    nhdr.len = sizeof(eparams);
                    eparams.connect_domain = 7;
                    eparams.connect_port = port_seq++;
                    if (port_seq > 700) port_seq = 513;
                    (void)write_all(cfd, &nhdr, sizeof(nhdr));
                    (void)write_all(cfd, &eparams, sizeof(eparams));
                }
            }
        }
        close(cfd);
    }
    return NULL;
}

static int get_ppid(pid_t pid) {
    char p[64];
    snprintf(p, sizeof(p), "/proc/%d/stat", (int)pid);
    FILE *f = fopen(p, "r");
    if (!f) return -1;
    char buf[512] = {0};
    size_t n = fread(buf, 1, sizeof(buf) - 1, f);
    fclose(f);
    if (n == 0) return -1;
    char *rp = strrchr(buf, ')');
    if (!rp) return -1;
    char state = 0;
    int ppid = -1;
    if (sscanf(rp + 2, "%c %d", &state, &ppid) == 2) return ppid;
    return -1;
}

static int count_pending_slots(void) {
    int c = 0;
    for (int i = 0; i <= policy_pending_max; i++) {
        if (policy_pending[i].pid > 0) c++;
    }
    return c;
}

static int alloc_policy_pending_slot(pid_t pid) {
    int i;
    for (i = 0; i <= policy_pending_max; i++) {
        if (policy_pending[i].pid == 0) break;
    }
    if (i == MAX_CLIENTS) return -1;
    if (i > policy_pending_max) policy_pending_max = i;
    policy_pending[i].pid = pid;
    policy_pending[i].response_sent = RESPONSE_ALLOW;
    return i;
}

static void reap_policy_child_exact(pid_t target_pid, int *out_status) {
    int status = 0;
    while (waitpid(target_pid, &status, 0) < 0 && errno == EINTR) {}
    *out_status = status;
    for (int i = 0; i <= policy_pending_max; i++) {
        if (policy_pending[i].pid == target_pid) {
            policy_pending[i].pid = 0;
            while (policy_pending_max >= 0 && policy_pending[policy_pending_max].pid == 0)
                policy_pending_max--;
            break;
        }
    }
}

static int read_pids_from_fifo(int fifo_fd, int expected, pid_t *out, int timeout_ms) {
    int got = 0;
    char line[64];
    size_t pos = 0;
    while (got < expected) {
        struct pollfd pfd = { .fd = fifo_fd, .events = POLLIN, .revents = 0 };
        int pr = poll(&pfd, 1, timeout_ms);
        if (pr <= 0) break;
        char ch = 0;
        ssize_t r = read(fifo_fd, &ch, 1);
        if (r != 1) break;
        if (ch == '\n') {
            line[pos] = '\0';
            if (pos > 0) out[got++] = (pid_t)atoi(line);
            pos = 0;
        } else if (pos + 1 < sizeof(line)) {
            line[pos++] = ch;
        }
    }
    return got;
}

static int run_one_failure_call(int mode, const char *cmdline, const char *fifo_path) {
    struct service_params svc = { .ident = "SOCKET1" };
    pid_t child = fork();
    if (child < 0) abort();
    if (child == 0) {
        g_vchan_mode = mode;
        register_exec_func(&do_exec);
        char *cmd_dup = strdup(cmdline);
        setenv("H03_PID_FIFO", fifo_path, 1);
        int rc = run_qrexec_to_dom0(&svc, 7, "untrusted", cmd_dup, 2, false, NULL);
        free(cmd_dup);
        _exit(rc);
    }
    int slot = alloc_policy_pending_slot(child);
    if (slot < 0) return -999;
    int st = 0;
    reap_policy_child_exact(child, &st);
    return WIFEXITED(st) ? WEXITSTATUS(st) : -1;
}

static void cleanup_pids(pid_t *pids, int n) {
    for (int i = 0; i < n; i++) {
        if (pids[i] > 0) kill(pids[i], SIGTERM);
    }
    int st = 0;
    for (int i = 0; i < n; i++) {
        if (pids[i] > 0) {
            while (waitpid(pids[i], &st, 0) < 0 && errno == EINTR) {}
        }
    }
}

int main(int argc, char **argv) {
    if (argc < 5) {
        fprintf(stderr, "Usage: %s <tmpdir> <svc_dir> <cfg_dir> <scale_count>\n", argv[0]);
        return 2;
    }
    const char *tmpdir = argv[1];
    const char *svc_dir = argv[2];
    const char *cfg_dir = argv[3];
    int scale_count = atoi(argv[4]);

    if (prctl(PR_SET_CHILD_SUBREAPER, 1, 0, 0, 0) != 0) {
        perror("prctl PR_SET_CHILD_SUBREAPER");
        return 2;
    }
    pid_t my_pid = getpid();

    setenv("QREXEC_SERVICE_PATH", svc_dir, 1);
    setenv("QUBES_RPC_CONFIG_PATH", cfg_dir, 1);
    socket_dir = tmpdir;

    char sock_path[256];
    snprintf(sock_path, sizeof(sock_path), "%s/qrexec.7", tmpdir);
    unlink(sock_path);

    g_listen_fd = socket(AF_UNIX, SOCK_STREAM | SOCK_CLOEXEC, 0);
    if (g_listen_fd < 0) abort();
    struct sockaddr_un addr;
    memset(&addr, 0, sizeof(addr));
    addr.sun_family = AF_UNIX;
    snprintf(addr.sun_path, sizeof(addr.sun_path), "%s", sock_path);
    if (bind(g_listen_fd, (struct sockaddr *)&addr, sizeof(addr)) != 0) abort();
    if (listen(g_listen_fd, 64) != 0) abort();

    pthread_t srv_tid;
    if (pthread_create(&srv_tid, NULL, daemon_sock_thread, NULL) != 0) abort();

    char fifo_path[256];
    snprintf(fifo_path, sizeof(fifo_path), "%s/pids.fifo", tmpdir);
    unlink(fifo_path);
    if (mkfifo(fifo_path, 0600) != 0) abort();
    int fifo_fd = open(fifo_path, O_RDWR | O_CLOEXEC);
    if (fifo_fd < 0) abort();

    const char *mode_names[4] = { "", "vchan_init_null", "async_finish_fail", "bad_msg_hello" };

    for (int m = 1; m <= 3; m++) {
        int rc = run_one_failure_call(m, "QUBESRPC test.Dom0SlowSvc+ untrusted name dom0", fifo_path);
        pid_t pids[4] = {0};
        int npids = read_pids_from_fifo(fifo_fd, 1, pids, 3000);
        int alive = 0;
        int orphaned_to_subreaper = 0;
        for (int i = 0; i < npids; i++) {
            if (kill(pids[i], 0) == 0) {
                alive++;
                if (get_ppid(pids[i]) == my_pid) orphaned_to_subreaper++;
            }
        }
        printf("MODE_%d(%s): run_qrexec_to_dom0_rc=%d pending_slots=%d spawned_dom0_rpc=%d alive=%d orphaned_to_subreaper=%d\n",
               m, mode_names[m], rc, count_pending_slots(), npids, alive, orphaned_to_subreaper);
        cleanup_pids(pids, npids);
    }

    int peak_pending = 0;
    int accepted = 0;
    for (int i = 0; i < scale_count; i++) {
        int rc = run_one_failure_call(3, "QUBESRPC test.Dom0SlowSvc+ untrusted name dom0", fifo_path);
        if (rc == QREXEC_EXIT_PROBLEM) accepted++;
        int occ = count_pending_slots();
        if (occ > peak_pending) peak_pending = occ;
    }

    pid_t *scale_pids = calloc((size_t)(scale_count + 16), sizeof(pid_t));
    int npids = read_pids_from_fifo(fifo_fd, scale_count, scale_pids, 5000);
    int alive = 0;
    int orphaned = 0;
    for (int i = 0; i < npids; i++) {
        if (kill(scale_pids[i], 0) == 0) {
            alive++;
            if (get_ppid(scale_pids[i]) == my_pid) orphaned++;
        }
    }
    printf("SCALE_BYPASS: MAX_CLIENTS=%d requests_sent=%d child_exits_125=%d post_reap_pending_slots=%d peak_post_reap_pending=%d simultaneous_alive_dom0_rpc=%d orphaned_to_subreaper=%d exceeded_MAX_CLIENTS=%s\n",
           MAX_CLIENTS, scale_count, accepted, count_pending_slots(), peak_pending,
           alive, orphaned, alive > MAX_CLIENTS ? "YES" : "NO");

    cleanup_pids(scale_pids, npids);
    free(scale_pids);
    close(fifo_fd);
    unlink(fifo_path);

    g_stop_srv = 1;
    shutdown(g_listen_fd, SHUT_RDWR);
    close(g_listen_fd);
    pthread_join(srv_tid, NULL);
    unlink(sock_path);
    return 0;
}
