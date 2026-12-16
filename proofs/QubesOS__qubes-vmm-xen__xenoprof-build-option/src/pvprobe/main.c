/*
 * PV hypercall reachability probe.
 *
 * Runs as an unprivileged PV64 domU.  If dom0 has made it the device model
 * of an HVM domain with XEN_DOMCTL_set_target (cmdline "target=N mode=dm"),
 * it also checks what it may do on that target; with "mode=nodm" the same
 * target-directed calls are expected to be refused.  Every call uses
 * arguments that are either rejected before any state changes, or only touch
 * this domain or its throwaway paused target.
 */
#include <xtf.h>

const char test_title[] = "PV hypercall reachability probe";

#define HC_platform_op   7
#define HC_console_io   18
#define HC_xsm_op       27
#define HC_xenoprof_op  31
#define HC_sysctl       35
#define HC_xenpmu_op    40
#define HC_hypfs_op     42
#define HC_mca          48

#define XENOPROF_init              0
#define XENOPROF_reserve_counters  5
#define XENOPROF_enable_virq       8
#define XENOPROF_disable_virq     11
#define XENOPROF_get_buffer       14

#define PHYSDEVOP_apic_read        8
#define PHYSDEVOP_map_pirq        13
#define MAP_PIRQ_TYPE_GSI        0x1

#define XENMEM_set_memory_map     13
#define XENPMU_init                4
#define XEN_MC_physcpuinfo         3
#define XEN_MCA_INTERFACE_VERSION 0x01ecc003
#define XEN_HYPFS_OP_get_version   0
#define CONSOLEIO_write            0
#define SEGBASE_FS                 0
#define CALLBACKTYPE_syscall       2
#define MARKER_EXP_U26             0x3632552d505845UL
#define XEN_SYSCTL_INTERFACE_VERSION 0x00000015
#define XEN_SYSCTL_physinfo        3
#define XENPF_INTERFACE_VERSION    0x03000001
#define XENPF_get_cpuinfo         55

struct xp_init {
    int32_t num_events;
    int32_t is_primary;
    char cpu_type[64];
};

struct xp_getbuf {
    int32_t max_samples;
    int32_t nbuf;
    int32_t bufsize;
    uint64_t buf_gmaddr;
};

struct pmap {
    uint16_t domid;
    int type;
    int index;
    int pirq;
    int bus;
    int devfn;
    int entry_nr;
    uint64_t table_base;
};

struct e820e {
    uint64_t addr;
    uint64_t size;
    uint32_t type;
} __attribute__((packed));

struct fmmap {
    uint16_t domid;
    struct {
        unsigned int nr_entries;
        uint64_t buffer;
    } map;
};

struct cb_reg {
    uint16_t type;
    uint16_t flags;
    uint64_t address;
};

static uint8_t scratch[PAGE_SIZE] __page_aligned_bss;
static uint8_t window[PAGE_SIZE] __page_aligned_bss;

static unsigned int fails;

static void report(const char *name, long rc, long expect, const char *why)
{
    bool ok = (rc == expect);

    printk("PROBE %-34s rc=%-4ld expect=%-4ld %s  (%s)\n",
           name, rc, expect, ok ? "OK" : "MISMATCH", why);
    if ( !ok )
        fails++;
}

static const char *find(const char *s, const char *key)
{
    size_t n = strlen(key);

    for ( ; *s; s++ )
        if ( !strncmp(s, key, n) )
            return s;
    return NULL;
}

static unsigned int parse_uint(const char *s, const char *key, bool *found)
{
    unsigned int v = 0;
    const char *p = find(s, key);

    *found = false;
    if ( !p )
        return 0;
    p += strlen(key);
    while ( *p >= '0' && *p <= '9' )
    {
        v = v * 10 + (*p - '0');
        p++;
        *found = true;
    }
    return v;
}

