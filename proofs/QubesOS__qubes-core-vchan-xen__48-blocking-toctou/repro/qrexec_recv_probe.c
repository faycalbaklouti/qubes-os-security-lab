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

struct exec_params_hdr {
    uint32_t connect_domain;
    uint32_t connect_port;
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

int main(void) {
    signal(SIGINT, on_sig);
    signal(SIGTERM, on_sig);
    setvbuf(stdout, NULL, _IOLBF, 0);
    setvbuf(stderr, NULL, _IOLBF, 0);

    const char *xs_path = "data/vchan/0/512";
    struct libxenvchan *ctrl = libxenvchan_server_init(NULL, 0, xs_path, 4096, 4096);
    if (!ctrl) {
        fprintf(stderr, "libxenvchan_server_init(%s) failed\n", xs_path);
        return 1;
    }
    ctrl->blocking = 1;
    printf("QREXEC_RECV_PROBE_READY pid=%d\n", getpid());

    while (!stop && libxenvchan_is_open(ctrl) == 2)
        libxenvchan_wait(ctrl);
    if (stop || !libxenvchan_is_open(ctrl)) {
        libxenvchan_close(ctrl);
        return 1;
    }

    struct msg_header hdr = { .type = 0x300, .len = sizeof(struct peer_info) };
    struct peer_info info = { .version = 4 };
    if (libxenvchan_send(ctrl, &hdr, sizeof(hdr)) != (int)sizeof(hdr) ||
        libxenvchan_send(ctrl, &info, sizeof(info)) != (int)sizeof(info)) {
        fprintf(stderr, "send HELLO failed\n");
        libxenvchan_close(ctrl);
        return 1;
    }
    struct msg_header rhdr;
    struct peer_info rinfo;
    if (libxenvchan_recv(ctrl, &rhdr, sizeof(rhdr)) != (int)sizeof(rhdr) ||
        libxenvchan_recv(ctrl, &rinfo, sizeof(rinfo)) != (int)sizeof(rinfo)) {
        fprintf(stderr, "recv HELLO failed\n");
        libxenvchan_close(ctrl);
        return 1;
    }
    printf("QREXEC_RECV_PROBE_CONNECTED proto=%u\n", rinfo.version);

    struct msg_header thdr = { .type = 0x211, .len = sizeof(struct exec_params_hdr) };
    struct exec_params_hdr params = { .connect_domain = 0, .connect_port = 513 };

    volatile uint32_t *wr_cons = &ctrl->write.shr->cons;
    volatile uint32_t *wr_prod = &ctrl->write.shr->prod;

    int round = 0;
    while (!stop && libxenvchan_is_open(ctrl)) {
        round++;
        uint32_t c0 = *wr_cons;
        write_ring_bytes(ctrl, c0, &thdr, sizeof(thdr));
        write_ring_bytes(ctrl, c0 + sizeof(thdr), &params, sizeof(params));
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
            int wait_rounds = 0;
            while (!stop && libxenvchan_is_open(ctrl) && *wr_cons == c1) {
                wait_rounds++;
                t0 = now_ns();
                int notified = 0;
                while (!stop && *wr_cons == c1 && (now_ns() - t0) < 15000000ULL) {
                    *wr_prod = c1 + sizeof(params);
                    __sync_synchronize();
                    if (!notified) {
                        xenevtchn_notify(ctrl->event, ctrl->event_port);
                        notified = 1;
                    }
                    for (volatile int d = 0; d < 20; d++) {}
                    *wr_prod = c1;
                    __sync_synchronize();
                    for (volatile int d = 0; d < 20; d++) {}
                }
                if (*wr_cons == c1) {
                    *wr_prod = c1;
                    __sync_synchronize();
                    usleep(400000);
                    if (wait_rounds >= 10) {
                        *wr_prod = c1 + sizeof(params);
                        __sync_synchronize();
                        xenevtchn_notify(ctrl->event, ctrl->event_port);
                        usleep(100000);
                    }
                }
            }
        }
    }
    printf("QREXEC_RECV_PROBE_DONE rounds=%d\n", round);
    libxenvchan_close(ctrl);
    return 0;
}
