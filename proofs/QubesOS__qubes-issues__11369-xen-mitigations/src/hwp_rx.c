
#define _GNU_SOURCE
#include <stdio.h>
#include <stdlib.h>
#include <stdint.h>
#include <string.h>
#include <time.h>
#include <unistd.h>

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

static __attribute__((noinline))
uint64_t measure_dep_alu(uint64_t iters) {
    uint64_t x = 1;
    uint64_t t0 = rdtsc_ordered();
    asm volatile(
        "1:\n\t"
        "add $1, %0\n\t"
        "add $1, %0\n\t"
        "add $1, %0\n\t"
        "add $1, %0\n\t"
        "add $1, %0\n\t"
        "add $1, %0\n\t"
        "add $1, %0\n\t"
        "add $1, %0\n\t"
        "sub $1, %1\n\t"
        "jnz 1b\n\t"
        : "+r"(x), "+r"(iters)
        :
        : "cc"
    );
    uint64_t t1 = rdtsc_ordered();
    return t1 - t0;
}

/* Expects preamble_len calibration bits (known pattern "00110011" = 8 bits) followed by payload bits.
 * Threshold and polarity are learned STRICTLY from the preamble (zero peeking at payload). */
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

    uint64_t ns0 = now_ns(), tc0 = rdtsc_ordered();
    usleep(100000);
    uint64_t ns1 = now_ns(), tc1 = rdtsc_ordered();
    double tsc_mhz = (double)(tc1 - tc0) * 1000.0 / (double)(ns1 - ns0);

    const uint64_t ITERS = 2000000ULL;
    const double CORE_CYCLES = (double)ITERS * 8.0;
    measure_dep_alu(ITERS);

    double slot_mhz[512];
    double slot_dtsc[512];
    int slot_cnt[512];

    uint64_t t0 = start_sec * 1000000000ULL;
    uint64_t slot_ns = slot_ms * 1000000ULL;
    uint64_t guard_ns = slot_ns / 8;

    sleep_until_ns(t0);
    for (size_t i = 0; i < nbits; i++) {
        uint64_t win_start = t0 + i * slot_ns + guard_ns;
        uint64_t win_end   = t0 + (i + 1) * slot_ns - guard_ns;
        sleep_until_ns(win_start);
        uint64_t sum_tsc = 0;
        int cnt = 0;
        while (now_ns() < win_end) {
            uint64_t dt = measure_dep_alu(ITERS);
            if (now_ns() > win_end + 20000000ULL) break;
            sum_tsc += dt;
            cnt++;
        }
        slot_cnt[i] = cnt;
        if (cnt > 0) {
            double avg_dt = (double)sum_tsc / (double)cnt;
            slot_dtsc[i] = avg_dt;
            slot_mhz[i] = tsc_mhz * CORE_CYCLES / avg_dt;
        } else {
            slot_dtsc[i] = 0;
            slot_mhz[i] = 0;
        }
    }

    /* Learn polarity & threshold strictly from preamble [0..pre_len) */
    double psum0 = 0, psum1 = 0;
    int pn0 = 0, pn1 = 0;
    for (size_t i = 0; i < pre_len && i < nbits; i++) {
        if (exp[i] == '0') { psum0 += slot_mhz[i]; pn0++; }
        else if (exp[i] == '1') { psum1 += slot_mhz[i]; pn1++; }
    }
    double pmean0 = pn0 ? psum0 / pn0 : 0.0;
    double pmean1 = pn1 ? psum1 / pn1 : 0.0;
    double thresh = 0.5 * (pmean0 + pmean1);
    int busy_is_higher = (pmean1 > pmean0);

    /* Compute payload statistics separately */
    double sum0 = 0, sum1 = 0;
    int n0 = 0, n1 = 0;
    size_t pay_len = (nbits > pre_len) ? (nbits - pre_len) : 0;
    size_t correct = 0;
    char decoded[513];
    for (size_t i = 0; i < nbits; i++) {
        char pred = busy_is_higher ? ((slot_mhz[i] > thresh) ? '1' : '0')
                                   : ((slot_mhz[i] < thresh) ? '1' : '0');
        decoded[i] = pred;
        if (i >= pre_len) {
            if (exp[i] == '0') { sum0 += slot_mhz[i]; n0++; }
            else if (exp[i] == '1') { sum1 += slot_mhz[i]; n1++; }
            if (pred == exp[i]) correct++;
        }
        printf("SLOT %02zu %s truth=%c pred=%c mhz=%.2f avg_dtsc=%.0f n=%d\n",
               i, (i < pre_len) ? "PRE" : "PAY", exp[i], pred, slot_mhz[i], slot_dtsc[i], slot_cnt[i]);
    }
    decoded[nbits] = '\0';
    double mean0 = n0 ? sum0 / n0 : 0.0;
    double mean1 = n1 ? sum1 / n1 : 0.0;

    printf("TSC_MHZ=%.3f PRE_IDLE_MHZ=%.2f PRE_BUSY_MHZ=%.2f THRESH_MHZ=%.2f POLARITY=%s\n",
           tsc_mhz, pmean0, pmean1, thresh, busy_is_higher ? "BUSY_HIGHER" : "BUSY_LOWER");
    printf("PAY_IDLE_MHZ=%.2f PAY_BUSY_MHZ=%.2f DELTA_BUSY_MINUS_IDLE_MHZ=%.2f\n",
           mean0, mean1, mean1 - mean0);
    printf("PAY_EXPECTED=%s\nPAY_DECODED =%s\n", exp + pre_len, decoded + pre_len);
    printf("SUMMARY payload_correct=%zu/%zu acc=%.2f%% bps=%.2f delta_mhz=%.2f polarity=%s\n",
           correct, pay_len, pay_len ? (100.0 * correct / pay_len) : 0.0,
           1000.0 / (double)slot_ms, mean1 - mean0, busy_is_higher ? "BUSY_HIGHER" : "BUSY_LOWER");
    return 0;
}
