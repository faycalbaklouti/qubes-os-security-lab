#include <xtf.h>

const char test_title[] = "audit-pass MSI-X descriptor RCU lifetime & mask/unmask concurrency test";

#define XHCI_BAR0_ADDR  0xf1080000U
#define E1000_BAR0_ADDR 0xf1080000U
#define E1000_BAR3_ADDR 0xf10c0000U
#define PHASE_A_ITERS   2500U
#define PHASE_B_ITERS   400U

static volatile unsigned int phase;
static volatile unsigned long ap_read_ops[3];
static volatile unsigned long ap_write_ops[3];
static volatile uint32_t *msix_tbl;
static unsigned int nr_vecs;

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
    unsigned int v = idx % nr_vecs;
    uint32_t sink = 0;

    while ( phase == 0 )
        rmb();

    /*
     * Phase 1: pure msixtbl_read() loop.
     * msixtbl_read() on PCI_MSIX_ENTRY_VECTOR_CTRL_OFFSET returns X86EMUL_OKAY
     * purely inside Xen (never exiting to QEMU), executing msixtbl_addr_to_desc()
     * concurrently with QEMU's PHYSDEVOP_unmap_pirq -> msi_free_irq() path.
     */
    while ( phase == 1 )
    {
        volatile uint32_t *vctrl = &msix_tbl[v * 4 + 3];
        sink ^= *vctrl;
        ap_read_ops[idx]++;
        if ( ++v >= nr_vecs )
            v = 0;
    }

    /*
     * Phase 2: mixed read + mask/unmask writes during teardown to exercise
     * msixtbl_write()'s msi_desc->irq read and desc->msi_desc check.
     */
    while ( phase == 2 )
    {
        volatile uint32_t *vctrl = &msix_tbl[v * 4 + 3];
        sink ^= *vctrl;
        ap_read_ops[idx]++;
        if ( idx == 0 )
        {
            *vctrl = (ap_write_ops[idx] & 1U);
            ap_write_ops[idx]++;
        }
        if ( ++v >= nr_vecs )
            v = 0;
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
    int rc = hypercall_vcpu_op(VCPUOP_initialise, vcpu_id, &ap);
    if ( rc ) { printk("VCPUOP_initialise(%u) failed: %d\n", vcpu_id, rc); return false; }
    rc = hypercall_vcpu_op(VCPUOP_up, vcpu_id, NULL);
    if ( rc ) { printk("VCPUOP_up(%u) failed: %d\n", vcpu_id, rc); return false; }
    return true;
}

