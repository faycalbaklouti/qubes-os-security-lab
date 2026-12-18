/*
 * msix-stale: helper for the stale MSI-X table entry check.
 * Run as root in the HVM qube that owned an MSI-X device before the device
 * was force-detached. It touches only the qube's own view of the device:
 *   setup <BDF> <entry>                         program one entry, enable MSI-X
 *   read  <BDF> <bir> <table_off> <first> <count>        print vector-control words
 *   write <BDF> <bir> <table_off> <first> <count> <0|1>  set mask bits, read back
 */
#define _GNU_SOURCE
#include <fcntl.h>
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <sys/mman.h>
#include <sys/stat.h>
#include <unistd.h>

#define PCI_COMMAND         0x04
#define PCI_COMMAND_MEMORY  0x2
#define PCI_CAPABILITY_LIST 0x34
#define PCI_CAP_ID_MSIX     0x11
#define MSIX_FLAGS_ENABLE   0x8000
#define MSIX_FLAGS_MASKALL  0x4000

static int cfg;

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

static volatile uint32_t *map_table(const char *bdf, unsigned int bir,
                                    unsigned int table_off)
{
    char path[256];
    struct stat st;
    void *bar;
    int fd;

    snprintf(path, sizeof(path), "/sys/bus/pci/devices/%s/resource%u", bdf, bir);
    fd = open(path, O_RDWR | O_SYNC);
    if (fd < 0 || fstat(fd, &st))
        die(path);
    bar = mmap(NULL, st.st_size, PROT_READ | PROT_WRITE, MAP_SHARED, fd, 0);
    if (bar == MAP_FAILED)
        die("mmap BAR");
    return (volatile uint32_t *)((char *)bar + table_off);
}

static void dump(volatile uint32_t *table, unsigned int first,
                 unsigned int count, const char *tag)
{
    printf("%s", tag);
    for (unsigned int i = first; i < first + count; i++)
        printf(" entry%u=0x%x", i, table[i * 4 + 3]);
    printf("\n");
}

static int setup(const char *bdf, unsigned int entry)
{
    volatile uint32_t *table;
    unsigned int pos, bir, table_off, nvec;
    char path[256];
    uint16_t ctrl;

    snprintf(path, sizeof(path), "/sys/bus/pci/devices/%s/config", bdf);
    cfg = open(path, O_RDWR);
    if (cfg < 0)
        die(path);
    for (pos = cfg_read(PCI_CAPABILITY_LIST, 1) & ~3u; pos;
         pos = cfg_read(pos + 1, 1) & ~3u)
        if (cfg_read(pos, 1) == PCI_CAP_ID_MSIX)
            break;
    if (!pos) {
        fprintf(stderr, "%s has no MSI-X capability\n", bdf);
        return 1;
    }
    ctrl = cfg_read(pos + 2, 2) & ~(MSIX_FLAGS_ENABLE | MSIX_FLAGS_MASKALL);
    nvec = (cfg_read(pos + 2, 2) & 0x7ff) + 1;
    bir = cfg_read(pos + 4, 4) & 7;
    table_off = cfg_read(pos + 4, 4) & ~7u;
    if (entry >= nvec) {
        fprintf(stderr, "entry %u out of range (%u vectors)\n", entry, nvec);
        return 1;
    }

    cfg_write16(PCI_COMMAND, cfg_read(PCI_COMMAND, 2) | PCI_COMMAND_MEMORY);
    table = map_table(bdf, bir, table_off);
    cfg_write16(pos + 2, ctrl);
    table[entry * 4 + 0] = 0xfee00000;
    table[entry * 4 + 1] = 0;
    table[entry * 4 + 2] = 0x40 + entry;
    table[entry * 4 + 3] = 1;
    cfg_write16(pos + 2, ctrl | MSIX_FLAGS_ENABLE);

    printf("MSIX_SETUP bdf=%s entry=%u bir=%u table_off=0x%x vectors=%u "
           "msix_ctrl=0x%x\n", bdf, entry, bir, table_off, nvec,
           cfg_read(pos + 2, 2));
    dump(table, entry, 1, "MSIX_OWN");
    return 0;
}

int main(int argc, char **argv)
{
    volatile uint32_t *table;
    unsigned int first, count;

    if (argc == 4 && !strcmp(argv[1], "setup"))
        return setup(argv[2], strtoul(argv[3], NULL, 0));
    if ((argc != 7 || strcmp(argv[1], "read")) &&
        (argc != 8 || strcmp(argv[1], "write"))) {
        fprintf(stderr,
                "usage: %s setup <BDF> <entry>\n"
                "       %s read  <BDF> <bir> <table_off> <first> <count>\n"
                "       %s write <BDF> <bir> <table_off> <first> <count> <0|1>\n",
                argv[0], argv[0], argv[0]);
        return 2;
    }

    table = map_table(argv[2], strtoul(argv[3], NULL, 0),
                      strtoul(argv[4], NULL, 0));
    first = strtoul(argv[5], NULL, 0);
    count = strtoul(argv[6], NULL, 0);
    if (argc == 8) {
        uint32_t val = strtoul(argv[7], NULL, 0) ? 1 : 0;

        for (unsigned int i = first; i < first + count; i++)
            table[i * 4 + 3] = val;
        dump(table, first, count, "MSIX_AFTER_WRITE");
        return 0;
    }
    dump(table, first, count, "MSIX_READ");
    return 0;
}
