#define _GNU_SOURCE 1
#include <assert.h>
#include <dirent.h>
#include <errno.h>
#include <fcntl.h>
#include <poll.h>
#include <stdbool.h>
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <sys/socket.h>
#include <sys/stat.h>
#include <sys/types.h>
#include <sys/wait.h>
#include <unistd.h>
#include <libvchan.h>

#include "qrexec.h"
#include "libqrexec-utils.h"
#include "qrexec-agent.h"

const bool qrexec_is_fork_server = false;

static int g_child_ready_pipe[2] = {-1, -1};
static int g_peer_hold_pipe[2] = {-1, -1};

void handle_vchan_error(const char *op) {
    (void)op;
    exit(1);
}

_Noreturn void do_exec(const char *prog, const char *cmd, const char *user) {
    (void)prog;
    (void)cmd;
    (void)user;
    _exit(127);
}

int find_qrexec_service(struct qrexec_parsed_command *cmd, int *socket_fd,
                        struct buffer *stdin_buf, struct buffer *path_buf) {
    (void)cmd;
    (void)socket_fd;
    (void)stdin_buf;
    (void)path_buf;
    return -1;
}

int open_logger(struct qrexec_parsed_command *cmd, int *pid) {
    (void)cmd;
    (void)pid;
    return -1;
}

int execute_parsed_qubes_rpc_command(struct qrexec_parsed_command *cmd,
                                     int *pid, int *stdin_fd, int *stdout_fd,
                                     int *stderr_fd, struct buffer *stdin_buf) {
    (void)cmd;
    (void)pid;
    (void)stdin_fd;
    (void)stdout_fd;
    (void)stderr_fd;
    (void)stdin_buf;
    return -1;
}

int send_exit_code(libvchan_t *vchan, int status) {
    (void)vchan;
    (void)status;
    return 0;
}

int qrexec_process_io(const struct process_io_request *req,
                      const struct qrexec_parsed_command *cmd) {
    (void)req;
    (void)cmd;
    return 0;
}

void fix_fds(int fdin, int fdout, int fderr) {
    (void)fdin;
    (void)fdout;
    (void)fderr;
}

int qubes_wait_for_vchan_connection_with_timeout(libvchan_t *conn, int wait_fd,
                                                 bool is_server, time_t timeout) {
    (void)conn;
    (void)wait_fd;
    (void)is_server;
    (void)timeout;
    return 0;
}

libvchan_t *libvchan_client_init_async(int domain, int port, EVTCHN *watch_fd) {
    (void)domain;
    (void)port;
    *watch_fd = g_peer_hold_pipe[0];
    return (libvchan_t *)0x1;
}

libvchan_t *libvchan_server_init(int domain, int port, size_t rmin, size_t wmin) {
    (void)domain;
    (void)port;
    (void)rmin;
    (void)wmin;
    return (libvchan_t *)0x1;
}

int libvchan_send(libvchan_t *ctrl, const void *data, size_t size) {
    (void)ctrl;
    (void)data;
    return (int)size;
}

int libvchan_recv(libvchan_t *ctrl, void *data, size_t size) {
    (void)ctrl;
    (void)data;
    (void)size;
    uint8_t rdy = 'R';
    assert(write(g_child_ready_pipe[1], &rdy, 1) == 1);
    uint8_t hold = 0;
    ssize_t n = read(g_peer_hold_pipe[0], &hold, 1);
    (void)n;
    return -1;
}

void libvchan_close(libvchan_t *ctrl) {
    (void)ctrl;
}

EVTCHN libvchan_fd_for_select(libvchan_t *ctrl) {
    (void)ctrl;
    return g_peer_hold_pipe[0];
}

static int child_holds_inode(pid_t cpid, ino_t target_ino) {
    char dirpath[64];
    snprintf(dirpath, sizeof(dirpath), "/proc/%d/fd", (int)cpid);
    DIR *d = opendir(dirpath);
    assert(d != NULL);
    struct dirent *de;
    int found = 0;
    while ((de = readdir(d)) != NULL) {
        if (de->d_name[0] == '.')
            continue;
        char fpath[512];
        snprintf(fpath, sizeof(fpath), "%s/%s", dirpath, de->d_name);
        struct stat st;
        if (stat(fpath, &st) == 0 && st.st_ino == target_ino) {
            found = 1;
            break;
        }
    }
    closedir(d);
    return found;
}

static int check_eof_or_hup(int fd) {
    struct pollfd p = {.fd = fd, .events = POLLIN | POLLHUP, .revents = 0};
    int r = poll(&p, 1, 0);
    return (r == 1 && (p.revents & (POLLIN | POLLHUP))) ? 1 : 0;
}

