#include <errno.h>
#include <signal.h>
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <sys/wait.h>
#include <unistd.h>
#include "libvchan.h"
#include "qrexec.h"
#include "libqrexec-utils.h"

static volatile sig_atomic_t g_sigchld = 0;
static void on_sigchld(int s) { (void)s; g_sigchld = 1; }

int libvchan_is_open(libvchan_t *ctrl) { return ctrl->is_open; }
void libvchan_close(libvchan_t *ctrl) { ctrl->is_open = 0; }
int libvchan_write(libvchan_t *ctrl, const void *data, size_t size) { (void)ctrl; (void)data; return (int)size; }
int libvchan_send(libvchan_t *ctrl, const void *data, size_t size) { (void)ctrl; (void)data; return (int)size; }
int libvchan_buffer_space(libvchan_t *ctrl) { (void)ctrl; return 4096; }
int libvchan_data_ready(libvchan_t *ctrl) { return (int)(ctrl->rx_len - ctrl->rx_pos); }
int libvchan_fd_for_select(libvchan_t *ctrl) { return ctrl->fd; }
int libvchan_wait(libvchan_t *ctrl) {
    char tmp[64];
    (void)read(ctrl->fd, tmp, sizeof(tmp));
    return 0;
}
int libvchan_recv(libvchan_t *ctrl, void *data, size_t size) {
    size_t avail = ctrl->rx_len - ctrl->rx_pos;
    if (size > avail) return -1;
    memcpy(data, ctrl->rx_buf + ctrl->rx_pos, size);
    ctrl->rx_pos += size;
    return (int)size;
}
int libvchan_read(libvchan_t *ctrl, void *data, size_t size) {
    return libvchan_recv(ctrl, data, size);
}

static void push_msg(libvchan_t *v, uint32_t type, const void *payload, uint32_t len) {
    struct msg_header hdr = { .type = type, .len = len };
    memcpy(v->rx_buf + v->rx_len, &hdr, sizeof(hdr));
    v->rx_len += sizeof(hdr);
    if (len > 0) {
        memcpy(v->rx_buf + v->rx_len, payload, len);
        v->rx_len += len;
    }
}

static int run_case(const char *label, int local_exit_code, int32_t remote_exit_code, int keep_open) {
    int vchan_pfd[2], to_child[2], from_child[2];
    if (pipe(vchan_pfd) != 0 || pipe(to_child) != 0 || pipe(from_child) != 0) return -1;
    set_nonblock(vchan_pfd[0]);

    struct buffer stdin_buf;
    buffer_init(&stdin_buf);

    sigset_t mask;
    sigemptyset(&mask);
    sigaddset(&mask, SIGCHLD);
    sigprocmask(SIG_BLOCK, &mask, NULL);

    g_sigchld = 0;
    pid_t child = fork();
    if (child == 0) {
        close(vchan_pfd[0]); close(vchan_pfd[1]);
        close(to_child[1]); close(from_child[0]);
        close(to_child[0]); close(from_child[1]);
        _exit(local_exit_code);
    }
    close(to_child[0]);
    close(from_child[1]);

    libvchan_t v;
    memset(&v, 0, sizeof(v));
    v.is_open = keep_open;
    v.fd = vchan_pfd[0];
    push_msg(&v, MSG_DATA_STDOUT, NULL, 0);
    push_msg(&v, MSG_DATA_EXIT_CODE, &remote_exit_code, sizeof(remote_exit_code));

    struct process_io_request req;
    memset(&req, 0, sizeof(req));
    req.vchan = &v;
    req.stdin_buf = &stdin_buf;
    req.stdin_fd = to_child[1];
    req.stdout_fd = from_child[0];
    req.stderr_fd = -1;
    req.local_pid = child;
    req.is_service = false;
    req.data_protocol_version = QREXEC_PROTOCOL_V3;
    req.sigchld = &g_sigchld;

    int rc = qrexec_process_io(&req, NULL);
    buffer_free(&stdin_buf);
    close(vchan_pfd[0]);
    close(vchan_pfd[1]);
    sigprocmask(SIG_UNBLOCK, &mask, NULL);
    printf("CASE [%s]: local_exit=%d, remote_msg=%d (0x%08x), vchan_open=%d -> qrexec_process_io()=%d | POSIX main() exit status (rc & 0xff)=%d\n",
           label, local_exit_code, remote_exit_code, (uint32_t)remote_exit_code, keep_open, rc, rc & 0xff);
    fflush(stdout);
    return rc;
}

int main(void) {
    struct sigaction sa;
    memset(&sa, 0, sizeof(sa));
    sa.sa_handler = on_sigchld;
    sigaction(SIGCHLD, &sa, NULL);

    printf("=== Q44-G-0039-01 + Q44-G-0040-01: real libqrexec process_io.c + remote.c ===\n");
    fflush(stdout);
    int r_base = run_case("baseline: remote=0, local=1", 1, 0, 1);
    int r_256  = run_case("mask via 256: remote=256, local=1", 1, 256, 1);
    int r_neg1 = run_case("sentinel collision: remote=-1, local=1 (vchan closes)", 1, -1, 0);
    int r_n256 = run_case("mask via -256: remote=-256, local=1 (vchan closes)", 1, -256, 0);

    int pid = fork();
    if (pid == 0) {
        return r_256;
    }
    int wstatus = 0;
    waitpid(pid, &wstatus, 0);
    printf("OS waitpid() verification of main() returning %d -> WIFEXITED=%d WEXITSTATUS=%d\n",
           r_256, WIFEXITED(wstatus), WEXITSTATUS(wstatus));

    if (r_base != 1 || r_256 != 256 || WEXITSTATUS(wstatus) != 0 || r_neg1 != -1 || r_n256 != -256) {
        fprintf(stderr, "UNEXPECTED RESULT\n");
        return 1;
    }
    printf("CONFIRMED: remote MSG_DATA_EXIT_CODE=256 masks failing local_status=1 into OS exit 0; remote=-1 collides with -1 sentinel and logs early-close error.\n");
    return 0;
}
