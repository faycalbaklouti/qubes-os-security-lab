/* Scratch probe (not submitted): compare Crc32_ComputeBuf() from main, the
 * PR 156 head and zlib's crc32_z(), and time them. */
#define _GNU_SOURCE
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <time.h>
#include <zlib.h>

unsigned long crc_main(unsigned long, const void *, size_t);
unsigned long crc_pr(unsigned long, const void *, size_t);

static unsigned long crc_zlib(unsigned long c, const void *b, size_t n)
{
    return crc32_z(c, b, n);
}

static double cpu_now(void)
{
    struct timespec ts;
    clock_gettime(CLOCK_PROCESS_CPUTIME_ID, &ts);
    return ts.tv_sec + ts.tv_nsec / 1e9;
}

int main(int argc, char **argv)
{
    enum { BIG = 3 << 20 };
    unsigned char *buf = malloc(BIG + 64);
    unsigned long fails = 0, checks = 0;
    srand(1);
    for (size_t i = 0; i < BIG + 64; i++)
        buf[i] = rand() & 0xff;

    const char *kat = "123456789";
    printf("check value: main %08lx pr %08lx zlib %08lx (expect cbf43926)\n",
           crc_main(0, kat, 9), crc_pr(0, kat, 9), crc_zlib(0, kat, 9));
    printf("zlib: %s\n", zlibVersion());

    /* every length up to 5000 at alignments 0..15, with several start values */
    unsigned long starts[] = { 0, 0xffffffffUL, 0x12345678UL, 0xcbf43926UL };
    for (size_t s = 0; s < sizeof(starts) / sizeof(starts[0]); s++)
        for (size_t al = 0; al < 16; al++)
            for (size_t len = 0; len <= 5000; len++) {
                unsigned long a = crc_main(starts[s], buf + al, len);
                unsigned long b = crc_pr(starts[s], buf + al, len);
                unsigned long c = crc_zlib(starts[s], buf + al, len);
                checks++;
                if (a != b || a != c)
                    fails++;
            }
    /* chained random pieces over 3 MiB, as copy_file() and the headers do */
    for (int run = 0; run < 50; run++) {
        unsigned long a = 0, b = 0, c = 0;
        size_t off = 0;
        while (off < BIG) {
            size_t n = (size_t)(rand() % 70000);
            if (n > BIG - off)
                n = BIG - off;
            a = crc_main(a, buf + off, n);
            b = crc_pr(b, buf + off, n);
            c = crc_zlib(c, buf + off, n);
            off += n;
        }
        checks++;
        if (a != b || a != c || a != crc_main(0, buf, BIG))
            fails++;
    }
    printf("equivalence: %lu checks, %lu mismatches\n", checks, fails);

    /* speed: 1 GiB in 64 KiB pieces, CPU seconds per GiB, interleaved */
    int rounds = argc > 1 ? atoi(argv[1]) : 5;
    const char *names[] = { "main", "pr156", "zlib" };
    unsigned long (*fn[])(unsigned long, const void *, size_t) = {
        crc_main, crc_pr, crc_zlib };
    for (int r = 0; r < rounds; r++) {
        printf("round %d:", r + 1);
        for (int f = 0; f < 3; f++) {
            unsigned long c = 0;
            double t0 = cpu_now();
            for (int i = 0; i < 16384; i++)
                c = fn[f](c, buf + (i % 32) * 65536, 65536);
            double t1 = cpu_now();
            printf(" %s %.3f s/GiB (%08lx)", names[f], t1 - t0, c);
        }
        printf("\n");
    }
    free(buf);
    return fails != 0;
}
