/*
 * Waiting-state check for QubesOS/qubes-core-vchan-xen#49: a vchan server
 * waits in libvchan_wait() for a client from <domid> that never connects.
 * libvchan_wait() checks every 10 s whether <domid> still exists, so after
 * the domain is killed it must return -1 within about 10 s.
 */
#include <stdio.h>
#include <stdlib.h>
#include <time.h>
#include <libvchan.h>

int main(int argc, char **argv)
{
    libvchan_t *ctrl;
    time_t start;
    int ret;

    if (argc != 3) {
        fprintf(stderr, "usage: %s <server domid> <port>\n", argv[0]);
        return 2;
    }
    ctrl = libvchan_server_init(atoi(argv[1]), atoi(argv[2]), 1024, 1024);
    if (!ctrl) {
        perror("libvchan_server_init");
        return 1;
    }
    printf("waiting for a client from domain %s\n", argv[1]);
    fflush(stdout);
    start = time(NULL);
    ret = libvchan_wait(ctrl);
    printf("libvchan_wait returned %d after %ld s; libvchan_is_open: %d\n",
           ret, (long)(time(NULL) - start), libvchan_is_open(ctrl));
    libvchan_close(ctrl);
    return 0;
}
