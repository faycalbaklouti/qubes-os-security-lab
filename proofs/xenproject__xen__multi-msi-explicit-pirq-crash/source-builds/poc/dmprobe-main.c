/*
 * audit-pass device-model verification probe (C1/H3, C2, C3, C4, C5, C6a, C6b).
 *
 * Runs as a PV64 domain with XEN_DOMCTL_set_target pointing at an HVM guest,
 * matching Qubes OS's PV Linux stubdomain privilege model (XSM_DM_PRIV).
 *
 * Modes (read from xenstore probe/mode):
 *   1  : C1/H3 high-rate map_pirq/unmap_pirq loop on MSI-X entry 1 while
 *        HVM guest vCPUs perform concurrent msixtbl_read() lookups.
 *   2  : C2 MSI-X -> MSI mode switch while MSI-X vectors remain mapped;
 *        verifies whether mmio_ro_ranges still strips _PAGE_RW on BAR3 MFN.
 *   3  : C3 Intel VT-d MULTI_MSI IRTE allocation off-by-(nr-1): creates a
 *        2-slot free gap before a victim IRTE (allocated by dom0 on probe/go=1),
 *        then maps MULTI_MSI (nr=2) on nec-usb-xhci (00:05.0).
 *   4  : C4 MAP_PIRQ_TYPE_MULTI_MSI with explicit pirq >= 0 (probe/pirq) and
 *        entry_nr (probe/nr, e.g. 0 -> alloc_msi_entry(0) ZERO_BLOCK_PTR).
 *   5  : C5 XEN_DOMCTL_bind_pt_irq(PT_IRQ_TYPE_MSI, UNMASKED) on a GSI pirq.
 *   6  : C6a XEN_DOMCTL_bind_pt_irq(PT_IRQ_TYPE_MSI, gtable!=0) on MSI-only dev.
 *   62 : C6b bind MSI-X entry 1 with gtable=0 then unbind; verifies whether
 *        msixtbl_pt_unregister() erroneously drops entry->refcnt to 0.
 */
#include <xtf.h>

const char test_title[] = "audit-pass device-model MSI/MSI-X/IOMMU verification probe";

#define DOMCTL_IFACE            0x00000017
#define DOMCTL_bind_pt_irq      38
#define DOMCTL_unbind_pt_irq    48
#define PT_IRQ_TYPE_PCI         0
#define PT_IRQ_TYPE_MSI         2
#define VMSI_UNMASKED           0x010000
#define PHYSDEVOP_map_pirq_nr   13
#define PHYSDEVOP_unmap_pirq_nr 14
#define MAP_PIRQ_TYPE_MSI_NR    0
#define MAP_PIRQ_TYPE_MULTI_NR  4

struct probe_bind_pt_irq {
    uint32_t machine_irq;
    uint32_t irq_type;
    union {
        struct { uint8_t bus, device, intx; } pci;
        struct {
            uint8_t gvec;
            uint32_t gflags;
            uint64_t gtable __attribute__((aligned(8)));
        } msi;
    } u;
};

struct probe_domctl {
    uint32_t cmd;
    uint32_t interface_version;
    uint16_t domain;
    uint16_t _pad[3];
    union {
        struct probe_bind_pt_irq bind;
        uint64_t dummy[16];
    } u;
};

struct probe_map_pirq {
    uint16_t domid;
    int type;
    int index;
    int pirq;
    int bus;
    int devfn;
    int entry_nr;
    uint64_t table_base;
};

struct probe_unmap_pirq {
    uint16_t domid;
    int pirq;
};

static uint8_t mmio_slot[PAGE_SIZE] __page_aligned_bss;

static long do_domctl(struct probe_domctl *d)
{
    return HYPERCALL1(long, __HYPERVISOR_domctl, d);
}

static long do_map_pirq(struct probe_map_pirq *m)
{
    return HYPERCALL2(long, __HYPERVISOR_physdev_op, PHYSDEVOP_map_pirq_nr, m);
}

static long do_unmap_pirq(uint16_t domid, int pirq)
{
    struct probe_unmap_pirq u = { .domid = domid, .pirq = pirq };
    return HYPERCALL2(long, __HYPERVISOR_physdev_op, PHYSDEVOP_unmap_pirq_nr, &u);
}

