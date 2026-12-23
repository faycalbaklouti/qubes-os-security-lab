#define _GNU_SOURCE 1
#define _POSIX_C_SOURCE 200809L
#include <errno.h>
#include <fcntl.h>
#include <stdarg.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <sys/socket.h>
#include <sys/un.h>
#include <sys/wait.h>
#include <unistd.h>
#include <qrexec.h>
#include <libvchan.h>
#include "libqrexec-utils.h"
#include "qrexec-agent.h"

static int term_count = 0;
static uint32_t last_term_dom = 0;
static uint32_t last_term_port = 0;

struct libvchan {
    int dummy;
};
static struct libvchan fake_vchan;

libvchan_t *libvchan_server_init(int domain, int port, size_t read_min, size_t write_min) {
    (void)domain; (void)port; (void)read_min; (void)write_min;
    return &fake_vchan;
}
int libvchan_is_open(libvchan_t *ctrl) { (void)ctrl; return 1; }
int libvchan_wait(libvchan_t *ctrl) { (void)ctrl; return 0; }
int libvchan_data_ready(libvchan_t *ctrl) { (void)ctrl; return 0; }
int libvchan_buffer_space(libvchan_t *ctrl) { (void)ctrl; return 4096; }
int libvchan_fd_for_select(libvchan_t *ctrl) { (void)ctrl; return -1; }
int libvchan_recv(libvchan_t *ctrl, void *data, size_t size) {
    (void)ctrl; (void)data; (void)size; return -1;
}
int libvchan_send(libvchan_t *ctrl, const void *data, size_t size) {
    (void)ctrl;
    if (size == sizeof(struct msg_header) + sizeof(struct exec_params)) {
        const struct msg_header *hdr = (const struct msg_header *)data;
        const struct exec_params *ep = (const struct exec_params *)((const char *)data + sizeof(*hdr));
        if (hdr->type == MSG_CONNECTION_TERMINATED) {
            term_count++;
            last_term_dom = ep->connect_domain;
            last_term_port = ep->connect_port;
        }
    }
    return (int)size;
}
void libvchan_close(libvchan_t *ctrl) { (void)ctrl; }

int handle_handshake(libvchan_t *ctrl) { (void)ctrl; return 0; }
#ifdef TARGET_R44
pid_t handle_new_process(int type, int connect_domain, int connect_port,
                         struct qrexec_parsed_command *cmd, const char *cmdline) {
    (void)type; (void)connect_domain; (void)connect_port; (void)cmd; (void)cmdline;
    pid_t p = fork();
    if (p == 0)
        _exit(0);
    return p;
}
#else
pid_t handle_new_process(int type, int connect_domain, int connect_port,
                         struct qrexec_parsed_command *cmd) {
    (void)type; (void)connect_domain; (void)connect_port; (void)cmd;
    pid_t p = fork();
    if (p == 0)
        _exit(0);
    return p;
}
#endif
void register_exec_func(do_exec_t *func) { (void)func; }
void exec_qubes_rpc2(const char *program, const char *cmd, char *const envp[], bool is_service) {
    (void)program; (void)cmd; (void)envp; (void)is_service;
    _exit(1);
}
void set_nonblock(int fd) {
    int flags = fcntl(fd, F_GETFL, 0);
    if (flags >= 0) fcntl(fd, F_SETFL, flags | O_NONBLOCK);
}
int write_all(int fd, const void *buf, int size) {
    return write(fd, buf, (size_t)size) == size ? 1 : 0;
}
int write_vchan_all(libvchan_t *vchan, const void *data, size_t size) {
    return libvchan_send(vchan, data, size) == (int)size ? 1 : 0;
}
int ppoll_vchan(libvchan_t *ctrl, struct pollfd *fds, size_t nfds,
                struct timespec *timeout, const sigset_t *sigmask) {
    (void)ctrl; (void)fds; (void)nfds; (void)timeout; (void)sigmask;
    return 0;
}
void setup_logging(const char *program_name) { (void)program_name; }
int get_server_socket(const char *path) { (void)path; return -1; }
int do_accept(int s) { (void)s; return -1; }
struct qrexec_parsed_command *parse_qubes_rpc_command(const char *cmdline, bool strip_username) {
    (void)cmdline; (void)strip_username; return NULL;
}
int load_service_config_v2(struct qrexec_parsed_command *cmd) { (void)cmd; return 0; }
void destroy_qrexec_parsed_command(struct qrexec_parsed_command *cmd) { (void)cmd; }
bool qrexec_cmd_use_fork_server(const struct qrexec_parsed_command *cmd) {
    return cmd && cmd->send_service_descriptor;
}
void qrexec_log(int level, int errnoval, const char *file, int line,
                const char *func, const char *fmt, ...) {
    va_list ap;
    fprintf(stderr, "[QREXEC_LOG lvl=%d %s:%d %s] ", level, file, line, func);
    va_start(ap, fmt);
    vfprintf(stderr, fmt, ap);
    va_end(ap);
    if (errnoval >= 0)
        fprintf(stderr, ": %s", strerror(errnoval));
    fprintf(stderr, "\n");
}

