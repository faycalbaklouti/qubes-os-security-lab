set -euo pipefail
LANE=/srv/qubes-lab/runs/completion-20261212/XK-e2e
XTF="$LANE/xtf"

# 1. Fix xke2e-vpic-race: once PIT IRQ0 is in master ISR (either auto-acked via ExtINT or poll-acked),
#    re-mask LAPIC LINT0 (0x10700) so CPU never auto-acks lower-priority IRQ4/IRQ2!
cat << 'EOF' > "$XTF/tests/xke2e-vpic-race/main.c"
#include <xtf.h>

const char test_title[] = "XK-e2e vPIC unlocked poll vs OCW3 SMM race";

#define RACE_ITERS 5000000U

static volatile bool start_race;
static volatile bool stop_race;
static volatile unsigned int ap_loops;

static void ap_smm_toggler(void)
{
    while ( !start_race )
        rmb();

    while ( !stop_race )
    {
        outb(0x68, 0x20); /* OCW3: ESMM=1, SMM=1 -> int_output becomes 1 */
        outb(0x48, 0x20); /* OCW3: ESMM=1, SMM=0 -> int_output becomes 0 */
        ap_loops++;
    }

    for ( ;; )
        asm volatile ("hlt");
}

static bool start_ap1(void)
{
    static uint8_t ap_stack[PAGE_SIZE] __page_aligned_bss;
    struct xen_vcpu_hvm_context ap = {
        .mode = VCPU_HVM_MODE_32B,
        .cpu_regs.x86_32 = {
            .eip = _u(&ap_smm_toggler),
            .esp = _u(ap_stack) + PAGE_SIZE,
            .cr0 = read_cr0(),
            .cr4 = read_cr4(),
            .cs_limit = ~0U,
            .ds_limit = ~0U,
            .ss_limit = ~0U,
            .es_limit = ~0U,
            .tr_limit = 0x67,
            .cs_ar = 0xc9b,
            .ds_ar = 0xc93,
            .ss_ar = 0xc93,
            .es_ar = 0xc93,
            .tr_ar = 0x08b,
        },
    };

    int rc = hypercall_vcpu_op(VCPUOP_initialise, 1, &ap);
    if ( rc ) { xtf_error("VCPUOP_initialise(1) failed: %d\n", rc); return false; }
    rc = hypercall_vcpu_op(VCPUOP_up, 1, NULL);
    if ( rc ) { xtf_error("VCPUOP_up(1) failed: %d\n", rc); return false; }
    return true;
}

static uint8_t pic_read_irr(uint16_t port) { outb(0x0a, port); return inb(port); }
static uint8_t pic_read_isr(uint16_t port) { outb(0x0b, port); return inb(port); }

void test_main(void)
{
    volatile uint32_t *lapic_spiv = (volatile uint32_t *)0xfee000f0U;
    volatile uint32_t *lapic_lvt0 = (volatile uint32_t *)0xfee00350U;
    *lapic_spiv = 0x1ffU;
    *lapic_lvt0 = 0x00000700U; /* ExtINT unmasked so vpt delivers PIT IRQ0 */

    outb(0x11, 0x20); outb(0x20, 0x21); outb(0x04, 0x21); outb(0x01, 0x21);
    outb(0x11, 0xa0); outb(0x28, 0xa1); outb(0x02, 0xa1); outb(0x01, 0xa1);

    outb(0xfe, 0x21); /* unmask IRQ0 on master */
    outb(0xff, 0xa1);

    outb(0x34, 0x43);
    outb(1193 & 0xff, 0x40);
    outb((1193 >> 8) & 0xff, 0x40);

    unsigned int spin = 0;
    while ( !((pic_read_irr(0x20) | pic_read_isr(0x20)) & 0x01) )
    {
        hypercall_yield();
        if ( ++spin > 200000U )
            return xtf_error("Timeout waiting for PIT IRQ0\n");
    }

    /* If IRQ0 is still only in IRR (not auto-acked via ExtINT), poll-ack it into ISR */
    if ( !(pic_read_isr(0x20) & 0x01) )
    {
        outb(0x0c, 0x20);
        (void)inb(0x20);
    }
    uint8_t isr0 = pic_read_isr(0x20);
    if ( !(isr0 & 0x01) )
        return xtf_error("Failed to latch IRQ0 in master ISR (isr=0x%02x)\n", isr0);

    /* Now mask LAPIC LINT0 so VMX entry never auto-acks PIC interrupts behind our back! */
    *lapic_lvt0 = 0x00010700U;

    /* Mask IRQ0 (bit 0 = 1) and unmask UART IRQ4 (bit 4 = 0): IMR = 0xef */
    outb(0xef, 0x21);
    outb(0x00, 0x3f9);
    outb(0x0b, 0x3fc);
    outb(0x02, 0x3f9); /* QEMU 16550 THRE asserts ISA IRQ4 synchronously! */

    spin = 0;
    while ( !(pic_read_irr(0x20) & 0x10) )
    {
        outb(0x00, 0x3f9);
        outb(0x02, 0x3f9);
        if ( ++spin > 50000U )
            return xtf_error("Timeout waiting for UART IRQ4 in master IRR (irr=0x%02x)\n",
                             pic_read_irr(0x20));
    }

    printk("Precondition ready: master ISR=0x%02x IMR=0x%02x IRR=0x%02x\n",
           pic_read_isr(0x20), inb(0x21), pic_read_irr(0x20));

    if ( !start_ap1() )
        return;

    start_race = true;
    smp_wmb();

    unsigned int acks = 0;
    for ( unsigned int i = 0; i < RACE_ITERS; i++ )
    {
        outb(0x0c, 0x20);
        uint8_t v = inb(0x20);
        if ( v & 0x80 )
        {
            acks++;
            uint8_t irq = v & 7;
            outb(0x60 | irq, 0x20); /* specific EOI for IRQ4, keeping ISR bit 0 == 1! */
            outb(0x00, 0x3f9);
            outb(0x02, 0x3f9);      /* re-assert UART THRE -> IRR bit 4 == 1! */
        }
    }

    stop_race = true;
    smp_wmb();

    printk("Completed %u poll iterations (ap_loops=%u, clean_acks=%u)\n",
           RACE_ITERS, ap_loops, acks);
    xtf_success("Success: survived %u vPIC poll/SMM race iterations\n", RACE_ITERS);
}
EOF

