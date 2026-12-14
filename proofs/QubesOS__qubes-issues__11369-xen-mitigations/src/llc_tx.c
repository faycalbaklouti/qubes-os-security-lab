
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

int main(int argc, char **argv) {
    if (argc < 4) {
        fprintf(stderr, "Usage: %s <start_epoch_sec> <slot_ms> <bits>\n", argv[0]);
        return 2;
    }
    uint64_t start_sec = strtoull(argv[1], NULL, 10);
    uint64_t slot_ms = strtoull(argv[2], NULL, 10);
    const char *bits = argv[3];
    size_t nbits = strlen(bits);

    /* 24 MiB buffer (> 12 MiB LLC on Xeon E-2386G) to evict shared LLC when active */
    const size_t BUF_SZ = 24ULL * 1024 * 1024;
    uint8_t *buf = mmap(NULL, BUF_SZ, PROT_READ | PROT_WRITE, MAP_PRIVATE | MAP_ANONYMOUS | MAP_POPULATE, -1, 0);
    if (buf == MAP_FAILED) { perror("mmap"); return 1; }
    memset(buf, 1, BUF_SZ);

    uint64_t t0 = start_sec * 1000000000ULL;
    uint64_t slot_ns = slot_ms * 1000000ULL;
    volatile uint64_t sink = 0;

    sleep_until_ns(t0);
    for (size_t i = 0; i < nbits; i++) {
        uint64_t end_ns = t0 + (i + 1) * slot_ns;
        if (bits[i] == '1') {
            uint64_t acc = 0;
            while (now_ns() < end_ns) {
                /* Stride 64B across 24 MiB to thrash all 12 MiB LLC sets */
                for (size_t off = 0; off < BUF_SZ; off += 64) {
                    buf[off] += 1;
                    acc += buf[off];
                }
            }
            sink = acc;
        } else {
            sleep_until_ns(end_ns);
        }
    }
    (void)sink;
    printf("LLC_TX_DONE nbits=%zu slot_ms=%llu\n", nbits, (unsigned long long)slot_ms);
    return 0;
}