void test_main(void)
{
    int pt_dev = -1;
    uint32_t found_id = 0;

    for ( uint8_t d = 0; d < 32; d++ )
    {
        uint32_t id = pci_cfg_read32(d, 0x00);
        if ( id == 0x01941033U )
        {
            pt_dev = d;
            found_id = id;
            break;
        }
        if ( id == 0x10d38086U && pt_dev < 0 )
        {
            pt_dev = d;
            found_id = id;
        }
    }
    if ( pt_dev < 0 )
        return xtf_error("No passed-through xHCI (1033:0194) or e1000e (8086:10d3) found\n");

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
        return xtf_error("No MSI-X capability found on 00:%02x.0\n", pt_dev);

    uint32_t tbl_reg = pci_cfg_read32(pt_dev, msix_cap + 4);
    uint8_t bir = tbl_reg & 7U;
    uint32_t tbl_off = tbl_reg & ~7U;
    uint32_t bar_addr = (bir == 3) ? E1000_BAR3_ADDR : XHCI_BAR0_ADDR;

    pci_cfg_write16(pt_dev, 0x04, 0x0000);
    if ( found_id == 0x10d38086U )
    {
        pci_cfg_write32(pt_dev, 0x10, E1000_BAR0_ADDR);
        pci_cfg_write32(pt_dev, 0x1c, E1000_BAR3_ADDR);
    }
    else
    {
        pci_cfg_write32(pt_dev, 0x10 + bir * 4, bar_addr);
        pci_cfg_write32(pt_dev, 0x14 + bir * 4, 0U);
    }
    pci_cfg_write16(pt_dev, 0x04, 0x0006);

    uint16_t ctrl = pci_cfg_read16(pt_dev, msix_cap + 2);
    nr_vecs = (ctrl & 0x07ffU) + 1U;
    msix_tbl = (volatile uint32_t *)((uintptr_t)(bar_addr + tbl_off));

    printk("Found dev 00:%02x.0 id=0x%08x msix_cap=0x%02x bir=%u bar=0x%x+0x%x entries=%u\n",
           pt_dev, found_id, msix_cap, bir, bar_addr, tbl_off, nr_vecs);

    for ( unsigned int k = 0; k < nr_vecs; k++ )
    {
        msix_tbl[k * 4 + 0] = 0xfee00000U;
        msix_tbl[k * 4 + 1] = 0U;
        msix_tbl[k * 4 + 2] = 0x50U + k;
        msix_tbl[k * 4 + 3] = 0U;
    }

    uint16_t ctrl_en  = (ctrl & ~0x4000U) | 0x8000U;
    uint16_t ctrl_dis = (ctrl & ~0xc000U);
    pci_cfg_write16(pt_dev, msix_cap + 2, ctrl_en);

    unsigned int started = 0;
    if ( start_ap(1, ap1_entry, ap_stacks[0]) ) started++;
    if ( start_ap(2, ap2_entry, ap_stacks[1]) ) started++;
    if ( start_ap(3, ap3_entry, ap_stacks[2]) ) started++;
    if ( !started )
        return xtf_error("Could not start any AP vCPUs\n");

    printk("MSI-X ctrl=0x%04x, started %u APs; Phase 1 pure-read race (%u toggles)...\n",
           pci_cfg_read16(pt_dev, msix_cap + 2), started, PHASE_A_ITERS);

    phase = 1;
    smp_wmb();

    for ( unsigned int i = 0; i < PHASE_A_ITERS; i++ )
    {
        pci_cfg_write16(pt_dev, msix_cap + 2, ctrl_dis);
        for ( unsigned int k = 0; k < nr_vecs; k++ )
        {
            msix_tbl[k * 4 + 0] = 0xfee00000U;
            msix_tbl[k * 4 + 2] = 0x50U + k;
            msix_tbl[k * 4 + 3] = 0U;
        }
        pci_cfg_write16(pt_dev, msix_cap + 2, ctrl_en);
    }

    unsigned long p1_reads = ap_read_ops[0] + ap_read_ops[1] + ap_read_ops[2];
    printk("Phase 1 done: %u toggles, %lu pure in-Xen msixtbl_read ops\n",
           PHASE_A_ITERS, p1_reads);

    phase = 2;
    smp_wmb();

    for ( unsigned int i = 0; i < PHASE_B_ITERS; i++ )
    {
        pci_cfg_write16(pt_dev, msix_cap + 2, ctrl_dis);
        for ( unsigned int k = 0; k < nr_vecs; k++ )
        {
            msix_tbl[k * 4 + 0] = 0xfee00000U;
            msix_tbl[k * 4 + 2] = 0x50U + k;
            msix_tbl[k * 4 + 3] = 0U;
        }
        pci_cfg_write16(pt_dev, msix_cap + 2, ctrl_en);
    }

    phase = 3;
    smp_wmb();
    pci_cfg_write16(pt_dev, msix_cap + 2, ctrl_dis);

    unsigned long tot_reads = ap_read_ops[0] + ap_read_ops[1] + ap_read_ops[2];
    unsigned long tot_writes = ap_write_ops[0] + ap_write_ops[1] + ap_write_ops[2];
    printk("Phase 2 done: %u toggles, total reads=%lu writes=%lu\n",
           PHASE_B_ITERS, tot_reads, tot_writes);
    xtf_success("Survived %u+%u MSI-X teardown cycles (%lu reads, %lu mask/unmask writes)\n",
                PHASE_A_ITERS, PHASE_B_ITERS, tot_reads, tot_writes);
}
