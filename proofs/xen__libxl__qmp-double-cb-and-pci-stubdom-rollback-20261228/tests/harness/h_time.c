#include "h_internal.h"

#include <errno.h>
#include <stdio.h>
#include <string.h>
#include <unistd.h>

#define H_TIME_BASE_US (1700000000LL * 1000000LL)

static int64_t g_now_us = H_TIME_BASE_US;

void h_time_init(void)
{
    g_now_us = H_TIME_BASE_US;
}

int64_t h_tv_to_us(const struct timeval *tv)
{
    return (int64_t)tv->tv_sec * 1000000LL + (int64_t)tv->tv_usec;
}

void h_time_now(struct timeval *tv)
{
    if (!tv)
        return;
    tv->tv_sec = (time_t)(g_now_us / 1000000LL);
    tv->tv_usec = (suseconds_t)(g_now_us % 1000000LL);
}

int64_t h_time_now_us(void)
{
    return g_now_us;
}

int64_t h_time_elapsed_ms(void)
{
    return (g_now_us - H_TIME_BASE_US) / 1000LL;
}

void h_time_advance_to_us(int64_t abs_us)
{
    if (abs_us > g_now_us)
        g_now_us = abs_us;
}

void h_time_advance_us(int64_t delta_us)
{
    if (delta_us > 0)
        g_now_us += delta_us;
}

int __wrap_gettimeofday(struct timeval *tv, void *tz);
int __wrap_gettimeofday(struct timeval *tv, void *tz)
{
    if (tv)
        h_time_now(tv);
    if (tz)
        memset(tz, 0, sizeof(struct timezone));
    return 0;
}

int __wrap_usleep(useconds_t usec);
int __wrap_usleep(useconds_t usec)
{
    int64_t target_us = g_now_us + (int64_t)usec;
    h_loop_run_deferred_until_us(target_us);
    h_time_advance_to_us(target_us);
    return 0;
}
