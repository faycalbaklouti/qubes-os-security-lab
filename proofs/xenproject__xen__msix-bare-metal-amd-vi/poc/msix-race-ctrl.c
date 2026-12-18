/*
 * msix-race: reproducer for the msixtbl_addr_to_desc() race.
 * Run as root in an HVM qube that has an MSI-X PCI device passed through and
 * no driver bound to it. CPU 0 toggles MSI-X enable in config space, so the
 * device model maps and binds every vector, then unbinds and unmaps them one
 * by one. The other CPUs read the vector-control word of the last table entry,
 * which Xen emulates by walking the device's MSI descriptor list.
 *
 * usage: msix-race-ctrl <BDF as in /sys/bus/pci/devices> <seconds> [readers]
 * Control arm: the readers read the STATUS register at offset 8 of BAR 0,
 * which is mapped straight to the guest, instead of the MSI-X table.
 */
#define _GNU_SOURCE
#include <fcntl.h>
#include <pthread.h>
#include <sched.h>
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <sys/mman.h>
#include <sys/stat.h>
#include <time.h>
#include <unistd.h>

#define PCI_COMMAND         0x04
#define PCI_COMMAND_MEMORY  0x2
#define PCI_CAPABILITY_LIST 0x34
#define PCI_CAP_ID_MSIX     0x11
#define MSIX_FLAGS_ENABLE   0x8000
#define MSIX_FLAGS_MASKALL  0x4000
#define MAX_READERS         63

static int cfg;
static volatile uint32_t *table;
static volatile uint32_t *status_reg;
static unsigned int nvec;
static volatile int stop;
static volatile unsigned long reads[MAX_READERS + 1];

static void die(const char *what)
{
    perror(what);
    exit(1);
}

static uint32_t cfg_read(unsigned int off, unsigned int len)
{
    uint32_t v = 0;

    if (pread(cfg, &v, len, off) != (ssize_t)len)
        die("config read");
    return v;
}

static void cfg_write16(unsigned int off, uint16_t v)
{
    if (pwrite(cfg, &v, sizeof(v), off) != sizeof(v))
        die("config write");
}

static void pin(int cpu)
{
    cpu_set_t set;

    CPU_ZERO(&set);
    CPU_SET(cpu, &set);
    if (sched_setaffinity(0, sizeof(set), &set))
        die("sched_setaffinity");
}

static double now(void)
{
    struct timespec ts;

    clock_gettime(CLOCK_MONOTONIC, &ts);
    return ts.tv_sec + ts.tv_nsec / 1e9;
}

static unsigned long total_reads(int nreaders)
{
    unsigned long total = 0;

    for (int i = 1; i <= nreaders; i++)
        total += reads[i];
    return total;
}

static void *reader(void *arg)
{
    long cpu = (long)arg;
    volatile uint32_t *last_ctrl = status_reg;

    pin(cpu);
    while (!stop) {
        (void)*last_ctrl;
        reads[cpu]++;
    }
    return NULL;
}

int main(int argc, char **argv)
{
    long ncpu = sysconf(_SC_NPROCESSORS_ONLN);
    pthread_t threads[MAX_READERS];
    unsigned long toggles = 0;
    unsigned int pos, bir, table_off, i;
    int seconds, nreaders, fd;
    char path[256];
    struct stat st;
    uint16_t ctrl;
    double t0, next;
    void *bar;

    if (argc < 3) {
        fprintf(stderr, "usage: %s <BDF> <seconds> [readers]\n", argv[0]);
        return 2;
    }
    seconds = atoi(argv[2]);
    nreaders = argc > 3 ? atoi(argv[3]) : (int)ncpu - 1;
    if (nreaders < 1 || nreaders > MAX_READERS || nreaders > ncpu - 1) {
        fprintf(stderr, "need 1..%ld readers (CPU 0 toggles)\n", ncpu - 1);
        return 2;
    }

    snprintf(path, sizeof(path), "/sys/bus/pci/devices/%s/config", argv[1]);
    cfg = open(path, O_RDWR);
    if (cfg < 0)
        die(path);

    for (pos = cfg_read(PCI_CAPABILITY_LIST, 1) & ~3u; pos;
         pos = cfg_read(pos + 1, 1) & ~3u)
        if (cfg_read(pos, 1) == PCI_CAP_ID_MSIX)
            break;
    if (!pos) {
        fprintf(stderr, "%s has no MSI-X capability\n", argv[1]);
        return 1;
    }

    ctrl = cfg_read(pos + 2, 2);
    nvec = (ctrl & 0x7ff) + 1;
    bir = cfg_read(pos + 4, 4) & 7;
    table_off = cfg_read(pos + 4, 4) & ~7u;

    cfg_write16(PCI_COMMAND, cfg_read(PCI_COMMAND, 2) | PCI_COMMAND_MEMORY);

    snprintf(path, sizeof(path), "/sys/bus/pci/devices/%s/resource%u",
             argv[1], bir);
    fd = open(path, O_RDWR | O_SYNC);
    if (fd < 0 || fstat(fd, &st))
        die(path);
    bar = mmap(NULL, st.st_size, PROT_READ | PROT_WRITE, MAP_SHARED, fd, 0);
    if (bar == MAP_FAILED)
        die("mmap BAR");
    table = (volatile uint32_t *)((char *)bar + table_off);

    snprintf(path, sizeof(path), "/sys/bus/pci/devices/%s/resource0", argv[1]);
    fd = open(path, O_RDWR | O_SYNC);
    if (fd < 0 || fstat(fd, &st))
        die(path);
    bar = mmap(NULL, st.st_size, PROT_READ | PROT_WRITE, MAP_SHARED, fd, 0);
    if (bar == MAP_FAILED)
        die("mmap BAR 0");
    status_reg = (volatile uint32_t *)((char *)bar + 8);

    ctrl &= ~(MSIX_FLAGS_ENABLE | MSIX_FLAGS_MASKALL);
    cfg_write16(pos + 2, ctrl);

    printf("MSIX_START control=bar0-status bdf=%s msix_cap=0x%x vectors=%u bir=%u table_off=0x%x "
           "cpus=%ld readers=%d seconds=%d\n", argv[1], pos, nvec, bir,
           table_off, ncpu, nreaders, seconds);
    fflush(stdout);

    for (i = 0; i < (unsigned int)nreaders; i++)
        if (pthread_create(&threads[i], NULL, reader, (void *)(long)(i + 1)))
            die("pthread_create");

    pin(0);
    t0 = now();
    next = t0 + 5;
    while (now() - t0 < seconds) {
        for (i = 0; i < nvec; i++) {
            table[i * 4 + 0] = 0xfee00000;
            table[i * 4 + 1] = 0;
            table[i * 4 + 2] = 0x40 + (toggles & 1);
            table[i * 4 + 3] = 1;
        }
        cfg_write16(pos + 2, ctrl | MSIX_FLAGS_ENABLE);
        cfg_write16(pos + 2, ctrl);
        toggles++;
        if (now() >= next) {
            printf("MSIX_PROGRESS t=%.0fs toggles=%lu reads=%lu\n",
                   now() - t0, toggles, total_reads(nreaders));
            fflush(stdout);
            next += 5;
        }
    }

    stop = 1;
    for (i = 0; i < (unsigned int)nreaders; i++)
        pthread_join(threads[i], NULL);
    printf("MSIX_DONE no host crash in %d s: toggles=%lu reads=%lu\n",
           seconds, toggles, total_reads(nreaders));
    return 0;
}
