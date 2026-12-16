#include <libxenvchan.h>
#include <signal.h>
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <time.h>
#include <unistd.h>

static volatile sig_atomic_t stop = 0;
static void on_sig(int s) { (void)s; stop = 1; }

struct msg_header {
    uint32_t type;
    uint32_t len;
};

struct peer_info {
    uint32_t version;
};

static uint64_t now_ns(void) {
    struct timespec ts;
    clock_gettime(CLOCK_MONOTONIC, &ts);
    return (uint64_t)ts.tv_sec * 1000000000ULL + (uint64_t)ts.tv_nsec;
}

static void write_ring_bytes(struct libxenvchan *ctrl, uint32_t offset,
                             const void *src, size_t len) {
    uint32_t rsize = 1U << ctrl->write.order;
    uint32_t idx = offset & (rsize - 1);
    uint32_t first = rsize - idx;
    if (first > len)
        first = len;
    memcpy((unsigned char *)ctrl->write.buffer + idx, src, first);
    if (first < len)
        memcpy(ctrl->write.buffer, (const unsigned char *)src + first, len - first);
}

int main(int argc, char **argv) {
    if (argc < 3) {
        fprintf(stderr, "usage: %s <control|flip-send|flip-recv|qrexec-flip> <port> [msg_size]\n", argv[0]);
        return 2;
    }
    const char *mode = argv[1];
    int port = atoi(argv[2]);
    uint32_t msg_size = argc > 3 ? (uint32_t)atoi(argv[3]) : 64;

    signal(SIGINT, on_sig);
    signal(SIGTERM, on_sig);
    setvbuf(stdout, NULL, _IOLBF, 0);
    setvbuf(stderr, NULL, _IOLBF, 0);

    char xs_path[128];
    snprintf(xs_path, sizeof(xs_path), "data/vchan/0/%d", port);

    struct libxenvchan *ctrl = libxenvchan_server_init(NULL, 0, xs_path, 4096, 4096);
    if (!ctrl) {
        fprintf(stderr, "libxenvchan_server_init(%s) failed\n", xs_path);
        return 1;
    }
    ctrl->blocking = 1;
    printf("GUEST_SERVER_READY mode=%s xs_path=%s pid=%d\n", mode, xs_path, getpid());

    while (!stop && libxenvchan_is_open(ctrl) == 2) {
        libxenvchan_wait(ctrl);
    }
    if (stop || !libxenvchan_is_open(ctrl)) {
        libxenvchan_close(ctrl);
        return 1;
    }
    printf("GUEST_CLIENT_CONNECTED\n");

    if (strcmp(mode, "control") == 0) {
        while (!stop)
            sleep(1);
    } else if (strcmp(mode, "flip-send") == 0) {
        uint32_t rsize = 1U << ctrl->read.order;
        volatile uint32_t *cons = &ctrl->read.shr->cons;
        volatile uint32_t *prod = &ctrl->read.shr->prod;
        int round = 0;
        while (!stop && libxenvchan_is_open(ctrl)) {
            round++;
            uint32_t start_p = *prod;
            *cons = start_p;
            __sync_synchronize();
            xenevtchn_notify(ctrl->event, ctrl->event_port);
            uint64_t t0 = now_ns();
            while (!stop && *prod == start_p && (now_ns() - t0) < 30000000ULL) {
                *cons = *prod;
            }
            if (*prod == start_p) {
                *cons = start_p - rsize;
                __sync_synchronize();
                usleep(100000);
                continue;
            }
            t0 = now_ns();
            while (!stop && (now_ns() - t0) < 8000000ULL) {
                uint32_t p = *prod;
                *cons = p;
                __sync_synchronize();
                for (volatile int d = 0; d < 15; d++) {}
                p = *prod;
                *cons = p - rsize;
                __sync_synchronize();
                for (volatile int d = 0; d < 15; d++) {}
            }
            uint32_t p = *prod;
            *cons = p - rsize;
            __sync_synchronize();
            usleep(200000);
        }
        printf("FLIP_SEND_DONE rounds=%d\n", round);
    } else if (strcmp(mode, "flip-recv") == 0) {
        uint32_t rsize = 1U << ctrl->write.order;
        volatile uint32_t *cons = &ctrl->write.shr->cons;
        volatile uint32_t *prod = &ctrl->write.shr->prod;
        memset(ctrl->write.buffer, 'B', rsize);
        int round = 0;
        while (!stop && libxenvchan_is_open(ctrl)) {
            round++;
            uint32_t start_c = *cons;
            *prod = start_c + msg_size;
            __sync_synchronize();
            xenevtchn_notify(ctrl->event, ctrl->event_port);
            uint64_t t0 = now_ns();
            while (!stop && *cons == start_c && (now_ns() - t0) < 30000000ULL) {
                *prod = *cons + msg_size;
            }
            if (*cons == start_c) {
                *prod = start_c;
                __sync_synchronize();
                usleep(100000);
                continue;
            }
            t0 = now_ns();
            while (!stop && (now_ns() - t0) < 8000000ULL) {
                uint32_t c = *cons;
                *prod = c + msg_size;
                __sync_synchronize();
                for (volatile int d = 0; d < 15; d++) {}
                c = *cons;
                *prod = c;
                __sync_synchronize();
                for (volatile int d = 0; d < 15; d++) {}
            }
            uint32_t c = *cons;
            *prod = c;
            __sync_synchronize();
            usleep(200000);
        }
        printf("FLIP_RECV_DONE rounds=%d\n", round);
    } else if (strcmp(mode, "qrexec-flip") == 0) {
        struct msg_header hdr = { .type = 0x300, .len = sizeof(struct peer_info) };
        struct peer_info info = { .version = 4 };
        if (libxenvchan_send(ctrl, &hdr, sizeof(hdr)) != (int)sizeof(hdr) ||
            libxenvchan_send(ctrl, &info, sizeof(info)) != (int)sizeof(info)) {
            fprintf(stderr, "failed sending HELLO\n");
            libxenvchan_close(ctrl);
            return 1;
        }
        struct msg_header rhdr;
        struct peer_info rinfo;
        if (libxenvchan_recv(ctrl, &rhdr, sizeof(rhdr)) != (int)sizeof(rhdr) ||
            libxenvchan_recv(ctrl, &rinfo, sizeof(rinfo)) != (int)sizeof(rinfo)) {
            fprintf(stderr, "failed recving HELLO\n");
            libxenvchan_close(ctrl);
            return 1;
        }
        printf("QREXEC_HANDSHAKE_OK proto=%u\n", rinfo.version);

        struct msg_header thdr = { .type = 0x211, .len = 112 };
        unsigned char zeros[112];
        memset(zeros, 0, sizeof(zeros));

        volatile uint32_t *wr_cons = &ctrl->write.shr->cons;
        volatile uint32_t *wr_prod = &ctrl->write.shr->prod;
        volatile uint32_t *rd_cons = &ctrl->read.shr->cons;
        volatile uint32_t *rd_prod = &ctrl->read.shr->prod;

        int round = 0;
        while (!stop && libxenvchan_is_open(ctrl)) {
            round++;
            *rd_cons = *rd_prod;
            __sync_synchronize();

            uint32_t c0 = *wr_cons;
            write_ring_bytes(ctrl, c0, &thdr, sizeof(thdr));
            write_ring_bytes(ctrl, c0 + sizeof(thdr), zeros, sizeof(zeros));
            __sync_synchronize();

            *wr_prod = c0 + sizeof(thdr);
            __sync_synchronize();
            xenevtchn_notify(ctrl->event, ctrl->event_port);

            uint64_t t0 = now_ns();
            while (!stop && *wr_cons == c0 && (now_ns() - t0) < 30000000ULL) {}
            if (*wr_cons == c0) {
                usleep(50000);
                continue;
            }

            uint32_t c1 = *wr_cons;
            if (c1 == c0 + sizeof(thdr)) {
                t0 = now_ns();
                int toggled = 0;
                while (!stop && *wr_cons == c1 && (now_ns() - t0) < 10000000ULL) {
                    *wr_prod = c1 + sizeof(zeros);
                    __sync_synchronize();
                    if (toggled == 0)
                        xenevtchn_notify(ctrl->event, ctrl->event_port);
                    toggled++;
                    for (volatile int d = 0; d < 25; d++) {}
                    *wr_prod = c1;
                    __sync_synchronize();
                    for (volatile int d = 0; d < 25; d++) {}
                }
                if (*wr_cons == c1) {
                    *wr_prod = c1;
                    __sync_synchronize();
                    usleep(400000);
                }
            }
        }
        printf("QREXEC_FLIP_DONE rounds=%d\n", round);
    }

    libxenvchan_close(ctrl);
    return 0;
}
