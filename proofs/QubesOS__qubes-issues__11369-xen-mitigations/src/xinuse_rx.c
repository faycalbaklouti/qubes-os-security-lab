
#define _GNU_SOURCE
#include <stdio.h>
#include <stdlib.h>
#include <stdint.h>
#include <string.h>
#include <time.h>
#include <unistd.h>
#include <sys/syscall.h>

static inline uint64_t raw_now_ns(void) {
    struct timespec ts;
    syscall(SYS_clock_gettime, CLOCK_REALTIME, &ts);
    return (uint64_t)ts.tv_sec * 1000000000ULL + (uint64_t)ts.tv_nsec;
}

static inline uint64_t rdtsc_ordered(void) {
    uint32_t lo, hi;
    asm volatile("lfence\n\trdtsc" : "=a"(lo), "=d"(hi) :: "memory");
    return ((uint64_t)hi << 32) | lo;
}

static inline uint64_t xgetbv1(void) {
    uint32_t lo, hi;
    asm volatile(".byte 0x0f, 0x01, 0xd0" : "=a"(lo), "=d"(hi) : "c"(1));
    return ((uint64_t)hi << 32) | lo;
}

static inline uint64_t xgetbv0(void) {
    uint32_t lo, hi;
    asm volatile(".byte 0x0f, 0x01, 0xd0" : "=a"(lo), "=d"(hi) : "c"(0));
    return ((uint64_t)hi << 32) | lo;
}

/* Capture 1ms bins in pure GPR (ZERO SSE/AVX/FPU instructions during entire capture!) */
#define MAX_BINS 16384
struct ms_bin {
    uint32_t total;
    uint32_t ymm_dirty;
    uint32_t sse_dirty;
    uint32_t mask_or;
};
static struct ms_bin bins[MAX_BINS];

static __attribute__((noinline))
void capture_ms_bins(uint64_t t0_ns, uint32_t n_ms, uint64_t ns_per_tsc_q32) {
    while (raw_now_ns() < t0_ns) {
        uint64_t rem = t0_ns - raw_now_ns();
        if (rem > 5000000ULL) {
            struct timespec req = {0, 1000000};
            syscall(SYS_nanosleep, &req, NULL);
        }
    }
    uint64_t base_tsc = rdtsc_ordered();
    uint64_t total_ns = (uint64_t)n_ms * 1000000ULL;
    while (1) {
        uint64_t t = rdtsc_ordered();
        uint64_t x = xgetbv1();
        uint64_t el_ns = (uint64_t)(((unsigned __int128)(t - base_tsc) * ns_per_tsc_q32) >> 32);
        if (el_ns >= total_ns) break;
        uint32_t b = (uint32_t)(el_ns / 1000000ULL);
        if (b < n_ms) {
            bins[b].total++;
            bins[b].mask_or |= (uint32_t)x;
            if (x & 0x4ULL) bins[b].ymm_dirty++;
            if (x & 0x2ULL) bins[b].sse_dirty++;
        }
    }
}