static unsigned long rd_def(const char *key, unsigned long def)
{
    const char *s = xenstore_read(key);
    unsigned long v = 0;

    if ( !s || !*s )
        return def;
    if ( s[0] == '0' && (s[1] == 'x' || s[1] == 'X') )
    {
        for ( s += 2; *s; s++ )
        {
            if ( *s >= '0' && *s <= '9' )
                v = (v << 4) | (*s - '0');
            else if ( *s >= 'a' && *s <= 'f' )
                v = (v << 4) | (*s - 'a' + 10);
            else if ( *s >= 'A' && *s <= 'F' )
                v = (v << 4) | (*s - 'A' + 10);
            else
                break;
        }
        return v;
    }
    for ( ; *s >= '0' && *s <= '9'; s++ )
        v = v * 10 + (*s - '0');
    return v;
}

static long bind_msi(unsigned int target, unsigned int pirq, uint32_t gflags,
                     uint64_t gtable)
{
    struct probe_domctl d = {
        .cmd = DOMCTL_bind_pt_irq,
        .interface_version = DOMCTL_IFACE,
        .domain = target,
    };

    d.u.bind.machine_irq = pirq;
    d.u.bind.irq_type = PT_IRQ_TYPE_MSI;
    d.u.bind.u.msi.gvec = 0x30;
    d.u.bind.u.msi.gflags = gflags;
    d.u.bind.u.msi.gtable = gtable;
    return do_domctl(&d);
}

static long unbind_msi(unsigned int target, unsigned int pirq)
{
    struct probe_domctl d = {
        .cmd = DOMCTL_unbind_pt_irq,
        .interface_version = DOMCTL_IFACE,
        .domain = target,
    };

    d.u.bind.machine_irq = pirq;
    d.u.bind.irq_type = PT_IRQ_TYPE_MSI;
    d.u.bind.u.msi.gvec = 0x30;
    return do_domctl(&d);
}

static void wait_go(const char *key)
{
    for ( unsigned int i = 0; i < 6000; i++ )
    {
        const char *s = xenstore_read(key);
        if ( s && s[0] == '1' )
            return;
        for ( volatile unsigned int spin = 0; spin < 2000000U; spin++ )
            asm volatile ("" ::: "memory");
    }
}

static int probe_rw_mfn(unsigned long mfn, exinfo_t *out_fault, uint32_t *out_val)
{
    unsigned long va = (unsigned long)mmio_slot;
    unsigned long orig_mfn = virt_to_mfn(mmio_slot);
    intpte_t req = ((intpte_t)mfn << PAGE_SHIFT) | _PAGE_PRESENT | _PAGE_RW |
                   _PAGE_PCD | _PAGE_PWT;
    intpte_t orig = ((intpte_t)orig_mfn << PAGE_SHIFT) | _PAGE_PRESENT | _PAGE_RW;
    long rc = hypercall_update_va_mapping(va, req, UVMF_INVLPG);
    exinfo_t fault = 0;
    uint32_t val = 0xffffffffU;

    if ( rc == 0 )
    {
        volatile uint32_t *ptr = (volatile uint32_t *)(va + 0x0c);

        asm volatile ( "1: movl (%[ptr]), %[val]\n"
                       "2:\n"
                       _ASM_EXTABLE_HANDLER(1b, 2b, %P[rec])
                       : "=a" (fault), [val] "=r" (val)
                       : "0" (0), [ptr] "r" (ptr), [rec] "p" (ex_record_fault_eax) );
        if ( !fault )
        {
            asm volatile ( "1: movl %[val], (%[ptr])\n"
                           "2:\n"
                           _ASM_EXTABLE_HANDLER(1b, 2b, %P[rec])
                           : "=a" (fault)
                           : "0" (0), [ptr] "r" (ptr), [val] "r" (val),
                             [rec] "p" (ex_record_fault_eax)
                           : "memory" );
        }
        hypercall_update_va_mapping(va, orig, UVMF_INVLPG);
    }

    *out_fault = fault;
    *out_val = val;
    return (int)rc;
}

