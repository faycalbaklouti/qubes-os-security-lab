/*
 * Harness for the VRAM dirty-bitmap code in hw/i386/xen/xen-hvm.c.
 *
 * Links the real, ASan/UBSan-instrumented hw_i386_xen_xen-hvm.c.o object
 * from a QEMU master x86_64-softmmu build tree.  The object is driven only
 * through its own entry points:
 *   xen_hvm_init_pc()          -> hands us its MemoryListener via
 *                                 xen_register_ioreq()
 *   xen_register_framebuffer() -> marks the VRAM region
 *   arch_xen_set_memory()      -> creates the XenPhysmap entry for VRAM
 *   listener->log_sync()       -> xen_sync_dirty_bitmap()
 *
 * libxendevicemodel is replaced by a fake xendevicemodel_track_dirty_vram()
 * which, like the real library, copies a bitmap of (nr + 7) / 8 bytes into
 * the caller's buffer.  memory_region_set_dirty() is recorded.
 *
 * SPDX-License-Identifier: CC0-1.0
 */
#include "qemu/osdep.h"
#include "qemu/notify.h"
#include "qemu/units.h"
#include "hw/xen/xen-x86.h"
#include "qapi/error.h"
#include "hw/core/hw-error.h"
#include "hw/i386/pc.h"
#include "hw/xen/xen_native.h"
#include "hw/xen/xen-hvm-common.h"
#include "hw/xen/arch_hvm.h"
#include "system/runstate.h"
#include "system/xen.h"
#include "system/xen-mapcache.h"

#define VRAM_BASE 0xf0000000ULL
#define VRAM_SIZE (16 * MiB)

/* ---- globals normally provided by the rest of QEMU --------------------- */
bool xen_allowed = true;
uint32_t xen_domid = 1;
bool xen_is_stubdomain;
xc_interface *xen_xc;
xendevicemodel_handle *xen_dmod = (void *)0x1;
MemoryRegion xen_memory;

static MemoryListener *xen_listener;
static XenIOState *xen_state;

void xen_register_ioreq(XenIOState *state, unsigned int max_cpus,
                        uint8_t handle_bufioreq,
                        const MemoryListener *xen_memory_listener,
                        bool mapcache)
{
    xen_state = state;
    xen_listener = (MemoryListener *)xen_memory_listener;
}

void xen_region_add(MemoryListener *listener, MemoryRegionSection *section)
{
}

void xen_region_del(MemoryListener *listener, MemoryRegionSection *section)
{
}

uint8_t *xen_replace_cache_entry(hwaddr old_phys_addr, hwaddr new_phys_addr,
                                 hwaddr size)
{
    return NULL;
}

/* ---- fake libxendevicemodel / libxenctrl / xenstore -------------------- */

int xendevicemodel_track_dirty_vram(xendevicemodel_handle *dmod,
                                    domid_t domid, uint64_t first_pfn,
                                    uint32_t nr, unsigned long *dirty_bitmap)
{
    size_t bytes = (nr + 7) / 8;
    uint8_t *xen_bitmap;

    if (!nr) {
        return 0;
    }
    /* Xen reports pages 0 and 2 of the requested range as dirty. */
    xen_bitmap = g_malloc0(bytes);
    xen_bitmap[0] = 0x05;
    printf("  Xen track_dirty_vram: first_pfn 0x%" PRIx64 ", nr %u ->"
           " copying %zu bitmap bytes\n", first_pfn, nr, bytes);
    memcpy(dirty_bitmap, xen_bitmap, bytes);
    g_free(xen_bitmap);
    return 0;
}

int xendevicemodel_relocate_memory(xendevicemodel_handle *dmod,
                                   domid_t domid, uint32_t size,
                                   uint64_t src_gfn, uint64_t dst_gfn)
{
    return 0;
}

int xendevicemodel_pin_memory_cacheattr(xendevicemodel_handle *dmod,
                                        domid_t domid, uint64_t start,
                                        uint64_t end, uint32_t type)
{
    return 0;
}

int xendevicemodel_set_mem_type(xendevicemodel_handle *dmod, domid_t domid,
                                hvmmem_type_t mem_type, uint64_t first_pfn,
                                uint32_t nr)
{
    return 0;
}

int xendevicemodel_modified_memory(xendevicemodel_handle *dmod,
                                   domid_t domid, uint64_t first_pfn,
                                   uint32_t nr)
{
    return 0;
}

int xendevicemodel_inject_msi(xendevicemodel_handle *dmod, domid_t domid,
                              uint64_t msi_addr, uint32_t msi_data)
{
    return 0;
}

int xendevicemodel_set_isa_irq_level(xendevicemodel_handle *dmod,
                                     domid_t domid, uint8_t irq,
                                     unsigned int level)
{
    return 0;
}

int xendevicemodel_set_pci_intx_level(xendevicemodel_handle *dmod,
                                      domid_t domid, uint16_t segment,
                                      uint8_t bus, uint8_t device,
                                      uint8_t intx, unsigned int level)
{
    return 0;
}

int xendevicemodel_set_pci_link_route(xendevicemodel_handle *dmod,
                                      domid_t domid, uint8_t link,
                                      uint8_t irq)
{
    return 0;
}

int xc_set_hvm_param(xc_interface *handle, uint32_t dom, int param,
                     unsigned long value)
{
    return 0;
}

void *xs_read(struct xs_handle *h, xs_transaction_t t, const char *path,
              unsigned int *len)
{
    return NULL;
}

/* ---- fake memory API / QOM / qdev -------------------------------------- */

static MemoryRegion vram;
static MemoryRegion sysmem;
static int dirty_calls;
static hwaddr dirty_offsets[64];

