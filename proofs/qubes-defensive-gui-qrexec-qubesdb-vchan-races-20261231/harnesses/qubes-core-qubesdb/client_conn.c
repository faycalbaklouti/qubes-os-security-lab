/*
 * Checks for libqubesdb's client connection handling. The test includes the
 * real client/qdb-client.c, so it exercises the shipped code and not a copy.
 *
 * - get_response() has to drop the connection whenever it fails to read a
 *   whole reply header, so that the next command reconnects instead of
 *   reading half a reply.
 * - A read that a signal interrupts has to be repeated, not treated as a
 *   broken connection.
 * - send_command_to_daemon() has to reach its EPIPE reconnect path instead of
 *   killing a caller that keeps the default SIGPIPE action.
 */
#include <errno.h>
#include <signal.h>
#include <stdio.h>
#include <sys/wait.h>
#include <unistd.h>

/* Make the first read() of a check fail with EINTR, as a signal would. */
static int interrupt_next_read;

static ssize_t real_read(int fd, void *buf, size_t count) {
    return read(fd, buf, count);
}

static ssize_t interrupted_read(int fd, void *buf, size_t count) {
    if (interrupt_next_read) {
        interrupt_next_read = 0;
        errno = EINTR;
        return -1;
    }
    return real_read(fd, buf, count);
}

#define read interrupted_read
#include QDB_CLIENT_SOURCE

static int failures;

#define CHECK(cond, what) do {                                          \
    int ok_ = !!(cond);                                                 \
    printf("%s: %s\n", ok_ ? "ok" : "FAIL", what);                      \
    if (!ok_)                                                           \
        failures++;                                                     \
} while (0)

static struct qdb_handle *handle_on(int fd) {
    struct qdb_handle *h = calloc(1, sizeof(*h));

    h->fd = fd;
    h->connected = 1;
    return h;
}

static void check_short_header(void) {
    int sv[2];
    struct qdb_hdr hdr;
    char half[16] = { 0 };
    struct qdb_handle *h;
    int ret;

    assert(socketpair(AF_UNIX, SOCK_STREAM, 0, sv) == 0);
    h = handle_on(sv[0]);
    assert(write(sv[1], half, sizeof(half)) == sizeof(half));
    ret = get_response(h, &hdr);
    CHECK(ret == 0, "short reply header: get_response() fails");
    CHECK(!h->connected && h->fd == -1,
            "short reply header: connection is dropped");
    close(sv[1]);
    free(h);
}

static void check_reset(void) {
    int sv[2];
    struct qdb_hdr hdr;
    struct qdb_handle *h;
    int ret;

    assert(socketpair(AF_UNIX, SOCK_STREAM, 0, sv) == 0);
    h = handle_on(sv[0]);
    /* the peer closes with our command unread, which reads as ECONNRESET */
    assert(write(sv[0], "x", 1) == 1);
    close(sv[1]);
    ret = get_response(h, &hdr);
    CHECK(ret == 0 && errno == EPIPE, "reset: get_response() fails with EPIPE");
    CHECK(!h->connected && h->fd == -1, "reset: connection is dropped");
    free(h);
}

static void check_eof(void) {
    int sv[2];
    struct qdb_hdr hdr;
    struct qdb_handle *h;

    assert(socketpair(AF_UNIX, SOCK_STREAM, 0, sv) == 0);
    h = handle_on(sv[0]);
    close(sv[1]);
    CHECK(get_response(h, &hdr) == 0 && !h->connected && h->fd == -1,
            "EOF: connection is dropped as before");
    free(h);
}

static void check_whole_header(void) {
    int sv[2];
    struct qdb_hdr hdr, sent = { .type = QDB_RESP_OK };
    struct qdb_handle *h;

    assert(socketpair(AF_UNIX, SOCK_STREAM, 0, sv) == 0);
    h = handle_on(sv[0]);
    assert(write(sv[1], &sent, sizeof(sent)) == sizeof(sent));
    CHECK(get_response(h, &hdr) == 1 && hdr.type == QDB_RESP_OK &&
            h->connected, "whole header: reply is returned, connection kept");
    close(sv[0]);
    close(sv[1]);
    free(h);
}

static void check_interrupted_read(void) {
    int sv[2];
    struct qdb_hdr hdr, sent = { .type = QDB_RESP_OK };
    struct qdb_handle *h;

    assert(socketpair(AF_UNIX, SOCK_STREAM, 0, sv) == 0);
    h = handle_on(sv[0]);
    assert(write(sv[1], &sent, sizeof(sent)) == sizeof(sent));
    interrupt_next_read = 1;
    CHECK(get_response(h, &hdr) == 1 && hdr.type == QDB_RESP_OK &&
            h->connected, "interrupted read: repeated, connection kept");
    close(sv[0]);
    close(sv[1]);
    free(h);
}

static void check_sigpipe(void) {
    pid_t pid = fork();
    int status;

    assert(pid >= 0);
    if (pid == 0) {
        int sv[2];
        struct qdb_hdr hdr = { .type = QDB_CMD_READ };
        struct qdb_handle *h;

        signal(SIGPIPE, SIG_DFL);
        assert(socketpair(AF_UNIX, SOCK_STREAM, 0, sv) == 0);
        h = handle_on(sv[0]);
        h->vmname = NULL;
        close(sv[1]);
        /* no daemon listens here, so the reconnect fails and we return */
        _exit(send_command_to_daemon(h, &hdr, NULL) == 0 && errno == EPIPE ?
                0 : 2);
    }
    assert(waitpid(pid, &status, 0) == pid);
    CHECK(WIFEXITED(status) && WEXITSTATUS(status) == 0,
            "closed daemon socket: EPIPE reaches the reconnect path");
    if (WIFSIGNALED(status))
        printf("    killed by signal %d\n", WTERMSIG(status));
}

int main(void) {
    check_whole_header();
    check_eof();
    check_short_header();
    check_reset();
    check_interrupted_read();
    check_sigpipe();
    printf("%s\n", failures ? "qdb client checks FAILED" : "qdb client checks passed");
    return failures != 0;
}
