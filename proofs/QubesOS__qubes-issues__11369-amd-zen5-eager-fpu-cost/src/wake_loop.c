#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <time.h>

static uint64_t now_ns(void)
{
    struct timespec t;

    clock_gettime(CLOCK_MONOTONIC, &t);
    return (uint64_t)t.tv_sec * 1000000000ULL + (uint64_t)t.tv_nsec;
}

__attribute__((noinline))
static void wake_loop(uint64_t end, long sleep_ns, uint64_t *wakeups,
                      uint64_t *late_sum, uint64_t *late_max)
{
    struct timespec ts = { .tv_sec = 0, .tv_nsec = sleep_ns };
    uint64_t n = 0, sum = 0, max = 0, t0 = now_ns();

    while ( t0 < end )
    {
        uint64_t t1, late;

        nanosleep(&ts, NULL);
        t1 = now_ns();
        late = t1 - t0 > (uint64_t)sleep_ns ? t1 - t0 - (uint64_t)sleep_ns : 0;
        sum += late;
        if ( late > max )
            max = late;
        n++;
        t0 = t1;
    }
    *wakeups = n;
    *late_sum = sum;
    *late_max = max;
}

int main(int argc, char **argv)
{
    long ms, us;
    uint64_t n, sum, max;

    if ( argc != 3 )
    {
        fprintf(stderr, "usage: %s <run_ms> <sleep_us>\n", argv[0]);
        return 2;
    }
    ms = atol(argv[1]);
    us = atol(argv[2]);
    wake_loop(now_ns() + (uint64_t)ms * 1000000ULL, us * 1000L, &n, &sum, &max);
    printf("WAKE ms=%ld sleep_us=%ld wakeups=%llu mean_late_ns=%llu max_late_ns=%llu\n",
           ms, us, (unsigned long long)n,
           (unsigned long long)(n ? sum / n : 0), (unsigned long long)max);
    return 0;
}
