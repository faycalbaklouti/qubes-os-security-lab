/*
 * Model of the Linux printk cursors (kernel/printk/printk.c), not a live
 * run: /proc/kmsg reads (SYSLOG_ACTION_READ) move syslog_seq only,
 * SYSLOG_ACTION_READ_ALL starts at clear_seq, and SYSLOG_ACTION_READ_CLEAR
 * (what dmesg -c issues) sets clear_seq to the end of the buffer.
 */
#include <stdio.h>
#include <stdint.h>
#include <string.h>

#define N 4
static const char *ring[N] = {
    "kernel virtual memory layout: .text @ 0xffffffffa3200000",
    "freeing unused kernel image memory",
    "grant tables using version 1 layout",
    "marker",
};
static uint64_t syslog_seq, clear_seq;

static int read_all(void)
{
    return N - (int)clear_seq;
}

static void read_clear(void)
{
    clear_seq = N;
}

static int devkmsg_count(void)
{
    /* /dev/kmsg opened from the start ignores clear_seq */
    return N;
}

static void drain_proc_kmsg(void)
{
    while (syslog_seq < N)
        if (strstr(ring[syslog_seq++], "marker"))
            break;
}

int main(void)
{
    drain_proc_kmsg();
    printf("old flow (read /proc/kmsg): READ_ALL returns %d of %d records\n",
           read_all(), N);
    if (read_all() != N)
        return 1;

    syslog_seq = clear_seq = 0;
    read_clear();
    printf("new flow (dmesg -c):        READ_ALL returns %d of %d records\n",
           read_all(), N);
    if (read_all() != 0)
        return 1;

    printf("note: a reader that opens /dev/kmsg from the start still sees "
           "%d records; this patch does not change that\n", devkmsg_count());
    return 0;
}