int main(int argc, char **argv) {
    /* Usage:
     * xinuse_rx sync   <start_epoch_sec> <slot_ms> <expected_payload_bits>   (expects sender sent "10" + payload starting at start_epoch_sec)
     * xinuse_rx window <start_epoch_sec> <slot_ms> <expected_window_bits>    (fixed wall-clock windows for passive observer)
     */
    if (argc < 5) {
        fprintf(stderr, "Usage: %s <sync|window> <start_epoch_sec> <slot_ms> <expected_bits>\n", argv[0]);
        return 2;
    }
    int sync_mode = (strcmp(argv[1], "sync") == 0);
    uint64_t start_sec = strtoull(argv[2], NULL, 10);
    uint32_t slot_ms = (uint32_t)strtoull(argv[3], NULL, 10);
    const char *exp = argv[4];
    size_t nbits = strlen(exp);

    /* Calibrate TSC over 50ms */
    uint64_t c0_ns = raw_now_ns();
    uint64_t c0_tsc = rdtsc_ordered();
    struct timespec req = {0, 50000000};
    syscall(SYS_nanosleep, &req, NULL);
    uint64_t c1_ns = raw_now_ns();
    uint64_t c1_tsc = rdtsc_ordered();
    uint64_t dt_ns = c1_ns - c0_ns;
    uint64_t dt_tsc = c1_tsc - c0_tsc;
    unsigned __int128 num = ((unsigned __int128)dt_ns) << 32;
    uint64_t ns_per_tsc_q32 = (uint64_t)(num / dt_tsc);

    uint64_t xcr0 = xgetbv0();
    uint64_t init_xinuse = xgetbv1();

    /* Capture starts 200ms early in sync mode (and adds 400ms margin at end) */
    uint64_t cap_start_ns = start_sec * 1000000000ULL - (sync_mode ? 200000000ULL : 0ULL);
    uint32_t total_ms = (uint32_t)((nbits + (sync_mode ? 2 : 0)) * slot_ms + (sync_mode ? 600 : 100));
    if (total_ms > MAX_BINS) total_ms = MAX_BINS;
    memset(bins, 0, total_ms * sizeof(struct ms_bin));

    capture_ms_bins(cap_start_ns, total_ms, ns_per_tsc_q32);

    uint64_t grand_total = 0, grand_ymm = 0, grand_mask = 0;
    for (uint32_t b = 0; b < total_ms; b++) {
        grand_total += bins[b].total;
        grand_ymm += bins[b].ymm_dirty;
        grand_mask |= bins[b].mask_or;
    }

    printf("XCR0=0x%llx INIT_XINUSE=0x%llx TSC_KHZ=%llu GRAND_YMM=%llu/%llu GRAND_MASK=0x%llx\n",
           (unsigned long long)xcr0, (unsigned long long)init_xinuse,
           (unsigned long long)(dt_tsc * 1000000ULL / dt_ns),
           (unsigned long long)grand_ymm, (unsigned long long)grand_total,
           (unsigned long long)grand_mask);

    int32_t start_ms = 0;
    int edge_found = 0;
    if (sync_mode) {
        /* Find rising edge of the "10" start-of-frame header: first ms where >=50% of samples in a small window are ymm_dirty */
        uint32_t win = (slot_ms >= 10) ? 3 : 2;
        for (uint32_t b = 10; b + slot_ms * 2 < total_ms; b++) {
            uint64_t tot = 0, ymm = 0;
            for (uint32_t k = 0; k < win; k++) { tot += bins[b + k].total; ymm += bins[b + k].ymm_dirty; }
            if (tot > 0 && ymm * 2 >= tot) {
                start_ms = (int32_t)(b + 2 * slot_ms);
                edge_found = 1;
                break;
            }
        }
        printf("SYNC_EDGE_FOUND=%d PAYLOAD_START_MS=%d\n", edge_found, start_ms);
    }

    size_t correct = 0, tp = 0, fn = 0, tn = 0, fp = 0;
    char decoded[1025];
    for (size_t i = 0; i < nbits; i++) {
        uint32_t s0 = (uint32_t)(start_ms + (int32_t)(i * slot_ms));
        /* Sample inner 60% of each slot [20% .. 80%] */
        uint32_t m_lo = slot_ms / 5;
        uint32_t m_hi = slot_ms - m_lo;
        if (m_hi <= m_lo) { m_lo = 0; m_hi = slot_ms; }
        uint64_t tot = 0, ymm = 0, mask = 0;
        for (uint32_t b = s0 + m_lo; b < s0 + m_hi && b < total_ms; b++) {
            tot += bins[b].total;
            ymm += bins[b].ymm_dirty;
            mask |= bins[b].mask_or;
        }
        uint64_t pct10 = tot ? (ymm * 1000ULL / tot) : 0;
        /* In passive window mode, any sustained AVX2 activity (>=5% of samples) flags busy; in covert sync mode, >=50% */
        uint64_t thresh10 = sync_mode ? 500ULL : 50ULL;
        char pred = (edge_found || !sync_mode) ? ((pct10 >= thresh10) ? '1' : '0') : '0';
        decoded[i] = pred;
        char truth = exp[i];
        if (truth == '1') { if (pred == '1') { tp++; correct++; } else fn++; }
        else if (truth == '0') { if (pred == '0') { tn++; correct++; } else fp++; }
        printf("SLOT %02zu truth=%c pred=%c ymm=%llu/%llu (%llu.%llu%%) mask=0x%llx\n",
               i, truth, pred, (unsigned long long)ymm, (unsigned long long)tot,
               (unsigned long long)(pct10 / 10), (unsigned long long)(pct10 % 10),
               (unsigned long long)mask);
    }
    decoded[nbits] = '\0';
    printf("EXPECTED=%s\nDECODED =%s\n", exp, decoded);
    uint64_t acc100 = nbits ? ((uint64_t)correct * 10000ULL / (uint64_t)nbits) : 0;
    uint64_t bps100 = slot_ms ? (100000ULL / (uint64_t)slot_ms) : 0;
    printf("SUMMARY mode=%s correct=%zu/%zu acc=%llu.%02llu%% tp=%zu fn=%zu tn=%zu fp=%zu slot_ms=%u bps=%llu.%02llu\n",
           argv[1], correct, nbits,
           (unsigned long long)(acc100 / 100), (unsigned long long)(acc100 % 100),
           tp, fn, tn, fp, slot_ms,
           (unsigned long long)(bps100 / 100), (unsigned long long)(bps100 % 100));
    return 0;
}
