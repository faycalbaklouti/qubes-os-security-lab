/*
 * Links the real vchan/init.c and vchan/io.c against the stand-ins in
 * stubs/ and checks that failed and abandoned client connections release
 * everything they allocated.  Prints one PASS or FAIL line per check and
 * exits with the number of failures.
 */
#include <fcntl.h>
#include <stdarg.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <unistd.h>
#include "libvchan.h"

extern int stub_open_xs, stub_open_xc, stub_peer_alive;

/* Remember the last asprintf() result to see whether it gets freed. */
int __real_asprintf(char **strp, const char *fmt, ...);
void __real_free(void *ptr);
static void *last_asprintf_ptr;
static int last_asprintf_freed;

int __wrap_asprintf(char **strp, const char *fmt, ...)
{
    va_list ap;
    int ret;

    va_start(ap, fmt);
    ret = vasprintf(strp, fmt, ap);
    va_end(ap);
    if (ret >= 0) {
        last_asprintf_ptr = *strp;
        last_asprintf_freed = 0;
    }
    return ret;
}

void __wrap_free(void *ptr)
{
    if (ptr && ptr == last_asprintf_ptr)
        last_asprintf_freed = 1;
    __real_free(ptr);
}

static int failures;

static void check(int ok, const char *name)
{
    printf("%s: %s\n", ok ? "PASS" : "FAIL", name);
    if (!ok)
        failures++;
}

static int count_open_fds(void)
{
    int count = 0;

    for (int fd = 0; fd < 1024; ++fd)
        if (fcntl(fd, F_GETFD) != -1)
            count++;
    return count;
}

int main(void)
{
    int fds_before = count_open_fds();
    int xs_before, xc_before;
    libvchan_t *v;
    int watch_fd = -1;

    /* the remote domain is dead: libvchan_client_init() has to fail */
    stub_peer_alive = 0;
    v = libvchan_client_init(42, 4713);
    check(v == NULL, "client_init to a dead domain returns NULL");
    check(stub_open_xs == 0, "client_init failure closes its XenStore handle");
    check(stub_open_xc == 0, "client_init failure closes its Xen control handle");
    check(count_open_fds() == fds_before,
          "client_init failure leaves no file descriptor open");

    /* a client still waiting for its server is closed */
    stub_peer_alive = 1;
    last_asprintf_ptr = NULL;
    xs_before = stub_open_xs;
    xc_before = stub_open_xc;
    fds_before = count_open_fds();
    v = libvchan_client_init_async(42, 4713, &watch_fd);
    check(v != NULL, "client_init_async returns a handle");
    check(v && libvchan_client_init_async_finish(v, true) == 1,
          "client_init_async_finish waits for the server");
    if (v)
        libvchan_close(v);
    check(last_asprintf_ptr != NULL, "the pending client holds a XenStore path");
    check(last_asprintf_freed, "closing a pending client frees its XenStore path");
    check(stub_open_xs == xs_before && stub_open_xc == xc_before,
          "closing a pending client closes both handles");
    check(count_open_fds() == fds_before,
          "closing a pending client leaves no file descriptor open");

    return failures;
}
