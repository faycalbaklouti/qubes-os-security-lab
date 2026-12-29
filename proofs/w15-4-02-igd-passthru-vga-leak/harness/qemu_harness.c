#include <stdbool.h>
#include <stdint.h>
#include <stdio.h>
#include <string.h>

typedef struct Error Error;
typedef struct PCIBus PCIBus;

static bool gfx_pt;

bool xen_igd_gfx_pt_enabled(void)
{
    return gfx_pt;
}

#include "hw/xen/xen_igd.h"

static int failures;

static void check(const char *name, XenHostPCIDevice *d, bool enabled,
                  bool expect)
{
    bool got;

    gfx_pt = enabled;
    got = is_igd_vga_passthrough(d);
    if (got != expect)
        failures++;
    printf("RESULT %-34s %s%s\n", name, got == expect ? "PASS" : "FAIL",
           got == expect ? "" : (got ? "  treated as IGD" : "  not treated as IGD"));
}

static XenHostPCIDevice mkv(uint16_t vendor, uint16_t domain, uint8_t bus,
                            uint8_t dev, uint8_t func, uint32_t cls)
{
    XenHostPCIDevice d;

    memset(&d, 0, sizeof(d));
    d.domain = domain;
    d.bus = bus;
    d.dev = dev;
    d.func = func;
    d.vendor_id = vendor;
    d.class_code = cls;
    return d;
}

static XenHostPCIDevice mk(uint16_t domain, uint8_t bus, uint8_t dev,
                           uint8_t func, uint32_t cls)
{
    return mkv(PCI_VENDOR_ID_INTEL, domain, bus, dev, func, cls);
}

int main(void)
{
    XenHostPCIDevice igd_vga = mk(0, 0, 2, 0, 0x030000);
    XenHostPCIDevice igd_dsp = mk(0, 0, 2, 0, 0x038000);
    XenHostPCIDevice arc_vga = mk(0, 3, 0, 0, 0x030000);
    XenHostPCIDevice arc_dsp = mk(0, 3, 0, 0, 0x038000);
    XenHostPCIDevice seg1 = mk(1, 0, 2, 0, 0x030000);
    XenHostPCIDevice vf = mk(0, 0, 2, 1, 0x030000);
    XenHostPCIDevice other = mk(0, 0, 2, 0, 0x020000);
    XenHostPCIDevice vendor_vga = mkv(0x1234, 0, 0, 2, 0, 0x030000);
    XenHostPCIDevice vendor_dsp = mkv(0x1234, 0, 0, 2, 0, 0x038000);

    check("igd_vga_passthrough_on", &igd_vga, true, true);
    check("igd_display_passthrough_on", &igd_dsp, true, true);
    check("igd_vga_passthrough_off", &igd_vga, false, false);
    check("igd_not_a_display_class", &other, true, false);
    check("arc_vga_0000_03_00_0", &arc_vga, true, false);
    check("arc_display_0000_03_00_0", &arc_dsp, true, false);
    check("segment1_0001_00_02_0", &seg1, true, false);
    check("igd_vf_0000_00_02_1", &vf, true, false);
    check("other_vendor_vga_at_igd_bdf", &vendor_vga, true, false);
    check("other_vendor_display_at_igd_bdf", &vendor_dsp, true, false);
    printf("SUMMARY failures=%d\n", failures);
    return failures ? 1 : 0;
}
