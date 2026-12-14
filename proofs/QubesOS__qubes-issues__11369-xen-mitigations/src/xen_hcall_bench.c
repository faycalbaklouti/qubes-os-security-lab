
#define _GNU_SOURCE
#include <stdio.h>
#include <stdlib.h>
#include <stdint.h>
#include <string.h>
#include <fcntl.h>
#include <unistd.h>
#include <time.h>
#include <errno.h>
#include <pthread.h>
#include <sys/ioctl.h>

/* Linux privcmd ioctl definition (include/uapi/xen/privcmd.h) */
struct privcmd_hypercall {
    uint64_t op;
    uint64_t arg[5];
};
#define IOCTL_PRIVCMD_HYPERCALL _IOC(_IOC_NONE, 'P', 0, sizeof(struct privcmd_hypercall))

/* Xen hypercall numbers */
#define __HYPERVISOR_xen_version     17
#define __HYPERVISOR_sched_op        29
#define __HYPERVISOR_event_channel_op 32
#define __HYPERVISOR_sysctl          35

#define XENVER_version 0
#define SCHEDOP_yield  0
#define EVTCHNOP_status 5

struct evtchn_status {
    uint16_t dom;
    uint32_t port;
    uint32_t status;
    uint32_t vcpu;
    union {
        struct { uint16_t dom; } unbound;
        struct { uint16_t dom; uint32_t port; } interdomain;
        uint32_t pirq;
        uint32_t virq;
    } u;
};

static inline uint64_t mono_ns(void) {
    struct timespec ts;
    clock_gettime(CLOCK_MONOTONIC, &ts);
    return (uint64_t)ts.tv_sec * 1000000000ULL + (uint64_t)ts.tv_nsec;
}

struct worker_arg {
    int fd;
    int op_mode; /* 0 = xen_version, 1 = evtchn_status (takes domain event_lock spinlock!), 2 = sched_yield (takes runqueue spinlock!) */
    int iters;
    double elapsed_ns;
    int errors;
};

static void *worker(void *argp) {
    struct worker_arg *a = (struct worker_arg *)argp;
    struct evtchn_status st;
    struct privcmd_hypercall hc;
    memset(&hc, 0, sizeof(hc));
    uint64_t t0 = mono_ns();
    int errs = 0;
    for (int i = 0; i < a->iters; i++) {
        if (a->op_mode == 0) {
            hc.op = __HYPERVISOR_xen_version;
            hc.arg[0] = XENVER_version;
            hc.arg[1] = 0;
        } else if (a->op_mode == 1) {
            memset(&st, 0, sizeof(st));
            st.dom = 0; /* DOMID_SELF / dom0 -> takes d->event_lock spinlock inside Xen! */
            st.port = 1;
            hc.op = __HYPERVISOR_event_channel_op;
            hc.arg[0] = EVTCHNOP_status;
            hc.arg[1] = (uint64_t)(uintptr_t)&st;
        } else {
            hc.op = __HYPERVISOR_sched_op;
            hc.arg[0] = SCHEDOP_yield;
            hc.arg[1] = 0;
        }
        int r = ioctl(a->fd, IOCTL_PRIVCMD_HYPERCALL, &hc);
        if (r < 0 && a->op_mode != 1) errs++;
    }
    uint64_t t1 = mono_ns();
    a->elapsed_ns = (double)(t1 - t0);
    a->errors = errs;
    return NULL;
}

static double run_mode(int fd, int mode, int threads, int iters) {
    pthread_t tids[16];
    struct worker_arg args[16];
    uint64_t t0 = mono_ns();
    for (int t = 0; t < threads; t++) {
        args[t].fd = fd;
        args[t].op_mode = mode;
        args[t].iters = iters;
        args[t].errors = 0;
        pthread_create(&tids[t], NULL, worker, &args[t]);
    }
    for (int t = 0; t < threads; t++) pthread_join(tids[t], NULL);
    uint64_t t1 = mono_ns();
    return (double)(t1 - t0) / (double)(threads * iters); /* ns per op aggregate */
}

int main(int argc, char **argv) {
    int runs = (argc > 1) ? atoi(argv[1]) : 5;
    int threads = (argc > 2) ? atoi(argv[2]) : 4;
    int fd = open("/dev/xen/privcmd", O_RDWR);
    if (fd < 0) { perror("open /dev/xen/privcmd"); return 1; }
    for (int r = 1; r <= runs; r++) {
        double v1 = run_mode(fd, 0, 1, 100000);
        double e1 = run_mode(fd, 1, 1, 100000);
        double eN = run_mode(fd, 1, threads, 50000);
        double y1 = run_mode(fd, 2, 1, 50000);
        double yN = run_mode(fd, 2, threads, 25000);
        printf("HCALL_RUN %d xenver_1t_ns=%.1f evtchn_lock_1t_ns=%.1f evtchn_lock_%dt_ns=%.1f yield_lock_1t_ns=%.1f yield_lock_%dt_ns=%.1f\n",
               r, v1, e1, threads, eN, y1, threads, yN);
        fflush(stdout);
    }
    close(fd);
    return 0;
}
