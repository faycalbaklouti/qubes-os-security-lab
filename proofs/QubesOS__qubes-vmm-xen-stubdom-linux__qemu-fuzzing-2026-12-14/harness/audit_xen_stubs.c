/*
 * audit test-only stand-ins for the Xen calls that xen-pci-passthrough and
 * xen-platform make (not part of any shipped build). The fuzz binary never
 * runs under Xen; each stand-in answers the way Xen 4.19 answers a call that
 * succeeds, so the QEMU code after the call is reached.
 */
#include "qemu/osdep.h"
#include "hw/xen/xen_native.h"

int xc_version(xc_interface *xch, int cmd, void *arg)
{
    if (cmd == XENVER_get_features) {
        xen_feature_info_t *fi = arg;

        fi->submap = fi->submap_idx == 0 ? 1U << XENFEAT_dm_msix_all_writes : 0;
        return 0;
    }
    errno = ENOSYS;
    return -1;
}

int xc_physdev_map_pirq(xc_interface *xch, uint32_t domid, int index,
                        int *pirq)
{
    if (*pirq < 0) {
        *pirq = 32 + (index & 0xff);
    }
    return 0;
}

int xc_physdev_map_pirq_msi(xc_interface *xch, uint32_t domid, int index,
                            int *pirq, int devfn, int bus, int entry_nr,
                            uint64_t table_base)
{
    *pirq = 512 + (entry_nr & 0x7ff);
    return 0;
}

int xc_physdev_unmap_pirq(xc_interface *xch, uint32_t domid, int pirq)
{
    return 0;
}

int xc_domain_memory_mapping(xc_interface *xch, uint32_t domid,
                             unsigned long first_gfn, unsigned long first_mfn,
                             unsigned long nr_mfns, uint32_t add_mapping)
{
    return 0;
}

int xc_domain_ioport_mapping(xc_interface *xch, uint32_t domid,
                             uint32_t first_gport, uint32_t first_mport,
                             uint32_t nr_ports, uint32_t add_mapping)
{
    return 0;
}

int xc_domain_update_msi_irq(xc_interface *xch, uint32_t domid, uint32_t gvec,
                             uint32_t pirq, uint32_t gflags, uint64_t gtable)
{
    return 0;
}

int xc_domain_unbind_msi_irq(xc_interface *xch, uint32_t domid, uint32_t gvec,
                             uint32_t pirq, uint32_t gflags)
{
    return 0;
}

int xc_domain_unbind_pt_irq(xc_interface *xch, uint32_t domid,
                            uint8_t machine_irq, uint8_t irq_type, uint8_t bus,
                            uint8_t device, uint8_t intx, uint8_t isa_irq)
{
    return 0;
}

int xc_domain_bind_pt_pci_irq(xc_interface *xch, uint32_t domid,
                              uint8_t machine_irq, uint8_t bus, uint8_t device,
                              uint8_t intx)
{
    return 0;
}

int xendevicemodel_set_mem_type(xendevicemodel_handle *dmod, domid_t domid,
                                hvmmem_type_t mem_type, uint64_t first_pfn,
                                uint32_t nr)
{
    return 0;
}