static void probe_self(void)
{
    struct xp_init xi = {};
    struct xp_getbuf gb = { .max_samples = 16 };
    long rc;

    rc = _hypercall64_2(long, HC_xenoprof_op, XENOPROF_init, &xi);
    printk("INFO xenoprof init: rc=%ld num_events=%d is_primary=%d cpu_type='%s'\n",
           rc, xi.num_events, xi.is_primary, xi.cpu_type);
    if ( rc == -ENOSYS )
    {
        printk("INFO xenoprof_op not in the hypercall table (CONFIG_XENOPROF=n)\n");
        report("xenoprof_op(get_buffer)",
               _hypercall64_2(long, HC_xenoprof_op, XENOPROF_get_buffer, &gb),
               -ENOSYS, "no xenoprof");
    }
    else
    {
    if ( rc == 0 )
        report("xenoprof_op(init).is_primary", xi.is_primary, 0,
               "only the hardware domain becomes primary");
    else
        report("xenoprof_op(init)", rc, -ENODEV, "CPU model unsupported by oprofile");

    rc = _hypercall64_2(long, HC_xenoprof_op, XENOPROF_reserve_counters, NULL);
    report("xenoprof_op(reserve_counters)", rc, -EPERM, "privileged op, not primary");

    rc = _hypercall64_2(long, HC_xenoprof_op, XENOPROF_get_buffer, &gb);
    printk("INFO xenoprof get_buffer: rc=%ld nbuf=%d bufsize=%d buf_gmaddr=%#lx\n",
           rc, gb.nbuf, gb.bufsize, (unsigned long)gb.buf_gmaddr);
    report("xenoprof_op(get_buffer)", rc, 0,
           "NONPRIV: any PV domain gets a shared buffer");

    rc = _hypercall64_2(long, HC_xenoprof_op, XENOPROF_enable_virq, NULL);
    report("xenoprof_op(enable_virq)", rc, -EPERM, "not on the active list");

    rc = _hypercall64_2(long, HC_xenoprof_op, XENOPROF_disable_virq, NULL);
    report("xenoprof_op(disable_virq)", rc, -EPERM, "not on the active list");
    }

    memset(scratch, 0, sizeof(scratch));
    ((uint32_t *)scratch)[0] = XEN_MC_physcpuinfo;
    ((uint32_t *)scratch)[1] = XEN_MCA_INTERFACE_VERSION;
    rc = _hypercall64_1(long, HC_mca, scratch);
    report("mca(physcpuinfo)", rc, -EPERM, "xsm_do_mca XSM_PRIV");

    memset(scratch, 0, sizeof(scratch));
    ((uint32_t *)scratch)[0] = XENPF_get_cpuinfo;
    ((uint32_t *)scratch)[1] = XENPF_INTERFACE_VERSION;
    rc = _hypercall64_1(long, HC_platform_op, scratch);
    report("platform_op(get_cpuinfo)", rc, -EPERM, "xsm_platform_op XSM_PRIV");

    memset(scratch, 0, sizeof(scratch));
    ((uint32_t *)scratch)[0] = XEN_SYSCTL_physinfo;
    ((uint32_t *)scratch)[1] = XEN_SYSCTL_INTERFACE_VERSION;
    rc = _hypercall64_1(long, HC_sysctl, scratch);
    report("sysctl(physinfo)", rc, -EPERM, "xsm_sysctl XSM_PRIV");

    rc = _hypercall64_5(long, HC_hypfs_op, XEN_HYPFS_OP_get_version, 0, 0, 0, 0);
    report("hypfs_op(get_version)", rc, -EPERM, "xsm_hypfs_op XSM_PRIV");

    rc = _hypercall64_3(long, HC_console_io, CONSOLEIO_write, 5, "probe");
    report("console_io(write)", rc, -EPERM, "not is_console, VERBOSE_DEBUG off");

    memset(scratch, 0, sizeof(scratch));
    rc = _hypercall64_2(long, HC_xenpmu_op, XENPMU_init, scratch);
    report("xenpmu_op(init)", rc, -EOPNOTSUPP, "vPMU off by default");

    rc = _hypercall64_1(long, HC_xsm_op, scratch);
    report("xsm_op", rc, -ENOSYS, "dummy XSM");

    {
        struct xen_trap_info ti[2] = {
            { .vector = 0x21, .cs = __KERN_CS, .address = 0x8000000000000000UL },
            { },
        };

        rc = hypercall_set_trap_table(ti);
        report("set_trap_table(non-canonical)", rc, -EINVAL, "is_canonical_address");
    }

    rc = _hypercall64_2(long, __HYPERVISOR_set_segment_base, SEGBASE_FS,
                        0x8000000000000000UL);
    report("set_segment_base(FS, non-canonical)", rc, -EINVAL, "is_canonical_address");

    {
        struct cb_reg cb = { .type = CALLBACKTYPE_syscall,
                             .address = 0x8000000000000000UL };

        rc = hypercall_callback_op(CALLBACKOP_register, &cb);
        report("callback_op(register, non-canonical)", rc, -EINVAL,
               "is_canonical_address");
    }

    {
        mmuext_op_t op = { .cmd = MMUEXT_SET_LDT,
                           .arg1.linear_addr = (unsigned long)scratch,
                           .arg2.nr_ents = 8193 };

        rc = hypercall_mmuext_op(&op, 1, NULL, DOMID_SELF);
        report("mmuext_op(SET_LDT, 8193 ents)", rc, -EINVAL, "ents > 8192");
    }

    rc = hypercall_update_descriptor(virt_to_maddr(scratch) + 1, (user_desc){});
    report("update_descriptor(misaligned)", rc, -EINVAL, "IS_ALIGNED check");

    {
        struct pmap pm = { .domid = DOMID_SELF, .type = MAP_PIRQ_TYPE_GSI,
                           .index = 9, .pirq = -1 };

        rc = hypercall_physdev_op(PHYSDEVOP_map_pirq, &pm);
        report("physdev map_pirq(DOMID_SELF)", rc, -EPERM, "XSM_DM_PRIV needs d->target");
    }

    memset(scratch, 0, sizeof(scratch));
    rc = hypercall_physdev_op(PHYSDEVOP_apic_read, scratch);
    report("physdev apic_read", rc, -EPERM, "xsm_apic XSM_PRIV");
}

