#include <xtf.h>

const char test_title[] = "audit-pass H3 continuous MSI-X table reader for stubdom RCU race";

#define E1000_BAR0_ADDR 0xf1080000U
#define E1000_BAR3_ADDR 0xf10c0000U

static volatile unsigned int running;
static volatile unsigned long ap_reads[3];
static volatile uint32_t *msix_tbl;

static uint32_t pci_cfg_read32(uint8_t dev, uint8_t reg)
{
    outl(0x80000000U | ((uint32_t)dev << 11) | (reg & ~3U), 0xcf8);
    return inl(0xcfc);
}

static uint16_t pci_cfg_read16(uint8_t dev, uint8_t reg)
{
    outl(0x80000000U | ((uint32_t)dev << 11) | (reg & ~3U), 0xcf8);
    return inw(0xcfc + (reg & 2U));
}

static void pci_cfg_write32(uint8_t dev, uint8_t reg, uint32_t val)
{
    outl(0x80000000U | ((uint32_t)dev << 11) | (reg & ~3U), 0xcf8);
    outl(val, 0xcfc);
}

static void pci_cfg_write16(uint8_t dev, uint8_t reg, uint16_t val)
{
    outl(0x80000000U | ((uint32_t)dev << 11) | (reg & ~3U), 0xcf8);
    outw(val, 0xcfc + (reg & 2U));
}

static void ap_worker(unsigned int idx)
{
    uint32_t sink = 0;
    unsigned int v = 1 + idx;

    while ( !running )
        rmb();

    /*
     * Pure in-Xen msixtbl_read() on vector control DWORDs for entries 1..4.
     * Entry 0 stays bound via QEMU so msixtbl_entry->refcnt >= 1 remains live
     * while the paired PV stubdomain rapidly maps and unmaps entries 1..4.
     */
    while ( running == 1 )
    {
        sink ^= msix_tbl[v * 4 + 3];
        ap_reads[idx]++;
        if ( ++v >= 5 )
            v = 1;
    }

    (void)sink;
    for ( ;; )
        asm volatile ("hlt");
}

static void ap1_entry(void) { ap_worker(0); }
static void ap2_entry(void) { ap_worker(1); }
static void ap3_entry(void) { ap_worker(2); }
static uint8_t ap_stacks[3][PAGE_SIZE] __page_aligned_bss;

static bool start_ap(unsigned int vcpu_id, void (*entry)(void), uint8_t *stack)
{
    struct xen_vcpu_hvm_context ap = {
        .mode = VCPU_HVM_MODE_64B,
        .cpu_regs.x86_64 = {
            .rip  = _u(entry),
            .rsp  = _u(stack) + PAGE_SIZE,
            .cr0  = read_cr0(),
            .cr3  = read_cr3(),
            .cr4  = read_cr4(),
            .efer = rdmsr(MSR_EFER),
        },
    };
    if ( hypercall_vcpu_op(VCPUOP_initialise, vcpu_id, &ap) )
        return false;
    return hypercall_vcpu_op(VCPUOP_up, vcpu_id, NULL) == 0;
}

void test_main(void)
{
    int pt_dev = -1;

    if ( xenstore_init() )
        return xtf_error("xenstore_init failed\n");

    for ( uint8_t d = 0; d < 32; d++ )
    {
        if ( pci_cfg_read32(d, 0x00) == 0x10d38086U )
        {
            pt_dev = d;
            break;
        }
    }
    if ( pt_dev < 0 )
        return xtf_error("No e1000e found\n");

    uint8_t pos = (uint8_t)(pci_cfg_read32(pt_dev, 0x34) & 0xffU);
    uint8_t msix_cap = 0;
    while ( pos >= 0x40 && pos < 0xfc )
    {
        uint16_t hdr = pci_cfg_read16(pt_dev, pos);
        if ( (hdr & 0xffU) == 0x11U )
        {
            msix_cap = pos;
            break;
        }
        pos = (uint8_t)(hdr >> 8);
    }
    if ( !msix_cap )
        return xtf_error("No MSI-X cap\n");

    pci_cfg_write16(pt_dev, 0x04, 0x0000);
    pci_cfg_write32(pt_dev, 0x10, E1000_BAR0_ADDR);
    pci_cfg_write32(pt_dev, 0x1c, E1000_BAR3_ADDR);
    pci_cfg_write16(pt_dev, 0x04, 0x0006);

    uint32_t tbl_off = pci_cfg_read32(pt_dev, msix_cap + 4) & ~7U;
    msix_tbl = (volatile uint32_t *)((uintptr_t)(E1000_BAR3_ADDR + tbl_off));

    /* Unmask ONLY entry 0 so QEMU binds entry 0 (refcnt=1) and leaves 1..4 free. */
    msix_tbl[0] = 0xfee00000U;
    msix_tbl[1] = 0U;
    msix_tbl[2] = 0x50U;
    msix_tbl[3] = 0U;
    for ( unsigned int k = 1; k < 5; k++ )
        msix_tbl[k * 4 + 3] = 1U;

    uint16_t ctrl = pci_cfg_read16(pt_dev, msix_cap + 2);
    pci_cfg_write16(pt_dev, msix_cap + 2, (ctrl & ~0x4000U) | 0x8000U);

    unsigned int started = 0;
    if ( start_ap(1, ap1_entry, ap_stacks[0]) ) started++;
    if ( start_ap(2, ap2_entry, ap_stacks[1]) ) started++;
    if ( start_ap(3, ap3_entry, ap_stacks[2]) ) started++;

    running = 1;
    smp_wmb();
    printk("H3_HAMMER_READY pt_dev=00:%02x.0 gtable=0x%x aps=%u\n",
           pt_dev, E1000_BAR3_ADDR + tbl_off, started);

    for ( unsigned int i = 0; i < 1200; i++ )
    {
        const char *s = xenstore_read("data/stop");
        if ( s && s[0] == '1' )
            break;
        for ( volatile unsigned int spin = 0; spin < 5000000U; spin++ )
            asm volatile ("" ::: "memory");
    }

    running = 2;
    smp_wmb();
    unsigned long tot = ap_reads[0] + ap_reads[1] + ap_reads[2];
    printk("H3_HAMMER_DONE total_msixtbl_reads=%lu\n", tot);
    xtf_success("H3 hammer finished (%lu reads)\n", tot);
}
