/*
 * qrexec_process_io() must return once the vchan is closed, also when data
 * for a stdin that was closed in the meantime was still buffered.
 *
 * libqrexec is linked from source against a mock vchan. The test passes when
 * qrexec_process_io() returns and leaves nothing in the stdin buffer, and
 * fails when the loop is still running after the deadline.
 */
#include <assert.h>
#include <errno.h>
#include <fcntl.h>
#include <signal.h>
#include <stdbool.h>
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <sys/mman.h>
#include <sys/time.h>
#include <sys/wait.h>
#include <unistd.h>

#include "libqrexec-utils.h"
#include "qrexec.h"
#include "remote.h"

#define DEADLINE_USEC 500000
#define CHUNK 2048

struct mock_vchan {
    int evt_rfd;
    int evt_wfd;
    int is_open;
    unsigned char rx[sizeof(struct msg_header) + CHUNK];
    size_t rx_pos;
    size_t rx_len;
};

int libvchan_recv(libvchan_t *ctrl, void *data, size_t size)
{
    if (ctrl->rx_len - ctrl->rx_pos < size)
        return -1;
    memcpy(data, ctrl->rx + ctrl->rx_pos, size);
    ctrl->rx_pos += size;
    return (int)size;
}

int libvchan_read(libvchan_t *ctrl, void *data, size_t size)
{
    size_t avail = ctrl->rx_len - ctrl->rx_pos;
    return libvchan_recv(ctrl, data, size < avail ? size : avail);
}

int libvchan_send(libvchan_t *ctrl, const void *data, size_t size)
{
    (void)ctrl;
    (void)data;
    return (int)size;
}

int libvchan_write(libvchan_t *ctrl, const void *data, size_t size)
{
    return libvchan_send(ctrl, data, size);
}

/* A closed vchan stays readable, like the descriptor of a closed socket. */
int libvchan_wait(libvchan_t *ctrl)
{
    char c;

    if (read(ctrl->evt_rfd, &c, 1) < 0 && errno != EAGAIN)
        return -1;
    if (!ctrl->is_open && write(ctrl->evt_wfd, "x", 1) < 0)
        return -1;
    return 0;
}

void libvchan_close(libvchan_t *ctrl) { ctrl->is_open = 0; }
EVTCHN libvchan_fd_for_select(libvchan_t *ctrl) { return ctrl->evt_rfd; }
int libvchan_is_open(libvchan_t *ctrl) { return ctrl->is_open; }
int libvchan_data_ready(libvchan_t *ctrl)
{
    return (int)(ctrl->rx_len - ctrl->rx_pos);
}
int libvchan_buffer_space(libvchan_t *ctrl) { (void)ctrl; return 65536; }
libvchan_t *libvchan_server_init(int d, int p, size_t r, size_t w)
{
    (void)d; (void)p; (void)r; (void)w;
    return NULL;
}
libvchan_t *libvchan_client_init(int d, int p)
{
    (void)d; (void)p;
    return NULL;
}

int main(void)
{
    int evt[2], in[2], out[2];
    char filler[4096] = { 0 };
    struct buffer stdin_buf, scratch;
    char scratch_bytes[MAX_DATA_CHUNK_V2];
    struct msg_header hdr = { .type = MSG_DATA_STDIN, .len = CHUNK };
    struct mock_vchan *vchan;
    int status = -1, wstatus;
    pid_t pid;

    assert(pipe2(evt, O_NONBLOCK | O_CLOEXEC) == 0);
    assert(pipe2(in, O_NONBLOCK | O_CLOEXEC) == 0);
    assert(pipe2(out, O_NONBLOCK | O_CLOEXEC) == 0);

    /* Fill the pipe that leads to the local process. */
    assert(fcntl(in[1], F_SETPIPE_SZ, sizeof(filler)) >= 0);
    while (write(in[1], filler, sizeof(filler)) > 0)
        ;
    assert(errno == EAGAIN);

    vchan = mmap(NULL, sizeof(*vchan), PROT_READ | PROT_WRITE,
                 MAP_SHARED | MAP_ANONYMOUS, -1, 0);
    assert(vchan != MAP_FAILED);
    memset(vchan, 0, sizeof(*vchan));
    vchan->evt_rfd = evt[0];
    vchan->evt_wfd = evt[1];
    vchan->is_open = 1;
    memcpy(vchan->rx, &hdr, sizeof(hdr));
    memset(vchan->rx + sizeof(hdr), 'B', CHUNK);
    vchan->rx_len = sizeof(hdr) + CHUNK;

    /* The data from the remote side cannot be written, so it is buffered. */
    buffer_init(&stdin_buf);
    scratch.data = scratch_bytes;
    scratch.buflen = sizeof(scratch_bytes);
    assert(handle_remote_data_v2(vchan, in[1], &status, &stdin_buf, false,
                                 false, false, &scratch) == REMOTE_OK);
    assert(buffer_len(&stdin_buf) == CHUNK);

    /* The local process closes its stdin and stdout, the remote side hangs up. */
    close(in[0]);
    close(out[1]);
    vchan->is_open = 0;
    assert(write(evt[1], "x", 1) == 1);

    fflush(stdout);
    pid = fork();
    assert(pid >= 0);
    if (pid == 0) {
        volatile sig_atomic_t sigchld = 0;
        struct process_io_request req = {
            .vchan = vchan,
            .stdin_fd = in[1],
            .stdout_fd = out[0],
            .stderr_fd = -1,
            .data_protocol_version = QREXEC_PROTOCOL_V2,
            .sigchld = &sigchld,
            .stdin_buf = &stdin_buf,
            .logger_fd = -1,
        };
        struct itimerval deadline = { .it_value = { 0, DEADLINE_USEC } };

        setitimer(ITIMER_REAL, &deadline, NULL);
        int rc = qrexec_process_io(&req, NULL);

        (void)rc;
        _exit(buffer_len(&stdin_buf) == 0 ? 0 : 3);
    }
    assert(waitpid(pid, &wstatus, 0) == pid);
    buffer_free(&stdin_buf);
    if (WIFSIGNALED(wstatus)) {
        fprintf(stderr, "FAIL: qrexec_process_io() still running after the "
                "vchan was closed (killed by signal %d)\n", WTERMSIG(wstatus));
        return 1;
    }
    if (WEXITSTATUS(wstatus) != 0) {
        fprintf(stderr, "FAIL: %d bytes still buffered for the closed stdin\n",
                CHUNK);
        return 1;
    }
    puts("ok: qrexec_process_io() returned and released the stdin buffer");
    return 0;
}