static void probe_target(unsigned int t, bool dm)
{
    long rc;
    unsigned long va = (unsigned long)window;
    intpte_t orig = pte_from_virt(window, PF_SYM(AD, RW, P));

    rc = _hypercall64_4(long, __HYPERVISOR_update_va_mapping_otherdomain,
                        va, pte_from_gfn(0x100, PF_SYM(AD, RW, P)),
                        UVMF_INVLPG, t);
    report("update_va_mapping_otherdomain(target)", rc, dm ? 0 : -EPERM,
           dm ? "XSM_TARGET: own target" : "XSM_TARGET: not my target");
    if ( rc == 0 )
    {
        printk("INFO target gfn 0x100 first qword: %#lx\n",
               *(volatile unsigned long *)window);
        hypercall_update_va_mapping(va, orig, UVMF_INVLPG);
    }

    rc = _hypercall64_4(long, __HYPERVISOR_update_va_mapping_otherdomain,
                        va, pte_from_gfn(0x100, PF_SYM(AD, RW, P)),
                        UVMF_INVLPG, 0);
    report("update_va_mapping_otherdomain(dom0)", rc, -EPERM, "XSM_TARGET refuses dom0");
    if ( rc == 0 )
        hypercall_update_va_mapping(va, orig, UVMF_INVLPG);

    {
        mmuext_op_t op = { .cmd = MMUEXT_PIN_L1_TABLE, .arg1.mfn = 0x100 };

        rc = hypercall_mmuext_op(&op, 1, NULL, t);
        report("mmuext_op(PIN_L1, foreign=target)", rc, -EINVAL,
               "page owner must be PV");

        rc = hypercall_mmuext_op(&op, 1, NULL, 0);
        report("mmuext_op(PIN_L1, foreign=dom0)", rc, -EPERM, "XSM_TARGET refuses dom0");
    }

    {
        mmu_update_t mu = { .ptr = (0x100UL << PAGE_SHIFT) | MMU_MACHPHYS_UPDATE,
                            .val = 0 };

        rc = hypercall_mmu_update(&mu, 1, NULL, t);
        report("mmu_update(MACHPHYS, owner=target)", rc, -EINVAL,
               "translated page owner refused");
    }

    {
        mmu_update_t mu = { .ptr = (0x200UL << PAGE_SHIFT) | MMU_NORMAL_PT_UPDATE,
                            .val = MARKER_EXP_U26 };

        rc = hypercall_mmu_update(&mu, 1, NULL, ((t + 1) << 16) | DOMID_SELF);
        report("mmu_update(pt_owner=target, raw write)", rc, -EOPNOTSUPP,
               "paging_mode_refcounts(pt_owner) for HAP targets");
        if ( dm && rc == 0 &&
             _hypercall64_4(long, __HYPERVISOR_update_va_mapping_otherdomain,
                            va, pte_from_gfn(0x200, PF_SYM(AD, RW, P)),
                            UVMF_INVLPG, t) == 0 )
        {
            printk("INFO target gfn 0x200 qword after raw write: %#lx\n",
                   *(volatile unsigned long *)window);
            hypercall_update_va_mapping(va, orig, UVMF_INVLPG);
        }
    }

    {
        struct pmap pm = { .domid = t, .type = MAP_PIRQ_TYPE_GSI,
                           .index = 9, .pirq = -1 };

        rc = hypercall_physdev_op(PHYSDEVOP_map_pirq, &pm);
        report("physdev map_pirq(target, GSI 9)", rc, dm ? -EINVAL : -EPERM,
               dm ? "XSM_DM_PRIV passes; caller holds no pirq 9"
                  : "XSM_DM_PRIV: not my target");
    }

    {
        static struct e820e e = { .addr = 0, .size = 0x100000, .type = 1 };
        struct fmmap fm = { .domid = t,
                            .map = { .nr_entries = 1,
                                     .buffer = (unsigned long)&e } };

        rc = hypercall_memory_op(XENMEM_set_memory_map, &fm);
        report("memory_op(set_memory_map, target)", rc, dm ? 0 : -EPERM,
               dm ? "XSM_TARGET: own target" : "XSM_TARGET: not my target");

        fm.domid = 0;
        rc = hypercall_memory_op(XENMEM_set_memory_map, &fm);
        report("memory_op(set_memory_map, dom0)", rc, -EPERM, "XSM_TARGET refuses dom0");
    }
}

void test_main(void)
{
    const char *cmdline = (const char *)pv_start_info->cmd_line;
    bool have_t, dm = find(cmdline, "mode=dm") != NULL;
    unsigned int t = parse_uint(cmdline, "target=", &have_t);

    printk("INFO cmdline='%s' target=%s%u mode=%s\n", cmdline,
           have_t ? "" : "none/", t, dm ? "dm" : "nodm");

    probe_self();
    if ( have_t )
        probe_target(t, dm);

    if ( fails )
        xtf_failure("%u probe(s) did not match the expected gate\n", fails);
    else
        xtf_success("all probes matched the expected gates\n");
}

/*
 * Local variables:
 * mode: C
 * c-file-style: "BSD"
 * c-basic-offset: 4
 * tab-width: 4
 * indent-tabs-mode: nil
 * End:
 */
