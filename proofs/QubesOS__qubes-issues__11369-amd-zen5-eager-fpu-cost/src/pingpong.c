#include <errno.h>
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <time.h>
#include <unistd.h>

static uint64_t now_ns(void)
{
    struct timespec t;

    clock_gettime(CLOCK_MONOTONIC, &t);
    return (uint64_t)t.tv_sec * 1000000000ULL + (uint64_t)t.tv_nsec;
}

static int cmp_u64(const void *a, const void *b)
{
    uint64_t x = *(const uint64_t *)a, y = *(const uint64_t *)b;

    return (x > y) - (x < y);
}

int main(int argc, char **argv)
{
    long warm, n, i;
    uint64_t *rtt, sum = 0;
    unsigned char c = 'p';
    FILE *f;

    if ( argc != 4 )
    {
        fprintf(stderr, "usage: %s <warmup> <count> <result-file>\n"
                "stdin and stdout must be the two ends of an echo service\n",
                argv[0]);
        return 2;
    }
    warm = atol(argv[1]);
    n = atol(argv[2]);
    rtt = calloc((size_t)n, sizeof(*rtt));
    if ( !rtt || n < 1 )
        return 2;

    for ( i = -warm; i < n; i++ )
    {
        uint64_t t0 = now_ns(), t1;
        ssize_t r;

        if ( write(1, &c, 1) != 1 )
        {
            perror("write");
            return 1;
        }
        do
            r = read(0, &c, 1);
        while ( r < 0 && errno == EINTR );
        if ( r != 1 )
        {
            fprintf(stderr, "read returned %zd after %ld round trips\n", r, i + warm);
            return 1;
        }
        t1 = now_ns();
        if ( i >= 0 )
            rtt[i] = t1 - t0;
    }
    close(1);

    qsort(rtt, (size_t)n, sizeof(*rtt), cmp_u64);
    for ( i = 0; i < n; i++ )
        sum += rtt[i];

    f = fopen(argv[3], "w");
    if ( !f )
    {
        perror("fopen");
        return 1;
    }
    fprintf(f, "PINGPONG n=%ld warmup=%ld mean_ns=%llu p10_ns=%llu p50_ns=%llu "
            "p90_ns=%llu p99_ns=%llu min_ns=%llu max_ns=%llu\n",
            n, warm, (unsigned long long)(sum / (uint64_t)n),
            (unsigned long long)rtt[n / 10], (unsigned long long)rtt[n / 2],
            (unsigned long long)rtt[n * 9 / 10], (unsigned long long)rtt[n * 99 / 100],
            (unsigned long long)rtt[0], (unsigned long long)rtt[n - 1]);
    fclose(f);
    return 0;
}