int main(void) {
    assert(pipe2(g_child_ready_pipe, O_CLOEXEC) == 0);
    assert(pipe2(g_peer_hold_pipe, O_CLOEXEC) == 0);

    int ctrl_sp[2];
    assert(socketpair(AF_UNIX, SOCK_STREAM | SOCK_CLOEXEC, 0, ctrl_sp) == 0);
    close(ctrl_sp[0]);
    int ctrl_client_chk[2];
    assert(socketpair(AF_UNIX, SOCK_STREAM | SOCK_CLOEXEC, 0, ctrl_client_chk) == 0);
    close(ctrl_client_chk[1]);
    assert(check_eof_or_hup(ctrl_client_chk[0]) == 1);
    printf("[CONTROL_NO_FORKED_CHILD] refused_client_got_immediate_EOF=%d\n",
           check_eof_or_hup(ctrl_client_chk[0]));
    close(ctrl_client_chk[0]);

    int client_sp[2];
    assert(socketpair(AF_UNIX, SOCK_STREAM | SOCK_CLOEXEC, 0, client_sp) == 0);
    int ctrl_vchan_sp[2];
    assert(socketpair(AF_UNIX, SOCK_STREAM | SOCK_CLOEXEC, 0, ctrl_vchan_sp) == 0);
    int trigger_listen_fd = socket(AF_UNIX, SOCK_STREAM | SOCK_CLOEXEC, 0);
    assert(trigger_listen_fd >= 0);

    struct stat st_client, st_ctrl, st_trig;
    assert(fstat(client_sp[1], &st_client) == 0);
    assert(fstat(ctrl_vchan_sp[1], &st_ctrl) == 0);
    assert(fstat(trigger_listen_fd, &st_trig) == 0);

#if R44_BUILD
    pid_t cpid = handle_new_process(MSG_EXEC_CMDLINE, 2, 513, NULL, "QUBESRPC qubes.UpdatesProxy");
#else
    pid_t cpid = handle_new_process(MSG_EXEC_CMDLINE, 2, 513, NULL);
#endif
    assert(cpid > 0);

    uint8_t rdy = 0;
    assert(read(g_child_ready_pipe[0], &rdy, 1) == 1 && rdy == 'R');

    int has_client = child_holds_inode(cpid, st_client.st_ino);
    int has_ctrl = child_holds_inode(cpid, st_ctrl.st_ino);
    int has_trig = child_holds_inode(cpid, st_trig.st_ino);

    close(client_sp[1]);
    close(ctrl_vchan_sp[1]);

    int client_got_eof = check_eof_or_hup(client_sp[0]);
    int ctrl_got_eof = check_eof_or_hup(ctrl_vchan_sp[0]);

    printf("[ATTACK_HANDLE_NEW_PROCESS R44=%d] child_pid=%d "
           "child_inherited_SOCK_CLOEXEC_fds={client_fd:%d,ctrl_vchan_fd:%d,trigger_fd:%d} "
           "after_parent_close_refused_client_EOF=%d ctrl_vchan_EOF=%d\n",
           R44_BUILD, (int)cpid, has_client, has_ctrl, has_trig,
           client_got_eof, ctrl_got_eof);
    assert(has_client == 1 && has_ctrl == 1 && has_trig == 1);
    assert(client_got_eof == 0 && ctrl_got_eof == 0);

    uint8_t quit_b = 'Q';
    assert(write(g_peer_hold_pipe[1], &quit_b, 1) == 1);
    close(g_peer_hold_pipe[1]);
    int wstatus = 0;
    assert(waitpid(cpid, &wstatus, 0) == cpid);

    int client_eof_after_peer_exit = check_eof_or_hup(client_sp[0]);
    int ctrl_eof_after_peer_exit = check_eof_or_hup(ctrl_vchan_sp[0]);
    printf("[AFTER_PEER_DISCONNECT R44=%d] refused_client_EOF=%d ctrl_vchan_EOF=%d\n",
           R44_BUILD, client_eof_after_peer_exit, ctrl_eof_after_peer_exit);
    assert(client_eof_after_peer_exit == 1 && ctrl_eof_after_peer_exit == 1);

    close(client_sp[0]);
    close(ctrl_vchan_sp[0]);
    close(trigger_listen_fd);
    close(g_child_ready_pipe[0]);
    close(g_child_ready_pipe[1]);
    close(g_peer_hold_pipe[0]);
    return 0;
}