MemoryRegion *get_system_memory(void)
{
    return &sysmem;
}

bool memory_region_init_ram(MemoryRegion *mr, Object *owner, const char *name,
                            uint64_t size, Error **errp)
{
    return true;
}

void memory_region_init_alias(MemoryRegion *mr, Object *owner,
                              const char *name, MemoryRegion *orig,
                              hwaddr offset, uint64_t size)
{
}

void memory_region_add_subregion(MemoryRegion *mr, hwaddr offset,
                                 MemoryRegion *subregion)
{
}

ram_addr_t memory_region_get_ram_addr(const MemoryRegion *mr)
{
    return 0x40000000;
}

void *memory_region_get_ram_ptr(const MemoryRegion *mr)
{
    return NULL;
}

bool memory_region_is_logging(const MemoryRegion *mr, uint8_t client)
{
    return mr == &vram;
}

const char *memory_region_name(const MemoryRegion *mr)
{
    return "vga.vram";
}

void memory_region_set_dirty(MemoryRegion *mr, hwaddr addr, hwaddr size)
{
    if (dirty_calls < 64) {
        dirty_offsets[dirty_calls] = addr;
    }
    dirty_calls++;
    printf("  memory_region_set_dirty(%s, offset 0x%" PRIx64 ", size 0x%"
           PRIx64 ")\n", mr == &vram ? "vram" : "?", (uint64_t)addr,
           (uint64_t)size);
}

bool memory_global_dirty_log_start(unsigned int flags, Error **errp)
{
    return true;
}

void memory_global_dirty_log_stop(unsigned int flags)
{
}

Object *object_dynamic_cast_assert(Object *obj, const char *typename,
                                   const char *file, int line,
                                   const char *func)
{
    return obj;
}

/* Only referenced by util/qemu-print.c from libqemuutil.a. */
Object *object_dynamic_cast(Object *obj, const char *typename)
{
    return NULL;
}

uint64_t object_property_get_uint(Object *obj, const char *name, Error **errp)
{
    return 0;
}

Object *qdev_get_machine(void)
{
    return NULL;
}

DeviceState *qdev_new(const char *name)
{
    abort();
}

bool qdev_realize_and_unref(DeviceState *dev, BusState *bus, Error **errp)
{
    abort();
}

qemu_irq qdev_get_gpio_in(DeviceState *dev, int n)
{
    abort();
}

void qdev_init_gpio_in(DeviceState *dev, qemu_irq_handler handler, int n)
{
}

void type_register_static_array(const TypeInfo *infos, int nr_infos)
{
}

void qemu_register_suspend_notifier(Notifier *notifier)
{
}

void qemu_register_wakeup_notifier(Notifier *notifier)
{
}

bool runstate_check(RunState state)
{
    return false;
}

void hw_error(const char *fmt, ...)
{
    abort();
}

/* ---- test ---------------------------------------------------------------- */

static MemoryRegionSection section(hwaddr start, uint64_t size)
{
    MemoryRegionSection s = {
        .mr = &vram,
        .offset_within_address_space = start,
        .offset_within_region = start - VRAM_BASE,
        .size = int128_make64(size),
    };
    return s;
}

static void do_sync(const char *label, hwaddr start, uint64_t size)
{
    MemoryRegionSection s = section(start, size);

    printf("log_sync %s: section [0x%" PRIx64 ", +0x%" PRIx64 ")\n", label,
           (uint64_t)start, size);
    xen_listener->log_sync(xen_listener, &s);
}

int main(int argc, char **argv)
{
    const char *which = argc > 1 ? argv[1] : "grow";
    static PCMachineState *pcms;
    MemoryRegion *ram = NULL;
    MemoryRegionSection whole;

    pcms = g_malloc0(sizeof(PCMachineState));

    setvbuf(stdout, NULL, _IONBF, 0);
    MACHINE(pcms)->smp.max_cpus = 1;
    MACHINE(pcms)->ram_size = 512 * MiB;
    xen_hvm_init_pc(pcms, &ram);
    if (!xen_listener || !xen_listener->log_sync) {
        fprintf(stderr, "xen_hvm_init_pc did not register its listener\n");
        return 2;
    }

    vram.ram = true;
    xen_register_framebuffer(&vram);
    whole = section(VRAM_BASE, VRAM_SIZE);
    arch_xen_set_memory(xen_state, &whole, true);
    printf("framebuffer physmap: [0x%" PRIx64 ", +0x%" PRIx64 ")\n",
           (uint64_t)VRAM_BASE, (uint64_t)VRAM_SIZE);

    if (!strcmp(which, "grow")) {
        /*
         * VRAM split in two by an overlapping region at +1 MiB: the first
         * piece is synced first and is smaller than the second piece.
         */
        do_sync("piece 1", VRAM_BASE, 1 * MiB);
        do_sync("piece 2", VRAM_BASE + 2 * MiB, 14 * MiB);
    } else {
        /* Larger piece first, then a piece in the middle of the VRAM. */
        int first;

        do_sync("piece 1", VRAM_BASE, 16 * MiB);
        first = dirty_calls;
        do_sync("piece 2", VRAM_BASE + 1 * MiB, 64 * KiB);
        if (dirty_calls != first + 2 ||
            dirty_offsets[first] != 0x100000 ||
            dirty_offsets[first + 1] != 0x102000) {
            printf("offset: FAIL (piece 2 must dirty 0x100000 and"
                   " 0x102000)\n");
            return 1;
        }
        printf("offset: PASS\n");
    }
    printf("done, %d set_dirty calls\n", dirty_calls);
    return 0;
}