#define main qrexec_agent_orig_main
#include "qrexec-agent.c"
#undef main

static int fd_is_open(int fd) {
    return fcntl(fd, F_GETFD) != -1;
}

static int count_open_fds(void) {
    int n = 0;
    for (int fd = 0; fd < 1024; fd++) {
        if (fd_is_open(fd)) n++;
    }
    return n;
}

int main(void) {
    ctrl_vchan = &fake_vchan;
    memset(connection_info, 0, sizeof(connection_info));

    for (int i = 0; i < MAX_FDS; i++) {
        register_vchan_connection(10000 + i, -1, 5, 512 + i);
    }
    int used_slots = 0;
    for (int i = 0; i < MAX_FDS; i++) {
        if (connection_info[i].pid != 0) used_slots++;
    }
    printf("SETUP: MAX_FDS=%d used_slots=%d term_count=%d\n", MAX_FDS, used_slots, term_count);

    int sv[2];
    if (socketpair(AF_UNIX, SOCK_STREAM, 0, sv) < 0) {
        perror("socketpair");
        return 2;
    }
    size_t sz = sizeof(struct exec_params) + 32;
    struct exec_params *ep = calloc(1, sz);
    ep->connect_domain = 7;
    ep->connect_port = 777;
    snprintf(ep->cmdline, 32, "SOCKET%d", sv[0]);
    int fds_before_svc = count_open_fds();
    handle_server_exec_request_do(MSG_SERVICE_CONNECT, NULL, ep);
    close(sv[1]);
    int sv0_open_after = fd_is_open(sv[0]);
    int in_table_sv0 = 0;
    for (int i = 0; i < MAX_FDS; i++) {
        if (connection_info[i].fd == sv[0]) in_table_sv0 = 1;
    }
    printf("[3A] MSG_SERVICE_CONNECT (#257): sv0=%d tracked_in_table=%d still_open_leaked=%d term_count=%d fds_before=%d\n",
           sv[0], in_table_sv0, sv0_open_after, term_count, fds_before_svc);
    free(ep);

    char sock_dir[] = "/tmp/h03_fs_XXXXXX";
    if (!mkdtemp(sock_dir)) { perror("mkdtemp"); return 2; }
    char sock_path[256];
    snprintf(sock_path, sizeof(sock_path), "%s/fs_user.sock", sock_dir);
    int srv = socket(AF_UNIX, SOCK_STREAM, 0);
    struct sockaddr_un addr;
    memset(&addr, 0, sizeof(addr));
    addr.sun_family = AF_UNIX;
    strncpy(addr.sun_path, sock_path, sizeof(addr.sun_path) - 1);
    if (bind(srv, (struct sockaddr *)&addr, sizeof(addr)) < 0 || listen(srv, 4) < 0) {
        perror("bind/listen");
        return 2;
    }
    char fmt_path[280];
    snprintf(fmt_path, sizeof(fmt_path), "%s/fs_%%s.sock", sock_dir);
    fork_server_path = fmt_path;

    struct qrexec_parsed_command fcmd;
    memset(&fcmd, 0, sizeof(fcmd));
    fcmd.username = "user";
    fcmd.send_service_descriptor = true;

    struct exec_params *ep_fs = calloc(1, sizeof(struct exec_params) + 32);
    ep_fs->connect_domain = 8;
    ep_fs->connect_port = 888;
    strcpy(ep_fs->cmdline, "user:echo hi");
    int fds_before_fs = count_open_fds();
    handle_server_exec_request_do(MSG_EXEC_CMDLINE, &fcmd, ep_fs);
    int acc = accept(srv, NULL, NULL);
    int fds_after_fs = count_open_fds();
    if (acc >= 0) close(acc);
    int fds_after_acc_close = count_open_fds();
    printf("[3B] try_fork_server (#258): fds_before=%d fds_after_call_plus_acc=%d fds_after_peer_close=%d leaked_delta=%d term_count=%d\n",
           fds_before_fs, fds_after_fs, fds_after_acc_close, fds_after_acc_close - fds_before_fs, term_count);
    free(ep_fs);
    close(srv);
    unlink(sock_path);
    rmdir(sock_dir);

    struct qrexec_parsed_command pcmd;
    memset(&pcmd, 0, sizeof(pcmd));
    pcmd.username = "user";
    pcmd.send_service_descriptor = false;
    struct exec_params *ep_np = calloc(1, sizeof(struct exec_params) + 32);
    ep_np->connect_domain = 9;
    ep_np->connect_port = 999;
    strcpy(ep_np->cmdline, "user:echo hi");
    handle_server_exec_request_do(MSG_EXEC_CMDLINE, &pcmd, ep_np);
    usleep(50000);
    reap_children();
    printf("[3C] handle_new_process (#259) after child exit + reap_children(): term_count=%d (dom=%u port=%u)\n",
           term_count, last_term_dom, last_term_port);
    free(ep_np);

    release_connection(0);
    printf("[CONTROL] release_connection(slot 0, dom=5 port=512): term_count=%d (dom=%u port=%u)\n",
           term_count, last_term_dom, last_term_port);

    close(sv[0]);
    return 0;
}
