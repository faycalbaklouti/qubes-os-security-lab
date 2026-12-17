#include <fcntl.h>
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <sys/mount.h>
#include <sys/reboot.h>
#include <time.h>
#include <unistd.h>

void rx_measure(uint64_t window_cycles, unsigned int nwin, uint64_t *reads, uint64_t *avx_reads);
void tx_avx_phase(uint64_t cycles);
uint64_t tx_scalar_phase(uint64_t cycles);

#define MAXWIN 4096

static uint64_t reads[MAXWIN], avx_reads[MAXWIN];

static uint64_t rdtsc(void)
{
    uint32_t lo, hi;
    __asm__ volatile("rdtsc" : "=a"(lo), "=d"(hi));
    return ((uint64_t)hi << 32) | lo;
}

static uint64_t tsc_hz(void)
{
    struct timespec a, b;
    clock_gettime(CLOCK_MONOTONIC, &a);
    uint64_t t0 = rdtsc();
    do
        clock_gettime(CLOCK_MONOTONIC, &b);
    while ((b.tv_sec - a.tv_sec) * 1000000000L + (b.tv_nsec - a.tv_nsec) < 200000000L);
    uint64_t t1 = rdtsc();
    return (t1 - t0) * 5;
}

static void arg(const char *cmdline, const char *key, const char *def, char *val, size_t len)
{
    const char *p = strstr(cmdline, key);
    if (!p) {
        snprintf(val, len, "%s", def);
        return;
    }
    p += strlen(key);
    size_t n = strcspn(p, " \n");
    if (n >= len)
        n = len - 1;
    memcpy(val, p, n);
    val[n] = 0;
}

int main(void)
{
    char cmdline[1024] = "";
    mount("devtmpfs", "/dev", "devtmpfs", 0, NULL);
    mount("proc", "/proc", "proc", 0, NULL);
    int fd = open("/dev/hvc0", O_WRONLY);
    if (fd >= 0) {
        dup2(fd, 1);
        dup2(fd, 2);
    }
    int cf = open("/proc/cmdline", O_RDONLY);
    if (cf >= 0) {
        ssize_t r = read(cf, cmdline, sizeof(cmdline) - 1);
        if (r > 0)
            cmdline[r] = 0;
        close(cf);
    }
    char role[16], secs_s[16], delay_s[16];
    arg(cmdline, "role=", "rx", role, sizeof(role));
    arg(cmdline, "secs=", "20", secs_s, sizeof(secs_s));
    arg(cmdline, "delay=", "3", delay_s, sizeof(delay_s));
    unsigned int secs = (unsigned int)atoi(secs_s);
    unsigned int start_delay = (unsigned int)atoi(delay_s);
    uint64_t hz = tsc_hz();
    uint32_t a, b, c, d;
    __asm__ volatile("cpuid" : "=a"(a), "=b"(b), "=c"(c), "=d"(d) : "a"(0xd), "c"(1));
    uint32_t xlo, xhi;
    __asm__ volatile("xgetbv" : "=a"(xlo), "=d"(xhi) : "c"(0));
    printf("PROBE role=%s secs=%u tsc_hz=%llu xcr0=0x%llx xgetbv1_supported=%u\n", role, secs,
           (unsigned long long)hz, ((unsigned long long)xhi << 32) | xlo, (a >> 2) & 1);
    fflush(stdout);
    sleep(start_delay);
    if (!strcmp(role, "rx")) {
        unsigned int nwin = secs * 10;
        if (nwin > MAXWIN)
            nwin = MAXWIN;
        rx_measure(hz / 10, nwin, reads, avx_reads);
        uint64_t tr = 0, ta = 0;
        unsigned int active = 0;
        for (unsigned int w = 0; w < nwin; w++) {
            tr += reads[w];
            ta += avx_reads[w];
            if (reads[w] && avx_reads[w] * 100 >= reads[w])
                active++;
        }
        printf("PROBE_RX_TOTAL reads=%llu avx_inuse_reads=%llu windows=%u windows_ge1pct=%u\n",
               (unsigned long long)tr, (unsigned long long)ta, nwin, active);
        printf("PROBE_RX_WINDOWS (100 ms each, avx_inuse_reads/reads)");
        for (unsigned int w = 0; w < nwin; w++)
            printf("%s%llu/%llu", w % 10 ? " " : "\n", (unsigned long long)avx_reads[w],
                   (unsigned long long)reads[w]);
        printf("\nPROBE_RX_END\n");
    } else {
        uint64_t sink = 0;
        printf("PROBE_TX pattern: 1 s AVX2 then 1 s scalar, repeated\n");
        fflush(stdout);
        for (unsigned int s = 0; s + 1 < secs; s += 2) {
            tx_avx_phase(hz);
            sink += tx_scalar_phase(hz);
        }
        printf("PROBE_TX_END sink=%llu\n", (unsigned long long)sink);
    }
    fflush(stdout);
    sync();
    reboot(RB_POWER_OFF);
    return 0;
}
