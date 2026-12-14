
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

static inline uint64_t rdtsc_ordered(void) {
    uint32_t lo, hi;
    asm volatile("lfence\n\trdtsc" : "=a"(lo), "=d"(hi) :: "memory");
    return ((uint64_t)hi << 32) | lo;
}

static void sleep_until_ns(uint64_t target_ns) {
    struct timespec ts;
    ts.tv_sec = target_ns / 1000000000ULL;
    ts.tv_nsec = target_ns % 1000000000ULL;
    clock_nanosleep(CLOCK_REALTIME, TIMER_ABSTIME, &ts, NULL);
}

/* Keep YMM dirty continuously using rdtsc (zero glibc calls / zero compiler vzeroupper!) */
static __attribute__((noinline, target("general-regs-only")))
void hold_ymm_dirty_ticks(uint64_t end_tsc) {
    while (rdtsc_ordered() < end_tsc) {
        asm volatile(".byte 0xc5, 0xfd, 0x76, 0xc0" ::: "memory"); /* vpcmpeqd ymm0, ymm0, ymm0 */
    }
}

/* Clear YMM (vzeroupper -> XINUSE bit 2 = 0) and spin purely in integer GPRs */
static __attribute__((noinline, target("general-regs-only")))
void hold_ymm_clean_ticks(uint64_t end_tsc) {
    volatile uint64_t acc = 1;
    while (rdtsc_ordered() < end_tsc) {
        asm volatile("vzeroupper" ::: "memory");
        for (int i = 0; i < 1000; i++) acc = acc * 6364136223846793005ULL + 1ULL;
    }
}

/* Harmless AVX2 compute burst using rdtsc */
static __attribute__((noinline, target("avx2")))
void run_avx2_burst_ticks(uint64_t end_tsc) {
    __m256i s0 = _mm256_set1_epi32(0x12345678);
    __m256i s1 = _mm256_set1_epi32(0x23456789);
    __m256i s2 = _mm256_set1_epi32(0x3456789a);
    __m256i s3 = _mm256_set1_epi32(0x456789ab);
    while (rdtsc_ordered() < end_tsc) {
        for (int i = 0; i < 2000; i++) {
            s0 = _mm256_add_epi32(s0, s1);
            s1 = _mm256_xor_si256(s1, s2);
            s2 = _mm256_add_epi32(s2, s3);
            s3 = _mm256_xor_si256(s3, s0);
        }
    }
    asm volatile("" :: "x"(s0), "x"(s3));
}

int main(int argc, char **argv) {
    if (argc < 5) {
        fprintf(stderr, "Usage: %s <covert|burst> <start_epoch_sec> <slot_ms> <bits>\n", argv[0]);
        return 2;
    }
    int is_burst = (strcmp(argv[1], "burst") == 0);
    uint64_t start_sec = strtoull(argv[2], NULL, 10);
    uint64_t slot_ms = strtoull(argv[3], NULL, 10);
    const char *bits = argv[4];
    size_t nbits = strlen(bits);

    /* Calibrate TSC per ms over 50ms */
    uint64_t n0 = now_ns(), c0 = rdtsc_ordered();
    usleep(50000);
    uint64_t n1 = now_ns(), c1 = rdtsc_ordered();
    uint64_t tsc_per_ms = (c1 - c0) * 1000000ULL / (n1 - n0);

    uint64_t t0_ns = start_sec * 1000000000ULL;
    uint64_t slot_ns = slot_ms * 1000000ULL;
    sleep_until_ns(t0_ns);
    uint64_t base_tsc = rdtsc_ordered();

    for (size_t i = 0; i < nbits; i++) {
        uint64_t end_tsc = base_tsc + (i + 1) * slot_ms * tsc_per_ms;
        uint64_t end_ns = t0_ns + (i + 1) * slot_ns;
        if (bits[i] == '1') {
            if (is_burst) run_avx2_burst_ticks(end_tsc);
            else hold_ymm_dirty_ticks(end_tsc);
        } else {
            if (is_burst) {
                asm volatile("vzeroupper" ::: "memory");
                sleep_until_ns(end_ns);
            } else {
                hold_ymm_clean_ticks(end_tsc);
            }
        }
    }
    asm volatile("vzeroupper" ::: "memory");
    printf("TX_DONE mode=%s nbits=%zu slot_ms=%llu\n", argv[1], nbits, (unsigned long long)slot_ms);
    return 0;
}
