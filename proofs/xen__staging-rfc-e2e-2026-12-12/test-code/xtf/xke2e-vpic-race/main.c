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
