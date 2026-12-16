#include <errno.h>
#include <libvchan.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <time.h>
#include <unistd.h>

static double now_sec(void) {
    struct timespec ts;
    clock_gettime(CLOCK_MONOTONIC, &ts);
    return ts.tv_sec + ts.tv_nsec * 1e-9;
}

int main(int argc, char **argv) {
    if (argc < 4) {
        fprintf(stderr, "usage: %s <send|write|recv|read|control-send> <domid> <port> [iters] [msg_size]\n", argv[0]);
        return 2;
    }
    const char *mode = argv[1];
    int domid = atoi(argv[2]);
    int port = atoi(argv[3]);
    int iters = argc > 4 ? atoi(argv[4]) : 50000;
    size_t msg_size = argc > 5 ? (size_t)atoi(argv[5]) : 64;

    setvbuf(stdout, NULL, _IOLBF, 0);
    setvbuf(stderr, NULL, _IOLBF, 0);

    printf("DOM0_TEST mode=%s domid=%d port=%d iters=%d size=%zu pid=%d\n",
           mode, domid, port, iters, msg_size, getpid());

    libvchan_t *ctrl = libvchan_client_init(domid, port);
    if (!ctrl) {
        fprintf(stderr, "libvchan_client_init failed\n");
        return 1;
    }
    printf("CONNECTED t=%.3f fd=%d\n", now_sec(), libvchan_fd_for_select(ctrl));

    char *buf = calloc(1, msg_size > 4096 ? msg_size : 4096);
    if (!buf)
        return 1;
    memset(buf, 'A', msg_size);

    int done = 0;
    double t0 = now_sec();
    if (strcmp(mode, "control-send") == 0) {
        int i;
        for (i = 0; i < 10000; i++) {
            int r = libvchan_send(ctrl, buf, 512);
            if (r < 0) {
                printf("RESULT=ERR_RETURNED i=%d ret=%d elapsed=%.3f\n", i, r, now_sec() - t0);
                libvchan_close(ctrl);
                free(buf);
                return 0;
            }
            done++;
        }
    } else if (strcmp(mode, "send") == 0) {
        for (int i = 0; i < iters; i++) {
            int r = libvchan_send(ctrl, buf, msg_size);
            if (r < 0) {
                printf("RESULT=ERR_RETURNED i=%d ret=%d elapsed=%.3f\n", i, r, now_sec() - t0);
                libvchan_close(ctrl);
                free(buf);
                return 0;
            }
            done++;
        }
    } else if (strcmp(mode, "write") == 0) {
        for (int i = 0; i < iters; i++) {
            int r = libvchan_write(ctrl, buf, msg_size);
            if (r < 0) {
                printf("RESULT=ERR_RETURNED i=%d ret=%d elapsed=%.3f\n", i, r, now_sec() - t0);
                libvchan_close(ctrl);
                free(buf);
                return 0;
            }
            done++;
        }
    } else if (strcmp(mode, "recv") == 0) {
        for (int i = 0; i < iters; i++) {
            int r = libvchan_recv(ctrl, buf, msg_size);
            if (r < 0) {
                printf("RESULT=ERR_RETURNED i=%d ret=%d elapsed=%.3f\n", i, r, now_sec() - t0);
                libvchan_close(ctrl);
                free(buf);
                return 0;
            }
            done++;
        }
    } else if (strcmp(mode, "read") == 0) {
        for (int i = 0; i < iters; i++) {
            int r = libvchan_read(ctrl, buf, msg_size);
            if (r < 0) {
                printf("RESULT=ERR_RETURNED i=%d ret=%d elapsed=%.3f\n", i, r, now_sec() - t0);
                libvchan_close(ctrl);
                free(buf);
                return 0;
            }
            done++;
        }
    } else {
        fprintf(stderr, "unknown mode %s\n", mode);
        libvchan_close(ctrl);
        free(buf);
        return 2;
    }

    printf("RESULT=COMPLETED done=%d elapsed=%.3f\n", done, now_sec() - t0);
    libvchan_close(ctrl);
    free(buf);
    return 0;
}
