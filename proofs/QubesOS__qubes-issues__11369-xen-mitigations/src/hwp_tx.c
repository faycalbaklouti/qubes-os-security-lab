
#define _GNU_SOURCE
#include <stdio.h>
#include <stdlib.h>
#include <stdint.h>
#include <string.h>
#include <time.h>
#include <unistd.h>
#include <immintrin.h>

static inline uint64_t now_ns(void) {
    struct timespec ts;
    clock_gettime(CLOCK_REALTIME, &ts);
    return (uint64_t)ts.tv_sec * 1000000000ULL + (uint64_t)ts.tv_nsec;
}

static void sleep_until_ns(uint64_t target_ns) {
    struct timespec ts;
    ts.tv_sec = target_ns / 1000000000ULL;
    ts.tv_nsec = target_ns % 1000000000ULL;
    clock_nanosleep(CLOCK_REALTIME, TIMER_ABSTIME, &ts, NULL);
}

static __attribute__((noinline, target("avx2,fma")))
void burn_avx2_until(uint64_t end_ns) {
    __m256d a = _mm256_set1_pd(1.0000001);
    __m256d b = _mm256_set1_pd(0.9999999);
    __m256d c = _mm256_set1_pd(1.0000002);
    __m256d d = _mm256_set1_pd(0.9999998);
    __m256d e = _mm256_set1_pd(1.0000003);
    __m256d f = _mm256_set1_pd(0.9999997);
    __m256d m = _mm256_set1_pd(1.00000001);
    while (now_ns() < end_ns) {
        for (int i = 0; i < 10000; i++) {
            a = _mm256_fmadd_pd(a, m, b);
            b = _mm256_fmadd_pd(b, m, c);
            c = _mm256_fmadd_pd(c, m, d);
            d = _mm256_fmadd_pd(d, m, e);
            e = _mm256_fmadd_pd(e, m, f);
            f = _mm256_fmadd_pd(f, m, a);
        }
    }
    asm volatile("" :: "x"(a), "x"(f));
}

int main(int argc, char **argv) {
    if (argc < 4) {
        fprintf(stderr, "Usage: %s <start_epoch_sec> <slot_ms> <bits>\n", argv[0]);
        return 2;
    }
    uint64_t start_sec = strtoull(argv[1], NULL, 10);
    uint64_t slot_ms = strtoull(argv[2], NULL, 10);
    const char *bits = argv[3];
    size_t nbits = strlen(bits);

    uint64_t t0 = start_sec * 1000000000ULL;
    uint64_t slot_ns = slot_ms * 1000000ULL;

    sleep_until_ns(t0);
    for (size_t i = 0; i < nbits; i++) {
        uint64_t end_ns = t0 + (i + 1) * slot_ns;
        if (bits[i] == '1') burn_avx2_until(end_ns);
        else sleep_until_ns(end_ns);
    }
    printf("HWP_TX_DONE nbits=%zu slot_ms=%llu\n", nbits, (unsigned long long)slot_ms);
    return 0;
}
