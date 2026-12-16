/*
 * dmprobe: issue the interrupt hypercalls a device model may make for
 * its target domain, with arguments the shipped device model never uses.
 * It runs inside the stub domain of an HVM guest, which is the position of a
 * compromised device model.  One command per run:
 *
 *   map       <target> <type> <pirq> <bus> <devfn> <entry_nr>
 *   unmap     <target> <pirq>
 *   bindmsi   <target> <pirq> <gvec> <gflags> <gtable>
 *   unbindpci <target> <pirq> <bus> <device> <intx>
 *
 * map is PHYSDEVOP_map_pirq with index -1 and table_base 0 (type 0 is MSI,
 * 4 is MULTI_MSI, pirq -1 lets Xen choose); bindmsi and unbindpci are
 * XEN_DOMCTL_bind_pt_irq (PT_IRQ_TYPE_MSI) and XEN_DOMCTL_unbind_pt_irq
 * (PT_IRQ_TYPE_PCI).  Numbers may be given in hex.  Xen 4.19 interface.
 */
#include <errno.h>
#include <fcntl.h>
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <sys/ioctl.h>
#include <sys/mman.h>
#include <unistd.h>

#define HYPERVISOR_physdev_op 33
#define HYPERVISOR_domctl 36
#define PHYSDEVOP_map_pirq 13
#define PHYSDEVOP_unmap_pirq 14
#define XEN_DOMCTL_INTERFACE_VERSION 0x00000017
#define XEN_DOMCTL_bind_pt_irq 38
#define XEN_DOMCTL_unbind_pt_irq 48
#define PT_IRQ_TYPE_PCI 0
#define PT_IRQ_TYPE_MSI 2

struct privcmd_hypercall {
    uint64_t op;
    uint64_t arg[5];
};
#define IOCTL_PRIVCMD_HYPERCALL \
    _IOC(_IOC_NONE, 'P', 0, sizeof(struct privcmd_hypercall))

struct physdev_map_pirq {
    uint16_t domid;
    int type;
    int index;
    int pirq;
    int bus;
    int devfn;
    int entry_nr;
    uint64_t table_base;
};

struct physdev_unmap_pirq {
    uint16_t domid;
    int pirq;
};

struct bind_pt_irq {
    uint32_t machine_irq;
    uint32_t irq_type;
    union {
        struct {
            uint8_t bus;
            uint8_t device;
            uint8_t intx;
        } pci;
        struct {
            uint8_t gvec;
            uint32_t gflags;
            uint64_t gtable __attribute__((aligned(8)));
        } msi;
    } u;
};

struct domctl {
    uint32_t cmd;
    uint32_t interface_version;
    uint16_t domain;
    uint16_t pad[3];
    union {
        struct bind_pt_irq bind;
        uint8_t pad[128];
    } u __attribute__((aligned(8)));
};

static int privcmd = -1;

static long hypercall(uint64_t op, void *arg0, void *arg1)
{
    struct privcmd_hypercall h = {
        .op = op,
        .arg = { (uint64_t)(uintptr_t)arg0, (uint64_t)(uintptr_t)arg1 },
    };
    long rc = ioctl(privcmd, IOCTL_PRIVCMD_HYPERCALL, &h);

    return rc < 0 ? -errno : rc;
}

static long num(const char *s)
{
    return strtol(s, NULL, 0);
}

static long physdev(int cmd, void *arg)
{
    return hypercall(HYPERVISOR_physdev_op, (void *)(uintptr_t)cmd, arg);
}

static long domctl_bind(uint32_t cmd, uint16_t target, struct bind_pt_irq *b)
{
    static struct domctl d;

    memset(&d, 0, sizeof(d));
    d.cmd = cmd;
    d.interface_version = XEN_DOMCTL_INTERFACE_VERSION;
    d.domain = target;
    d.u.bind = *b;

    return hypercall(HYPERVISOR_domctl, &d, NULL);
}

int main(int argc, char **argv)
{
    long rc;

    if ( argc < 3 )
    {
        fprintf(stderr, "usage: see the comment at the top of the source\n");
        return 2;
    }
    if ( mlockall(MCL_CURRENT | MCL_FUTURE) )
        perror("mlockall");
    privcmd = open("/dev/xen/privcmd", O_RDWR);
    if ( privcmd < 0 )
    {
        perror("/dev/xen/privcmd");
        return 1;
    }

    if ( !strcmp(argv[1], "map") && argc == 8 )
    {
        static struct physdev_map_pirq m;

        m.domid = num(argv[2]);
        m.type = num(argv[3]);
        m.index = -1;
        m.pirq = num(argv[4]);
        m.bus = num(argv[5]);
        m.devfn = num(argv[6]);
        m.entry_nr = num(argv[7]);
        rc = physdev(PHYSDEVOP_map_pirq, &m);
        printf("map type=%d bus=%d devfn=%#x rc=%ld pirq=%d entry_nr=%d\n",
               m.type, m.bus, m.devfn, rc, m.pirq, m.entry_nr);
    }
    else if ( !strcmp(argv[1], "unmap") && argc == 4 )
    {
        static struct physdev_unmap_pirq u;

        u.domid = num(argv[2]);
        u.pirq = num(argv[3]);
        rc = physdev(PHYSDEVOP_unmap_pirq, &u);
        printf("unmap pirq=%d rc=%ld\n", u.pirq, rc);
    }
    else if ( !strcmp(argv[1], "bindmsi") && argc == 7 )
    {
        struct bind_pt_irq b = {
            .machine_irq = num(argv[3]),
            .irq_type = PT_IRQ_TYPE_MSI,
        };

        b.u.msi.gvec = num(argv[4]);
        b.u.msi.gflags = num(argv[5]);
        b.u.msi.gtable = strtoull(argv[6], NULL, 0);
        rc = domctl_bind(XEN_DOMCTL_bind_pt_irq, num(argv[2]), &b);
        printf("bindmsi pirq=%u gflags=%#x gtable=%#llx rc=%ld\n",
               b.machine_irq, b.u.msi.gflags,
               (unsigned long long)b.u.msi.gtable, rc);
    }
    else if ( !strcmp(argv[1], "unbindpci") && argc == 7 )
    {
        struct bind_pt_irq b = {
            .machine_irq = num(argv[3]),
            .irq_type = PT_IRQ_TYPE_PCI,
        };

        b.u.pci.bus = num(argv[4]);
        b.u.pci.device = num(argv[5]);
        b.u.pci.intx = num(argv[6]);
        rc = domctl_bind(XEN_DOMCTL_unbind_pt_irq, num(argv[2]), &b);
        printf("unbindpci pirq=%u bus=%u device=%u intx=%u rc=%ld\n",
               b.machine_irq, b.u.pci.bus, b.u.pci.device, b.u.pci.intx, rc);
    }
    else
    {
        fprintf(stderr, "bad command or argument count\n");
        return 2;
    }

    return rc < 0;
}
