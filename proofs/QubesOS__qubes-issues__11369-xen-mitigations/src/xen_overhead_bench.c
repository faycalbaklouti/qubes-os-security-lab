
#define _GNU_SOURCE
#include <stdio.h>
#include <stdlib.h>
#include <stdint.h>
#include <string.h>
#include <time.h>
#include <unistd.h>
#include <sched.h>
#include <sys/wait.h>
#include <sys/mman.h>
#include <pthread.h>
#include <immintrin.h>

static inline uint64_t mono_ns(void) {
    struct timespec ts;
    clock_gettime(CLOCK_MONOTONIC, &ts);
    return (uint64_t)ts.tv_sec * 1000000000ULL + (uint64_t)ts.tv_nsec;
}

static void pin_cpu(int cpu) {
    cpu_set_t set;
    CPU_ZERO(&set);
    CPU_SET(cpu, &set);
    sched_setaffinity(0, sizeof(set), &set);
}

/* 1. Syscall getpid latency */
static double bench_syscall(int iters) {
    uint64_t t0 = mono_ns();
    for (int i = 0; i < iters; i++) (void)getpid();
    uint64_t t1 = mono_ns();
    return (double)(t1 - t0) / (double)iters;
}

/* 2. Pipe ping-pong context switch (integer-only vs AVX2-dirty) */
static __attribute__((target("avx2")))
void dirty_avx2(void) {
    __m256i v = _mm256_set1_epi64x(0x55aa55aa55aa55aaULL);
    asm volatile("" : "+x"(v));
}

static double bench_pipe_ctx(int iters, int use_avx) {
    int p1[2], p2[2];
    if (pipe(p1) || pipe(p2)) return -1.0;
    pid_t pid = fork();
    if (pid == 0) {
        pin_cpu(0);
        char b = 0;
        for (int i = 0; i < iters; i++) {
            if (read(p1[0], &b, 1) != 1) _exit(1);
            if (use_avx) dirty_avx2();
            if (write(p2[1], &b, 1) != 1) _exit(1);
        }
        _exit(0);
    }
    pin_cpu(0);
    char b = 1;
    /* warmup */
    uint64_t t0 = mono_ns();
    for (int i = 0; i < iters; i++) {
        if (use_avx) dirty_avx2();
        if (write(p1[1], &b, 1) != 1) break;
        if (read(p2[0], &b, 1) != 1) break;
    }
    uint64_t t1 = mono_ns();
    waitpid(pid, NULL, 0);
    close(p1[0]); close(p1[1]); close(p2[0]); close(p2[1]);
    return (double)(t1 - t0) / (double)(iters * 2); /* ns per single switch */
}

/* 3. mmap+fault+munmap storm (exercises guest page tables + Xen EPT/P2M/hypercalls) */
static double bench_mmap_fault(int iters) {
    uint64_t t0 = mono_ns();
    for (int i = 0; i < iters; i++) {
        char *p = mmap(NULL, 65536, PROT_READ | PROT_WRITE, MAP_PRIVATE | MAP_ANONYMOUS, -1, 0);
        if (p == MAP_FAILED) return -1.0;
        for (int off = 0; off < 65536; off += 4096) p[off] = (char)i;
        munmap(p, 65536);
    }
    uint64_t t1 = mono_ns();
    return (double)(t1 - t0) / (double)iters;
}

/* 4. Multi-process pipe fanout (hackbench-like scheduler + lock stress) */
static double bench_hackbench_lite(int groups, int msgs) {
    uint64_t t0 = mono_ns();
    pid_t pids[64];
    int npids = 0;
    for (int g = 0; g < groups; g++) {
        int fds[2];
        if (pipe(fds)) return -1.0;
        pid_t p = fork();
        if (p == 0) {
            close(fds[1]);
            char buf[64];
            for (int m = 0; m < msgs; m++) {
                ssize_t r = read(fds[0], buf, sizeof(buf));
                if (r <= 0) break;
            }
            _exit(0);
        }
        pids[npids++] = p;
        pid_t p2 = fork();
        if (p2 == 0) {
            close(fds[0]);
            char buf[64] = {0};
            for (int m = 0; m < msgs; m++) {
                if (write(fds[1], buf, sizeof(buf)) != sizeof(buf)) break;
            }
            _exit(0);
        }
        pids[npids++] = p2;
        close(fds[0]); close(fds[1]);
    }
    for (int i = 0; i < npids; i++) waitpid(pids[i], NULL, 0);
    uint64_t t1 = mono_ns();
    return (double)(t1 - t0) / 1e6; /* ms */
}

/* 5. Pure integer vs AVX2 throughput */
static double bench_int_ms(uint64_t iters) {
    uint64_t t0 = mono_ns();
    volatile uint64_t x = 1;
    uint64_t a = 1;
    for (uint64_t i = 0; i < iters; i++) a = a * 6364136223846793005ULL + 1ULL;
    x = a; (void)x;
    uint64_t t1 = mono_ns();
    return (double)(t1 - t0) / 1e6;
}

static __attribute__((target("avx2,fma")))
double bench_avx2_ms(uint64_t iters) {
    uint64_t t0 = mono_ns();
    __m256d a = _mm256_set1_pd(1.000001), b = _mm256_set1_pd(0.999999), c = _mm256_set1_pd(1.000002);
    for (uint64_t i = 0; i < iters; i++) {
        a = _mm256_fmadd_pd(a, b, c);
        b = _mm256_fmadd_pd(b, c, a);
    }
    asm volatile("" :: "x"(a), "x"(b));
    uint64_t t1 = mono_ns();
    return (double)(t1 - t0) / 1e6;
}

int main(int argc, char **argv) {
    int runs = (argc > 1) ? atoi(argv[1]) : 5;
    for (int r = 1; r <= runs; r++) {
        double sc = bench_syscall(200000);
        double ctx_int = bench_pipe_ctx(20000, 0);
        double ctx_avx = bench_pipe_ctx(20000, 1);
        double mm = bench_mmap_fault(5000);
        double hb = bench_hackbench_lite(8, 2000);
        double t_int = bench_int_ms(50000000ULL);
        double t_avx = bench_avx2_ms(50000000ULL);
        printf("RUN %d getpid_ns=%.1f ctx_int_ns=%.1f ctx_avx_ns=%.1f mmap16p_ns=%.1f hackbench_ms=%.2f int50m_ms=%.2f avx50m_ms=%.2f\n",
               r, sc, ctx_int, ctx_avx, mm, hb, t_int, t_avx);
        fflush(stdout);
    }
    return 0;
}
