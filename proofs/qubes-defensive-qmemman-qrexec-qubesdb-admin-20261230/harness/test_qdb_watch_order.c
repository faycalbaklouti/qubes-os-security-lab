/*
 * Watch events that arrive before the response to a command are queued by
 * the client library. They must be returned by qdb_read_watch() in the order
 * in which the daemon sent them.
 *
 * The client library is linked from source. The connection to the daemon is
 * replaced by a socketpair, whose other end is played by this program.
 */
#include <assert.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <sys/socket.h>
#include <unistd.h>

#include <qubesdb.h>
#include <qubesdb-client.h>

static int client_end;
static int daemon_end;

/* qdb_open() connects to the daemon socket, hand out the socketpair instead */
int connect(int fd, const struct sockaddr *addr, socklen_t len)
{
    (void)addr;
    (void)len;
    return dup2(client_end, fd) == fd ? 0 : -1;
}

static void send_frame(int type, const char *path)
{
    struct qdb_hdr hdr = { .type = type };

    strncpy(hdr.path, path, sizeof(hdr.path) - 1);
    assert(write(daemon_end, &hdr, sizeof(hdr)) == (ssize_t)sizeof(hdr));
}

static void expect_watch(qdb_handle_t h, const char *expected)
{
    char *path = qdb_read_watch(h);

    if (!path || strcmp(path, expected)) {
        fprintf(stderr, "FAIL: expected watch event %s, got %s\n", expected,
                path ? path : "(none)");
        exit(1);
    }
    free(path);
}

int main(void)
{
    int sv[2];
    qdb_handle_t h;

    assert(socketpair(AF_UNIX, SOCK_STREAM, 0, sv) == 0);
    client_end = sv[1];
    daemon_end = sv[0];
    h = qdb_open(NULL);
    assert(h != NULL);

    send_frame(QDB_RESP_WATCH, "/first");
    send_frame(QDB_RESP_WATCH, "/second");
    send_frame(QDB_RESP_WATCH, "/third");
    send_frame(QDB_RESP_OK, "/path");
    assert(qdb_watch(h, "/path") == 1);

    expect_watch(h, "/first");
    expect_watch(h, "/second");
    expect_watch(h, "/third");

    qdb_close(h);
    close(client_end);
    close(daemon_end);
    puts("ok: watch events are returned in the order they were received");
    return 0;
}
