/* qdb_read_watch() on a daemon that closed the connection must forget the
 * dead descriptor, like get_response() does. */
#include <assert.h>
#include <errno.h>
#include <stdio.h>
#include <string.h>
#include <sys/socket.h>
#include <unistd.h>
#include <qubesdb.h>
#include <qubesdb-client.h>

#include "qdb-client.c"

int main(void) {
    int sv[2];
    struct qdb_handle h;
    char *watch;

    assert(socketpair(AF_UNIX, SOCK_STREAM, 0, sv) == 0);
    memset(&h, 0, sizeof(h));
    h.fd = sv[0];
    h.connected = 1;
    close(sv[1]);

    errno = 0;
    watch = qdb_read_watch(&h);
    assert(watch == NULL);
    assert(errno == EPIPE);
    printf("after EOF: connected=%d fd=%d\n", h.connected, h.fd);
    assert(h.connected == 0);
    assert(h.fd == -1);
    return 0;
}
