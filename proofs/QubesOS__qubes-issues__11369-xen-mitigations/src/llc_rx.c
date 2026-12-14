
#define _GNU_SOURCE
#include <stdio.h>
#include <stdlib.h>
#include <stdint.h>
#include <string.h>
#include <time.h>
#include <unistd.h>
#include <sys/mman.h>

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

static inline uint64_t rdtsc_ordered(void) {
    uint32_t lo, hi;
    asm volatile("lfence\n\trdtsc" : "=a"(lo), "=d"(hi) :: "memory");
    return ((uint64_t)hi << 32) | lo;
}

int main(int argc, char **argv) {
    if (argc < 6) {
        fprintf(stderr, "Usage: %s <start_epoch_sec> <slot_ms> <preamble_len> <total_bits> <expected_all_bits>\n", argv[0]);
        return 2;
    }
    uint64_t start_sec = strtoull(argv[1], NULL, 10);
    uint64_t slot_ms = strtoull(argv[2], NULL, 10);
    size_t pre_len = (size_t)strtoull(argv[3], NULL, 10);
    size_t nbits = (size_t)strtoull(argv[4], NULL, 10);
    const char *exp = argv[5];
    if (nbits > 512) nbits = 512;

    const size_t NLINES = 65536; /* 4 MiB */
    uint64_t *buf = mmap(NULL, NLINES * 64, PROT_READ | PROT_WRITE, MAP_PRIVATE | MAP_ANONYMOUS | MAP_POPULATE, -1, 0);
    if (buf == MAP_FAILED) { perror("mmap"); return 1; }

    uint32_t *perm = malloc(NLINES * sizeof(uint32_t));
    for (size_t i = 0; i < NLINES; i++) perm[i] = (uint32_t)i;
    uint64_t rng = 0x123456789abcdef0ULL;
    for (size_t i = NLINES - 1; i > 0; i--) {
        rng = rng * 6364136223846793005ULL + 1442695040888963407ULL;
        size_t j = (size_t)((rng >> 16) % (i + 1));
        uint32_t tmp = perm[i]; perm[i] = perm[j]; perm[j] = tmp;
    }
    for (size_t i = 0; i < NLINES; i++) {
        buf[perm[i] * 8] = (uint64_t)(perm[(i + 1) % NLINES] * 8);
    }
    free(perm);

    uint64_t ns0 = now_ns(), tc0 = rdtsc_ordered();
    usleep(50000);
    uint64_t ns1 = now_ns(), tc1 = rdtsc_ordered();
    double tsc_mhz = (double)(tc1 - tc0) * 1000.0 / (double)(ns1 - ns0);

    uint64_t idx = 0;
    for (size_t k = 0; k < NLINES; k++) idx = buf[idx];

    double slot_cyc[512];
    int slot_cnt[512];
    uint64_t t0 = start_sec * 1000000000ULL;
    uint64_t slot_ns = slot_ms * 1000000ULL;
    uint64_t guard_ns = slot_ns / 8;

    sleep_until_ns(t0);
    for (size_t i = 0; i < nbits; i++) {
        uint64_t win_start = t0 + i * slot_ns + guard_ns;
        uint64_t win_end   = t0 + (i + 1) * slot_ns - guard_ns;
        sleep_until_ns(win_start);
        uint64_t tot_tsc = 0, tot_loads = 0;
        int cnt = 0;
        while (now_ns() < win_end) {
            uint64_t a = rdtsc_ordered();
            for (int k = 0; k < 16384; k++) idx = buf[idx];
            uint64_t b = rdtsc_ordered();
            tot_tsc += (b - a);
            tot_loads += 16384;
            cnt++;
        }
        slot_cnt[i] = cnt;
        slot_cyc[i] = tot_loads ? ((double)tot_tsc / (double)tot_loads) : 0.0;
    }
    volatile uint64_t sink = idx; (void)sink;

    double psum0 = 0, psum1 = 0;
    int pn0 = 0, pn1 = 0;
    for (size_t i = 0; i < pre_len && i < nbits; i++) {
        if (exp[i] == '0') { psum0 += slot_cyc[i]; pn0++; }
        else if (exp[i] == '1') { psum1 += slot_cyc[i]; pn1++; }
    }
    double pmean0 = pn0 ? psum0 / pn0 : 0.0;
    double pmean1 = pn1 ? psum1 / pn1 : 0.0;
    double thresh = 0.5 * (pmean0 + pmean1);

    double sum0 = 0, sum1 = 0;
    int n0 = 0, n1 = 0;
    size_t pay_len = (nbits > pre_len) ? (nbits - pre_len) : 0;
    size_t correct = 0;
    char decoded[513];
    for (size_t i = 0; i < nbits; i++) {
        char pred = (slot_cyc[i] > thresh) ? '1' : '0';
        decoded[i] = pred;
        if (i >= pre_len) {
            if (exp[i] == '0') { sum0 += slot_cyc[i]; n0++; }
            else if (exp[i] == '1') { sum1 += slot_cyc[i]; n1++; }
            if (pred == exp[i]) correct++;
        }
        printf("SLOT %02zu %s truth=%c pred=%c cyc_per_load=%.2f ns_per_load=%.2f n=%d\n",
               i, (i < pre_len) ? "PRE" : "PAY", exp[i], pred, slot_cyc[i], slot_cyc[i] * 1000.0 / tsc_mhz, slot_cnt[i]);
    }
    decoded[nbits] = '\0';
    double mean0 = n0 ? sum0 / n0 : 0.0;
    double mean1 = n1 ? sum1 / n1 : 0.0;
    printf("TSC_MHZ=%.3f PRE_IDLE_CYC=%.2f PRE_CONTEND_CYC=%.2f THRESH_CYC=%.2f\n",
           tsc_mhz, pmean0, pmean1, thresh);
    printf("PAY_IDLE_CYC=%.2f PAY_CONTEND_CYC=%.2f DELTA_CYC=%.2f\n",
           mean0, mean1, mean1 - mean0);
    printf("PAY_EXPECTED=%s\nPAY_DECODED =%s\n", exp + pre_len, decoded + pre_len);
    printf("SUMMARY payload_correct=%zu/%zu acc=%.2f%% bps=%.2f delta_cyc=%.2f\n",
           correct, pay_len, pay_len ? (100.0 * correct / pay_len) : 0.0,
           1000.0 / (double)slot_ms, mean1 - mean0);
    return 0;
}
