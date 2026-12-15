/*
 * hcall_bench: time hypercalls issued from dom0 through
 * /dev/xen/privcmd, for the spec-ctrl=lock-harden cost (recheck).
 *   xenver  XENVER_version       (no lock taken: control)
 *   evtchn  EVTCHNOP_status      (read_lock of the domain's event_lock)
 *   yield   SCHEDOP_yield        (scheduler run-queue lock, schedule())
 * Prints one "RUN <op> <threads> <calls> <ns_per_call>" line per run;
 * with N threads, ns_per_call is wall time / total calls.
 */
#define _GNU_SOURCE
#include <errno.h>
#include <fcntl.h>
#include <pthread.h>
#include <sched.h>
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <sys/ioctl.h>
#include <sys/mman.h>
#include <time.h>
#include <unistd.h>

struct privcmd_hypercall {
    uint64_t op;
    uint64_t arg[5];
};
#define IOCTL_PRIVCMD_HYPERCALL \
    _IOC(_IOC_NONE, 'P', 0, sizeof(struct privcmd_hypercall))

#define HYPERVISOR_xen_version     17
#define HYPERVISOR_sched_op        29
#define HYPERVISOR_event_channel_op 32
#define XENVER_version 0
#define SCHEDOP_yield 0
#define EVTCHNOP_status 5

struct evtchn_status {
    uint16_t dom;
    uint32_t port;
    uint32_t status;
    uint32_t vcpu;
    uint32_t u[2];
};

struct worker {
    int fd;
    int op;
    uint64_t calls;
    int cpu;
    pthread_barrier_t *bar;
    int err;
};

static int one_call(int fd, int op, struct evtchn_status *st)
{
    struct privcmd_hypercall hc = { 0 };

    switch ( op )
    {
    case 0:
        hc.op = HYPERVISOR_xen_version;
        hc.arg[0] = XENVER_version;
        break;
    case 1:
        hc.op = HYPERVISOR_event_channel_op;
        hc.arg[0] = EVTCHNOP_status;
        hc.arg[1] = (uint64_t)(uintptr_t)st;
        st->dom = 0x7FF0;
        st->port = 1;
        break;
    default:
        hc.op = HYPERVISOR_sched_op;
        hc.arg[0] = SCHEDOP_yield;
        break;
    }
    return ioctl(fd, IOCTL_PRIVCMD_HYPERCALL, &hc);
}

static void *run(void *p)
{
    struct worker *w = p;
    struct evtchn_status st;
    cpu_set_t set;

    CPU_ZERO(&set);
    CPU_SET(w->cpu, &set);
    sched_setaffinity(0, sizeof(set), &set);
    mlock(&st, sizeof(st));
    pthread_barrier_wait(w->bar);
    for ( uint64_t i = 0; i < w->calls; i++ )
        if ( one_call(w->fd, w->op, &st) < 0 && w->op != 1 )
        {
            w->err = errno;
            break;
        }
    return NULL;
}

static double now_ns(void)
{
    struct timespec ts;

    clock_gettime(CLOCK_MONOTONIC, &ts);
    return ts.tv_sec * 1e9 + ts.tv_nsec;
}

int main(int argc, char **argv)
{
    static const char *names[] = { "xenver", "evtchn", "yield" };
    int op, threads, runs, fd;
    uint64_t calls;

    if ( argc != 5 )
    {
        fprintf(stderr, "usage: %s <xenver|evtchn|yield> <threads> <calls_per_thread> <runs>\n",
                argv[0]);
        return 2;
    }
    for ( op = 0; op < 3 && strcmp(argv[1], names[op]); op++ )
        ;
    if ( op == 3 )
        return 2;
    threads = atoi(argv[2]);
    calls = strtoull(argv[3], NULL, 0);
    runs = atoi(argv[4]);
    fd = open("/dev/xen/privcmd", O_RDWR);
    if ( fd < 0 )
    {
        perror("open /dev/xen/privcmd");
        return 1;
    }
    {
        struct evtchn_status st;
        int rc = one_call(fd, op, &st);

        printf("PROBE op=%s rc=%d errno=%d status=%u\n", names[op], rc,
               rc < 0 ? errno : 0, op == 1 ? st.status : 0);
    }
    for ( int r = 0; r < runs; r++ )
    {
        pthread_t tid[64];
        struct worker w[64];
        pthread_barrier_t bar;
        double t0, t1;

        pthread_barrier_init(&bar, NULL, threads + 1);
        for ( int i = 0; i < threads; i++ )
        {
            w[i] = (struct worker){ fd, op, calls, i, &bar, 0 };
            pthread_create(&tid[i], NULL, run, &w[i]);
        }
        pthread_barrier_wait(&bar);
        t0 = now_ns();
        for ( int i = 0; i < threads; i++ )
            pthread_join(tid[i], NULL);
        t1 = now_ns();
        for ( int i = 0; i < threads; i++ )
            if ( w[i].err )
                fprintf(stderr, "thread %d errno %d\n", i, w[i].err);
        printf("RUN %s %d %llu %.1f\n", names[op], threads,
               (unsigned long long)(calls * threads),
               (t1 - t0) / (double)(calls * threads));
        fflush(stdout);
        pthread_barrier_destroy(&bar);
    }
    return 0;
}
