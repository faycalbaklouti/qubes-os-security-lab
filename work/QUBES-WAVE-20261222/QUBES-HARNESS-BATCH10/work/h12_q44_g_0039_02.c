#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <unistd.h>
#include <fcntl.h>
#include <signal.h>
#include <errno.h>
#include <sys/socket.h>
#include <sys/ioctl.h>
#include <sys/wait.h>
#include <libvchan.h>
#include "libqrexec-utils.h"
#include "qrexec.h"

struct libvchan {
    int fd;
    int is_open;
};

int libvchan_is_open(libvchan_t *ctrl) { return ctrl->is_open; }
EVTCHN libvchan_fd_for_select(libvchan_t *ctrl) { return ctrl->fd; }
int libvchan_wait(libvchan_t *ctrl) { (void)ctrl; return 0; }
int libvchan_buffer_space(libvchan_t *ctrl) { (void)ctrl; return 4096; }
int libvchan_data_ready(libvchan_t *ctrl) {
    int avail = 0;
    if (ioctl(ctrl->fd, FIONREAD, &avail) < 0) return 0;
    return avail;
}
int libvchan_recv(libvchan_t *ctrl, void *data, size_t size) {
    ssize_t n = recv(ctrl->fd, data, size, MSG_WAITALL);
    if (n <= 0) { ctrl->is_open = VCHAN_DISCONNECTED; return -1; }
    return (int)n;
}
int libvchan_read(libvchan_t *ctrl, void *data, size_t size) {
    return libvchan_recv(ctrl, data, size);
}
int libvchan_send(libvchan_t *ctrl, const void *data, size_t size) {
    ssize_t n = send(ctrl->fd, data, size, MSG_NOSIGNAL);
    return (n < 0) ? -1 : (int)n;
}
int libvchan_write(libvchan_t *ctrl, const void *data, size_t size) {
    return libvchan_send(ctrl, data, size);
}
void libvchan_close(libvchan_t *ctrl) {
    if (ctrl->fd >= 0) close(ctrl->fd);
    ctrl->fd = -1;
    ctrl->is_open = VCHAN_DISCONNECTED;
}

static volatile sig_atomic_t g_sigchld = 0;
static void on_sigchld(int s) { (void)s; g_sigchld = 1; }

static void run_case(const char *label, uint32_t msg_type, uint32_t msg_len, int normal_ctrl) {
    int vsv[2];
    int p_in[2], p_out[2], p_clean[2], p_lpid[2];
    if (socketpair(AF_UNIX, SOCK_STREAM, 0, vsv) != 0) exit(2);
    if (pipe(p_in) != 0 || pipe(p_out) != 0 || pipe(p_clean) != 0 || pipe(p_lpid) != 0) exit(2);

    fflush(stdout);
    fflush(stderr);
    pid_t pid = fork();
    if (pid == 0) {
        close(vsv[1]);
        close(p_in[1]);
        close(p_out[0]);
        close(p_clean[0]);
        close(p_lpid[0]);

        dup2(p_in[0], 0);
        dup2(p_out[1], 1);
        close(p_in[0]);
        close(p_out[1]);

        signal(SIGCHLD, on_sigchld);
        pid_t lpid = fork();
        if (lpid == 0) {
            close(vsv[0]);
            close(p_clean[1]);
            close(p_lpid[1]);
            if (normal_ctrl) {
                usleep(40000);
                _exit(0);
            } else {
                sleep(30);
                _exit(0);
            }
        }
        (void)!write(p_lpid[1], &lpid, sizeof(lpid));
        close(p_lpid[1]);

        struct libvchan vc = { .fd = vsv[0], .is_open = VCHAN_CONNECTED };
        struct buffer sbuf;
        buffer_init(&sbuf);
        struct process_io_request req = {
            .vchan = &vc,
            .stdin_buf = &sbuf,
            .stdin_fd = 1,
            .stdout_fd = 0,
            .stderr_fd = -1,
            .logger_fd = -1,
            .local_pid = lpid,
            .is_service = false,
            .replace_chars_stdout = false,
            .replace_chars_stderr = false,
            .data_protocol_version = 2,
            .sigchld = &g_sigchld,
            .sigusr1 = NULL,
            .prefix_data = { .data = NULL, .len = 0 },
        };
        int rc = qrexec_process_io(&req, NULL);
        char marker = 'K';
        (void)!write(p_clean[1], &marker, 1);
        close(p_clean[1]);
        _exit(rc);
    }

    close(vsv[0]);
    close(p_clean[1]);
    close(p_lpid[1]);

    pid_t local_pid = -1;
    (void)!read(p_lpid[0], &local_pid, sizeof(local_pid));
    close(p_lpid[0]);

    int fl0_before = (fcntl(p_in[0], F_GETFL) & O_NONBLOCK) ? 1 : 0;
    int fl1_before = (fcntl(p_out[1], F_GETFL) & O_NONBLOCK) ? 1 : 0;
    usleep(30000);

    if (normal_ctrl) {
        struct msg_header eof_hdr = { .type = MSG_DATA_STDOUT, .len = 0 };
        (void)!send(vsv[1], &eof_hdr, sizeof(eof_hdr), MSG_NOSIGNAL);
        struct msg_header hdr = { .type = MSG_DATA_EXIT_CODE, .len = sizeof(int) };
        int code = 0;
        (void)!send(vsv[1], &hdr, sizeof(hdr), MSG_NOSIGNAL);
        (void)!send(vsv[1], &code, sizeof(code), MSG_NOSIGNAL);
    } else {
        struct msg_header hdr = { .type = msg_type, .len = msg_len };
        (void)!send(vsv[1], &hdr, sizeof(hdr), MSG_NOSIGNAL);
    }

    int st = 0;
    waitpid(pid, &st, 0);

    char marker = 0;
    int cleanup_ran = (read(p_clean[0], &marker, 1) == 1 && marker == 'K') ? 1 : 0;
    close(p_clean[0]);

    int fl0_after = (fcntl(p_in[0], F_GETFL) & O_NONBLOCK) ? 1 : 0;
    int fl1_after = (fcntl(p_out[1], F_GETFL) & O_NONBLOCK) ? 1 : 0;
    int local_still_alive = (local_pid > 0 && kill(local_pid, 0) == 0) ? 1 : 0;
    if (local_still_alive) {
        kill(local_pid, SIGKILL);
    }

    close(vsv[1]);
    close(p_in[0]);
    close(p_in[1]);
    close(p_out[0]);
    close(p_out[1]);

    printf("CASE %-24s | exit=%d | cleanup_kill_ran=%d | fd0_nonblock=%d->%d | fd1_nonblock=%d->%d | local_pid_orphaned=%d\n",
           label,
           WIFEXITED(st) ? WEXITSTATUS(st) : -1,
           cleanup_ran,
           fl0_before, fl0_after,
           fl1_before, fl1_after,
           local_still_alive);
}

int main(void) {
    run_case("ATTACK_UNKNOWN_MSGTYPE", 0xdeadbeefu, 0, 0);
    run_case("ATTACK_OVERSIZED_LEN", MSG_DATA_STDOUT, 0xffffffffu, 0);
    run_case("CONTROL_NORMAL_EXIT", MSG_DATA_EXIT_CODE, sizeof(int), 1);
    return 0;
}