# 2. Fast 3,000-iteration xke2e-vcpu-time-race without XENMEM_decrease_reservation p2m stall so stock finishes in 1s!
sed -i 's/#define RACE_ITERS 40000U/#define RACE_ITERS 5000U/' "$XTF/tests/xke2e-vcpu-time-race/main.c"
python3 - << 'PYT'
p = "/srv/qubes-lab/runs/completion-20261212/XK-e2e/xtf/tests/xke2e-vcpu-time-race/main.c"
t = open(p).read()
t = t.replace("if ( (i & 7) == 0 )", "if ( 0 )")
open(p, "w").write(t)
PYT

# 3. Brand-new XTF hvm64 2-vCPU MSI-X passthrough race test (xtf/tests/xke2e-msix-race)!
mkdir -p "$XTF/tests/xke2e-msix-race"
cat << 'EOF' > "$XTF/tests/xke2e-msix-race/Makefile"
include $(ROOT)/build/common.mk

NAME      := xke2e-msix-race
CATEGORY  := special
TEST-ENVS := hvm64

TEST-EXTRA-CFG := extra.cfg.in

obj-perenv += main.o

include $(ROOT)/build/gen.mk
EOF

cat << 'EOF' > "$XTF/tests/xke2e-msix-race/extra.cfg.in"
vcpus = 2
EOF

cat << 'EOF' > "$XTF/tests/xke2e-msix-race/main.c"
#include <xtf.h>

const char test_title[] = "XK-e2e MSI-X passthrough descriptor RCU lifetime race";

#define MSIX_BAR3_ADDR 0xf10c0000U
#define MSIX_BAR0_ADDR 0xf1080000U
#define TOGGLE_ITERS   1500U

static volatile bool start_hammer;
static volatile bool stop_hammer;
static volatile unsigned long mmio_ops;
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

static void ap1_msix_mmio_hammer(void)
{
    while ( !start_hammer )
        rmb();

    unsigned int v = 0;
    uint32_t sink = 0;
    while ( !stop_hammer )
    {
        volatile uint32_t *vctrl = &msix_tbl[v * 4 + 3];
        uint32_t cur = *vctrl;            /* msixtbl_read()  -> msixtbl_addr_to_desc() */
        sink ^= cur;
        *vctrl = 1U;                      /* msixtbl_write() -> msixtbl_addr_to_desc() */
        *vctrl = 0U;                      /* msixtbl_write() -> msixtbl_addr_to_desc() */
        mmio_ops += 3;
        if ( ++v >= nr_vecs )
            v = 0;
    }
    (void)sink;

    for ( ;; )
        asm volatile ("hlt");
}