void test_main(void)
{
    unsigned long mode, target, pirq;
    long rc = 0;

    if ( xenstore_init() )
        return xtf_error("Error: xenstore_init failed\n");

    mode = rd_def("probe/mode", 0);
    target = rd_def("probe/target", 0);
    printk("mode=%lu target=d%lu\n", mode, target);

    if ( mode == 1 )
    {
        unsigned long devfn = rd_def("probe/devfn", 0x20);
        unsigned long tbase = rd_def("probe/tbase", 0xfebd0000UL);
        unsigned long iters = rd_def("probe/iters", 15000);
        unsigned long mapped = 0, unmapped = 0;

        printk("C1_RACE_START devfn=%#lx tbase=%#lx iters=%lu\n",
               devfn, tbase, iters);
        for ( unsigned long i = 0; i < iters; i++ )
        {
            struct probe_map_pirq m = {
                .domid = target, .type = MAP_PIRQ_TYPE_MSI_NR, .index = -1,
                .pirq = -1, .bus = 0, .devfn = (int)devfn,
                .entry_nr = 1 + (int)(i & 3), .table_base = tbase,
            };
            rc = do_map_pirq(&m);
            if ( rc == 0 )
            {
                mapped++;
                if ( do_unmap_pirq(target, m.pirq) == 0 )
                    unmapped++;
            }
        }
        printk("C1_RACE_DONE iters=%lu mapped=%lu unmapped=%lu last_rc=%ld\n",
               iters, mapped, unmapped, rc);
        return xtf_success("C1/H3 race completed: %lu/%lu map/unmap cycles\n",
                           unmapped, iters);
    }
    else if ( mode == 2 )
    {
        unsigned long devfn = rd_def("probe/devfn", 0x20);
        unsigned long mfn = rd_def("probe/mfn", 0xfebd0UL);
        unsigned long count = rd_def("probe/nr", 1);
        exinfo_t f_before = 0, f_after = 0;
        uint32_t v_before = 0, v_after = 0;
        int rc_before = probe_rw_mfn(mfn, &f_before, &v_before);

        printk("C2_BEFORE mfn=%#lx map_rc=%d val=%#x write_fault=%#x rw=%d\n",
               mfn, rc_before, v_before, f_before,
               (rc_before == 0 && f_before == 0));

        for ( unsigned long i = 0; i < count; i++ )
        {
            struct probe_map_pirq m = {
                .domid = target, .type = MAP_PIRQ_TYPE_MSI_NR, .index = -1,
                .pirq = -1, .bus = 0, .devfn = (int)devfn,
                .entry_nr = 0, .table_base = 0,
            };
            rc = do_map_pirq(&m);
            printk("C2_SWITCH iter=%lu map_pirq(MSI) rc=%ld pirq=%d\n",
                   i, rc, m.pirq);
        }

        int rc_after = probe_rw_mfn(mfn, &f_after, &v_after);
        int rw_after = (rc_after == 0 && f_after == 0);
        printk("C2_AFTER mfn=%#lx map_rc=%d val=%#x write_fault=%#x rw=%d\n",
               mfn, rc_after, v_after, f_after, rw_after);
        printk("TEST_PROBE_RETURNED rc=%ld rw_before=%d rw_after=%d\n",
               rc, (rc_before == 0 && f_before == 0), rw_after);
        if ( !rw_after && rc < 0 )
            return xtf_success("C2 blocked: switch rc=%ld and MFN stays RO (fault=%#x)\n",
                               rc, f_after);
        return xtf_failure("C2 reproduced: switch rc=%ld rw_after=%d (fault=%#x)\n",
                           rc, rw_after, f_after);
    }
    else if ( mode == 3 )
    {
        struct probe_map_pirq m0 = {
            .domid = target, .type = MAP_PIRQ_TYPE_MSI_NR, .index = -1,
            .pirq = -1, .bus = 0, .devfn = 0x20, .entry_nr = 0, .table_base = 0,
        };
        struct probe_map_pirq m1 = {
            .domid = target, .type = MAP_PIRQ_TYPE_MSI_NR, .index = -1,
            .pirq = -1, .bus = 0, .devfn = 0x28, .entry_nr = 0, .table_base = 0,
        };
        long rc0 = do_map_pirq(&m0);
        long rc1 = do_map_pirq(&m1);

        printk("C3_GAP_ALLOC rc0=%ld pirq0=%d rc1=%ld pirq1=%d\n",
               rc0, m0.pirq, rc1, m1.pirq);
        wait_go("probe/go");

        long u0 = (rc0 == 0) ? do_unmap_pirq(target, m0.pirq) : -1;
        long u1 = (rc1 == 0) ? do_unmap_pirq(target, m1.pirq) : -1;
        printk("C3_GAP_FREED u0=%ld u1=%ld\n", u0, u1);

        struct probe_map_pirq mm = {
            .domid = target, .type = MAP_PIRQ_TYPE_MULTI_NR, .index = -1,
            .pirq = -1, .bus = 0, .devfn = 0x28, .entry_nr = 2, .table_base = 0,
        };
        rc = do_map_pirq(&mm);
        printk("C3_MULTI_MSI rc=%ld pirq=%d entry_nr=%d\n",
               rc, mm.pirq, mm.entry_nr);
        wait_go("probe/done");
        return xtf_success("C3 probe finished (rc=%ld pirq=%d)\n", rc, mm.pirq);
    }
    else if ( mode == 4 )
    {
        unsigned long epirq = rd_def("probe/pirq", 30);
        unsigned long nr = rd_def("probe/nr", 0);
        unsigned long devfn = rd_def("probe/devfn", 0x30);
        struct probe_map_pirq m = {
            .domid = target, .type = MAP_PIRQ_TYPE_MULTI_NR, .index = -1,
            .pirq = (int)epirq, .bus = 0, .devfn = (int)devfn,
            .entry_nr = (int)nr, .table_base = 0,
        };

        printk("C4: map_pirq(MULTI_MSI, pirq=%d, entry_nr=%d, devfn=%#x)\n",
               m.pirq, m.entry_nr, m.devfn);
        rc = do_map_pirq(&m);
        printk("C4: map_pirq rc=%ld pirq=%d\n", rc, m.pirq);
    }
    else if ( mode == 5 )
    {
        unsigned long gdev = rd_def("probe/gdev", 0);

        pirq = rd_def("probe/pirq", 0);
        printk("C5: bind_pt_irq(MSI, UNMASKED) on GSI pirq %lu\n", pirq);
        rc = bind_msi(target, pirq, VMSI_UNMASKED, 0);
        printk("C5: first bind rc=%ld\n", rc);
        if ( rc == -16 )
        {
            struct probe_domctl d = {
                .cmd = DOMCTL_unbind_pt_irq,
                .interface_version = DOMCTL_IFACE,
                .domain = target,
            };

            d.u.bind.machine_irq = pirq;
            d.u.bind.irq_type = PT_IRQ_TYPE_PCI;
            d.u.bind.u.pci.bus = 0;
            d.u.bind.u.pci.device = gdev;
            d.u.bind.u.pci.intx = 0;
            printk("C5: unbind INTx (guest dev %lu) rc=%ld\n", gdev,
                   do_domctl(&d));
            rc = bind_msi(target, pirq, VMSI_UNMASKED, 0);
            printk("C5: second bind rc=%ld\n", rc);
        }
    }
    else if ( mode == 6 )
    {
        struct probe_map_pirq m = {
            .domid = target, .type = MAP_PIRQ_TYPE_MSI_NR, .index = -1,
            .pirq = -1, .bus = 0, .devfn = (int)rd_def("probe/devfn", 0x30),
            .entry_nr = 0, .table_base = 0,
        };

        rc = do_map_pirq(&m);
        printk("C6: map_pirq(MSI, devfn %#x) rc=%ld pirq=%d\n",
               m.devfn, rc, m.pirq);
        if ( rc )
            return xtf_error("Error: map_pirq failed\n");
        printk("C6: bind_pt_irq(MSI, gtable=0xf2000000) on MSI-only pirq\n");
        rc = bind_msi(target, m.pirq, 0, 0xf2000000ULL);
        printk("C6: bind rc=%ld\n", rc);
    }
    else if ( mode == 62 )
    {
        unsigned long devfn = rd_def("probe/devfn", 0x20);
        unsigned long tbase = rd_def("probe/tbase", 0xfebd0000UL);
        unsigned long loops = rd_def("probe/nr", 5);
        struct probe_map_pirq m = {
            .domid = target, .type = MAP_PIRQ_TYPE_MSI_NR, .index = -1,
            .pirq = -1, .bus = 0, .devfn = (int)devfn,
            .entry_nr = 1, .table_base = tbase,
        };
        long brc = 0, urc = 0;

        rc = do_map_pirq(&m);
        printk("C6b: map_pirq(MSI-X entry 1) rc=%ld pirq=%d loops=%lu\n",
               rc, m.pirq, loops);
        if ( rc )
            return xtf_error("Error: map_pirq failed (%ld)\n", rc);
        for ( unsigned long i = 0; i < loops; i++ )
        {
            brc = bind_msi(target, m.pirq, 0, 0);
            urc = unbind_msi(target, m.pirq);
            printk("C6b: iter=%lu bind(gtable=0)=%ld unbind=%ld\n", i, brc, urc);
        }
        do_unmap_pirq(target, m.pirq);
        printk("C6b_DONE brc=%ld urc=%ld\n", brc, urc);
        return xtf_success("C6b probe finished\n");
    }
    else
        return xtf_error("Error: unknown mode %lu\n", mode);

    printk("TEST_PROBE_RETURNED rc=%ld\n", rc);
    if ( rc < 0 )
        xtf_success("Success: Xen refused the operation (rc=%ld)\n", rc);
    else
        xtf_failure("Fail: Xen accepted the operation (rc=%ld)\n", rc);
}
