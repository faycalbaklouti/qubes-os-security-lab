/*
 * burst_tx: benign bit-stream sender for recheck.  For each bit of <bits>
 * it spends <slot_ms> in the "busy" behaviour for '1' and the "idle"
 * behaviour for '0':
 *   busy: avx2 (256-bit integer adds, upper YMM halves non-zero),
 *         sha512 (OpenSSL libcrypto EVP SHA-512 over a 64 KiB buffer),
 *         int (scalar integer loop)
 *   idle: int (scalar integer loop, stays runnable), sleep (nanosleep)
 * Slot edges come from the TSC, so the stream doesn't drift.
 */
#include <dlfcn.h>
#include <immintrin.h>
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <time.h>

static volatile uint64_t sink;

static inline uint64_t rdtsc(void)
{
    uint32_t lo, hi;

    __asm__ volatile ( "rdtsc" : "=a" (lo), "=d" (hi) );
    return lo | ((uint64_t)hi << 32);
}

static uint64_t tsc_per_ms_calibrate(void)
{
    struct timespec a, b;
    uint64_t t0, t1;
    long long ns;

    clock_gettime(CLOCK_MONOTONIC_RAW, &a);
    t0 = rdtsc();
    do {
        clock_gettime(CLOCK_MONOTONIC_RAW, &b);
        ns = (b.tv_sec - a.tv_sec) * 1000000000LL + (b.tv_nsec - a.tv_nsec);
    } while ( ns < 200000000LL );
    t1 = rdtsc();
    return (t1 - t0) * 1000000ULL / (uint64_t)ns;
}

__attribute__((target("avx2"), noinline))
static void busy_avx2(uint64_t end)
{
    __m256i a = _mm256_set1_epi32((int)sink | 1);
    __m256i b = _mm256_set1_epi32(3);

    while ( rdtsc() < end )
        for ( int i = 0; i < 256; i++ )
            a = _mm256_add_epi32(a, b);
    sink = (uint64_t)_mm256_extract_epi32(a, 0);
}

__attribute__((noinline))
static void busy_int(uint64_t end)
{
    uint64_t x = sink | 1;

    while ( rdtsc() < end )
        for ( int i = 0; i < 256; i++ )
            x = x * 6364136223846793005ULL + 1442695040888963407ULL;
    sink = x;
}

typedef const void *(*evp_md_fn)(void);
typedef int (*evp_digest_fn)(const void *, size_t, unsigned char *,
                             unsigned int *, const void *, void *);
static evp_md_fn p_sha512;
static evp_digest_fn p_digest;
static unsigned char sha_buf[65536];

static int sha512_init(void)
{
    void *h = dlopen("libcrypto.so.3", RTLD_NOW);

    if ( !h )
    {
        fprintf(stderr, "dlopen libcrypto.so.3: %s\n", dlerror());
        return -1;
    }
    p_sha512 = (evp_md_fn)dlsym(h, "EVP_sha512");
    p_digest = (evp_digest_fn)dlsym(h, "EVP_Digest");
    if ( !p_sha512 || !p_digest )
    {
        fprintf(stderr, "dlsym: %s\n", dlerror());
        return -1;
    }
    for ( size_t i = 0; i < sizeof(sha_buf); i++ )
        sha_buf[i] = (unsigned char)(i * 131u);
    return 0;
}

static void busy_sha512(uint64_t end)
{
    unsigned char md[64];
    unsigned int len;

    while ( rdtsc() < end )
    {
        p_digest(sha_buf, sizeof(sha_buf), md, &len, p_sha512(), NULL);
        sha_buf[0] ^= md[0];
    }
}

static void idle_sleep(uint64_t end, uint64_t tpm)
{
    uint64_t now = rdtsc();

    if ( now < end )
    {
        uint64_t ns = (end - now) * 1000000ULL / tpm;
        struct timespec ts = { .tv_sec = (time_t)(ns / 1000000000ULL),
                               .tv_nsec = (long)(ns % 1000000000ULL) };

        nanosleep(&ts, NULL);
    }
    while ( rdtsc() < end )
        ;
}

int main(int argc, char **argv)
{
    uint64_t tpm, slot, t;
    const char *busy, *idle, *bits;
    size_t n;
    struct timespec rt;

    if ( argc != 5 )
    {
        fprintf(stderr, "usage: %s <slot_ms> <avx2|sha512|int> <int|sleep> <bits>\n",
                argv[0]);
        return 2;
    }
    slot = strtoull(argv[1], NULL, 0);
    busy = argv[2];
    idle = argv[3];
    bits = argv[4];
    n = strlen(bits);
    if ( !strcmp(busy, "sha512") && sha512_init() )
        return 1;

    tpm = tsc_per_ms_calibrate();
    clock_gettime(CLOCK_REALTIME, &rt);
    printf("TX slot_ms=%llu busy=%s idle=%s nbits=%zu tsc_per_ms=%llu start_realtime=%lld.%09ld\n",
           (unsigned long long)slot, busy, idle, n, (unsigned long long)tpm,
           (long long)rt.tv_sec, rt.tv_nsec);
    fflush(stdout);

    t = rdtsc();
    for ( size_t i = 0; i < n; i++ )
    {
        uint64_t end = t + (i + 1) * slot * tpm;

        if ( bits[i] == '1' )
        {
            if ( !strcmp(busy, "avx2") )
                busy_avx2(end);
            else if ( !strcmp(busy, "sha512") )
                busy_sha512(end);
            else
                busy_int(end);
        }
        else if ( !strcmp(idle, "sleep") )
            idle_sleep(end, tpm);
        else
            busy_int(end);
    }
    printf("TX done bits=%s\n", bits);
    return 0;
}