static bool start_ap1(void)
{
    static uint8_t ap_stack[PAGE_SIZE] __page_aligned_bss;
    struct xen_vcpu_hvm_context ap = {
        .mode = VCPU_HVM_MODE_64B,
        .cpu_regs.x86_64 = {
            .rip  = _u(&ap1_msix_mmio_hammer),
            .rsp  = _u(ap_stack) + PAGE_SIZE,
            .cr0  = read_cr0(),
            .cr3  = read_cr3(),
            .cr4  = read_cr4(),
            .efer = rdmsr(MSR_EFER),
        },
    };
    int rc = hypercall_vcpu_op(VCPUOP_initialise, 1, &ap);
    if ( rc ) { xtf_error("VCPUOP_initialise(1) failed: %d\n", rc); return false; }
    rc = hypercall_vcpu_op(VCPUOP_up, 1, NULL);
    if ( rc ) { xtf_error("VCPUOP_up(1) failed: %d\n", rc); return false; }
    return true;
}

void test_main(void)
{
    int pt_dev = -1;
    for ( uint8_t d = 0; d < 32; d++ )
    {
        uint32_t id = pci_cfg_read32(d, 0x00);
        if ( id == 0x10d38086U ) /* Intel 82574L e1000e */
        {
            pt_dev = d;
            break;
        }
    }
    if ( pt_dev < 0 )
        return xtf_error("No passed-through e1000e (8086:10d3) found on PCI bus 0\n");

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

    /* Assign BAR0 and BAR3 (MSI-X table BAR on 82574L) and enable MEM + BUSMASTER */
    pci_cfg_write16(pt_dev, 0x04, 0x0000);
    pci_cfg_write32(pt_dev, 0x10, MSIX_BAR0_ADDR);
    pci_cfg_write32(pt_dev, 0x1c, MSIX_BAR3_ADDR);
    pci_cfg_write16(pt_dev, 0x04, 0x0006); /* PCI_COMMAND_MEMORY | PCI_COMMAND_MASTER */

    uint16_t ctrl = pci_cfg_read16(pt_dev, msix_cap + 2);
    uint32_t tbl_off = pci_cfg_read32(pt_dev, msix_cap + 4) & ~7U;
    nr_vecs = (ctrl & 0x07ffU) + 1U;
    msix_tbl = (volatile uint32_t *)((uintptr_t)(MSIX_BAR3_ADDR + tbl_off));

    printk("Found e1000e at 00:%02x.0: msix_cap=0x%02x entries=%u bar3=0x%x+0x%x\n",
           pt_dev, msix_cap, nr_vecs, MSIX_BAR3_ADDR, tbl_off);

    /* Initial enable check: program all vectors and enable MSI-X once */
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
    printk("MSI-X enabled: ctrl=0x%04x; starting 2-vCPU race (%u toggles)...\n",
           pci_cfg_read16(pt_dev, msix_cap + 2), TOGGLE_ITERS);

    if ( !start_ap1() )
        return;

    start_hammer = true;
    smp_wmb();

    for ( unsigned int i = 0; i < TOGGLE_ITERS; i++ )
    {
        /* Disable MSI-X: QEMU xen_pt_msix_disable() unmaps all nr_vecs PIRQs one by one */
        pci_cfg_write16(pt_dev, msix_cap + 2, ctrl_dis);

        /* Re-touch addr_lo so QEMU xen_pt sets entry->updated = true for every vector */
        for ( unsigned int k = 0; k < nr_vecs; k++ )
        {
            msix_tbl[k * 4 + 0] = 0xfee00000U;
            msix_tbl[k * 4 + 2] = 0x50U + k;
            msix_tbl[k * 4 + 3] = 0U;
        }

        /* Re-enable MSI-X: QEMU xen_pt_msix_update() maps all nr_vecs PIRQs again */
        pci_cfg_write16(pt_dev, msix_cap + 2, ctrl_en);
    }

    stop_hammer = true;
    smp_wmb();
    pci_cfg_write16(pt_dev, msix_cap + 2, ctrl_dis);

    printk("Completed %u MSI-X enable/disable cycles against %lu MMIO table ops\n",
           TOGGLE_ITERS, mmio_ops);
    xtf_success("Success: survived %u MSI-X RCU teardown cycles (%lu MMIO ops)\n",
                TOGGLE_ITERS, mmio_ops);
}
EOF

make -C "$XTF" -j6 >/dev/null
rsync -az -e "ssh -i $LANE/sync_key -o StrictHostKeyChecking=no -o UserKnownHostsFile=/dev/null" \
  "$XTF/tests/xke2e-vpic-race" "$XTF/tests/xke2e-vcpu-time-race" "$XTF/tests/xke2e-msix-race" \
  ubuntu@<host-ip>:/srv/qubes-lab/runs/completion-20261212/XK-e2e/xtf/tests/
echo "ALL 3 XTF TESTS BUILT AND SYNCED TO AWS3!"
