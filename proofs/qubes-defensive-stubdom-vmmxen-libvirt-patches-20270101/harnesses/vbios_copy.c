/*
 * Runs the direct legacy VBIOS copy from the stubdomain QEMU patch 0017.
 * /dev/mem is replaced by the file named by FAKE_DEV_MEM, which holds a
 * recognizable image at the VBIOS address 0xc0000.
 *
 * Scenarios: copies_image registers_rom open_fails
 */
#define _GNU_SOURCE
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <stdarg.h>
#include <stdbool.h>
#include <errno.h>
#include <fcntl.h>
#include <unistd.h>
#include <sys/mman.h>

#define XC_PAGE_SHIFT 12
#define PCI_ROM_SLOT 6
#define PCI_BASE_ADDRESS_SPACE_MEMORY 0
#define OBJECT(x) (x)
#define XEN_PT_LOG(dev, ...) fprintf(stderr, __VA_ARGS__)

typedef struct Error { char msg[128]; } Error;
static Error *error_abort;
static Error error_storage;
#define error_setg(errp, ...) snprintf((*(errp))->msg, sizeof((*(errp))->msg), __VA_ARGS__)

typedef struct { unsigned char *ptr; unsigned long addr; size_t size; } MemoryRegion;
typedef struct { MemoryRegion rom; bool has_rom; int bar_registered; } PCIDevice;
typedef struct { PCIDevice dev; } XenPCIPassthroughState;

static unsigned char *guest_physical;
#define GUEST_PHYS_SIZE (1024 * 1024)

static void memory_region_init_ram(MemoryRegion *mr, void *owner, const char *name,
                                   size_t size, Error **errp)
{
    (void)owner;
    (void)name;
    (void)errp;
    mr->ptr = calloc(1, size);
    mr->size = size;
}

static void *memory_region_get_ram_ptr(MemoryRegion *mr)
{
    return mr->ptr;
}

static void memory_region_set_address(MemoryRegion *mr, unsigned long addr)
{
    mr->addr = addr;
}

static void pci_register_bar(PCIDevice *dev, int slot, int type, MemoryRegion *mr)
{
    (void)slot;
    (void)type;
    (void)mr;
    dev->bar_registered = 1;
}

static void cpu_physical_memory_rw(unsigned long addr, void *buf, size_t len, int is_write)
{
    if (is_write)
        memcpy(guest_physical + addr, buf, len);
}

int __real_open(const char *path, int flags, ...);
int __wrap_open(const char *path, int flags, ...)
{
    if (strcmp(path, "/dev/mem") == 0)
        path = getenv("FAKE_DEV_MEM");
    return __real_open(path, flags);
}

#include VBIOS_FRAGMENT

int main(int argc, char **argv)
{
    const char *s = argc > 1 ? argv[1] : "";
    static const unsigned char image[4] = { 0x55, 0xaa, 0x40, 0xeb };
    XenPCIPassthroughState state;
    Error *err = &error_storage;
    int ok;

    memset(&state, 0, sizeof(state));
    guest_physical = calloc(1, GUEST_PHYS_SIZE);
    xen_pt_direct_vbios_copy(&state, &err);

    if (strcmp(s, "copies_image") == 0) {
        ok = memcmp(state.dev.rom.ptr, image, 4) == 0 &&
             memcmp(guest_physical + 0xc0000, image, 4) == 0;
        printf("%s %s (rom starts %02x %02x %02x %02x)\n", ok ? "PASS" : "FAIL", s,
               state.dev.rom.ptr[0], state.dev.rom.ptr[1],
               state.dev.rom.ptr[2], state.dev.rom.ptr[3]);
    } else if (strcmp(s, "registers_rom") == 0) {
        ok = state.dev.has_rom && state.dev.bar_registered &&
             state.dev.rom.addr == 0xc0000 && state.dev.rom.size == 128 * 1024;
        printf("%s %s (has_rom=%d addr=%lx size=%zu)\n", ok ? "PASS" : "FAIL", s,
               state.dev.has_rom, state.dev.rom.addr, state.dev.rom.size);
    } else if (strcmp(s, "open_fails") == 0) {
        ok = !state.dev.has_rom && strstr(error_storage.msg, "Can't open /dev/mem");
        printf("%s %s (error: '%s')\n", ok ? "PASS" : "FAIL", s, error_storage.msg);
    } else {
        fprintf(stderr, "unknown scenario '%s'\n", s);
        return 2;
    }
    free(state.dev.rom.ptr);
    free(guest_physical);
    return !ok;
}
