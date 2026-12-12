#include <xtf.h>

const char test_title[] = "EXP-U4-03 HPET level-triggered ISR race and regression test";

#define HPET_STATUS       0x020
#define HPET_TN_LEVEL     (1U << 1)
#define HPET_TN_ENABLE    (1U << 2)
#define HPET_IRQ0         20U
#define HPET_IRQ1         21U
#define HPET_IRQ2         22U
#define HPET_VEC          0x61U
#define RACE_ITERS        250000U

static volatile bool start_race;
static volatile bool stop_race;
static volatile uint32_t ap1_writes;
static volatile uint32_t ap2_writes;
static volatile uint32_t ap_clears;
static volatile uint32_t hpet_irqs;

extern void hpet_isr(void);
asm (
    ".pushsection .text\n"
    ".globl hpet_isr\n"
    "hpet_isr:\n"
    "  push %eax\n"
    "  incl hpet_irqs\n"
    "  movl $1, 0xfed00020\n"
    "  movl $0, 0xfee000b0\n"
    "  pop %eax\n"
    "  iret\n"
    ".popsection\n"
);

/* AP1: hammers HPET_Tn_CMP(0..2) = 0 continuously to race hpet_timer_fired() */
static void ap1_rearm_loop(void)
{
    while ( !start_race )
        rmb();

    while ( !stop_race )
    {
        hpet_write32(HPET_Tn_CMP(0), 0U);
        hpet_write32(HPET_Tn_CMP(1), 0U);
        hpet_write32(HPET_Tn_CMP(2), 0U);
        ap1_writes += 3;
    }

    for ( ;; )
        asm volatile ("hlt");
}

/* AP2: also re-arms timers 0..2 and clears HPET_STATUS after brief dwell so isr bits cycle rapidly */
static void ap2_clear_and_rearm(void)
{
    uint32_t dwell = 0;

    while ( !start_race )
        rmb();

    while ( !stop_race )
    {
        hpet_write32(HPET_Tn_CMP(0), 0U);
        hpet_write32(HPET_Tn_CMP(1), 0U);
        hpet_write32(HPET_Tn_CMP(2), 0U);
        ap2_writes += 3;

        if ( ++dwell >= 3U )
        {
            uint32_t st = hpet_read32(HPET_STATUS) & 7U;
            if ( st )
            {
                hpet_write32(HPET_STATUS, st);
                ap_clears++;
            }
            dwell = 0;
        }
    }

    for ( ;; )
        asm volatile ("hlt");
}

static bool start_ap(unsigned int vcpu_id, void (*entry)(void), uint8_t *stack)
{
    struct xen_vcpu_hvm_context ap = {
        .mode = VCPU_HVM_MODE_32B,
        .cpu_regs.x86_32 = {
            .eip = _u(entry),
            .esp = _u(stack) + PAGE_SIZE,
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
    int rc = hypercall_vcpu_op(VCPUOP_initialise, vcpu_id, &ap);
    if ( rc ) { xtf_error("VCPUOP_initialise(%u) failed: %d\n", vcpu_id, rc); return false; }
    rc = hypercall_vcpu_op(VCPUOP_up, vcpu_id, NULL);
    if ( rc ) { xtf_error("VCPUOP_up(%u) failed: %d\n", vcpu_id, rc); return false; }
    return true;
}

static bool check_normal_hpet_irq(const char *label)
{
    hpet_irqs = 0;
    hpet_write32(HPET_Tn_CFG(0), 0U);
    hpet_write32(HPET_Tn_CFG(1), 0U);
    hpet_write32(HPET_Tn_CFG(2), 0U);
    hypercall_yield();
    hpet_write32(HPET_STATUS, 7U);
    uint64_t rte_before = ioapic_read64(IOAPIC_REDIR_ENTRY(HPET_IRQ0));
    uint32_t st_before = hpet_read32(HPET_STATUS);
    printk("%s setup: st_before=0x%x rte_before=0x%lx\n", label, st_before, (unsigned long)rte_before);

    ioapic_write64(IOAPIC_REDIR_ENTRY(HPET_IRQ0), (uint64_t)(HPET_VEC | (1U << 15)));

    uint64_t cur = hpet_read_counter();
    hpet_write64(HPET_Tn_CMP(0), cur + 50000ULL);
    hpet_write32(HPET_Tn_CFG(0), HPET_TN_LEVEL | HPET_TN_ENABLE | (HPET_IRQ0 << 9));

    uint64_t t0 = hpet_read_counter();
    asm volatile ("sti");
    while ( hpet_irqs < 1 && (hpet_read_counter() - t0) < 50000000ULL )
        hypercall_yield();
    asm volatile ("cli");

    uint32_t st = hpet_read32(HPET_STATUS);
    uint64_t rte = ioapic_read64(IOAPIC_REDIR_ENTRY(HPET_IRQ0));
    printk("%s: hpet_irqs=%u HPET_STATUS=0x%x RTE20=0x%lx\n",
           label, hpet_irqs, st, (unsigned long)rte);
    return (hpet_irqs >= 1 && (st & 1U) == 0);
}

void test_main(void)
{
    static uint8_t ap1_stack[PAGE_SIZE] __page_aligned_bss;
    static uint8_t ap2_stack[PAGE_SIZE] __page_aligned_bss;

    int rc = apic_init(APIC_MODE_XAPIC);
    if ( rc ) return xtf_error("apic_init failed: %d\n", rc);
    if ( ioapic_init() ) return xtf_error("ioapic_init failed\n");
    if ( hpet_init() || hpet_nr_timers < 3 ) return xtf_error("hpet_init failed\n");

    pack_intr_gate(&idt[HPET_VEC], __KERN_CS, _u(&hpet_isr), 0, 0);

    hpet_write32(HPET_CFG, HPET_CFG_ENABLE);
    if ( !check_normal_hpet_irq("Pre-race normal HPET level IRQ") )
        return xtf_failure("Pre-race normal HPET level IRQ failed\n");

    /* Mask IOAPIC pins 20..22 so vpt.c:396 enters the masked-level callback path for all 3 timers */
    ioapic_write64(IOAPIC_REDIR_ENTRY(HPET_IRQ0), (uint64_t)(HPET_VEC | (1U << 15) | (1U << 16)));
    ioapic_write64(IOAPIC_REDIR_ENTRY(HPET_IRQ1), (uint64_t)((HPET_VEC + 1) | (1U << 15) | (1U << 16)));
    ioapic_write64(IOAPIC_REDIR_ENTRY(HPET_IRQ2), (uint64_t)((HPET_VEC + 2) | (1U << 15) | (1U << 16)));
    hpet_write32(HPET_STATUS, 7U);
    hpet_write64(HPET_Tn_CMP(0), 0ULL);
    hpet_write64(HPET_Tn_CMP(1), 0ULL);
    hpet_write64(HPET_Tn_CMP(2), 0ULL);
    hpet_write32(HPET_Tn_CFG(0), HPET_TN_LEVEL | HPET_TN_ENABLE | (HPET_IRQ0 << 9));
    hpet_write32(HPET_Tn_CFG(1), HPET_TN_LEVEL | HPET_TN_ENABLE | (HPET_IRQ1 << 9));
    hpet_write32(HPET_Tn_CFG(2), HPET_TN_LEVEL | HPET_TN_ENABLE | (HPET_IRQ2 << 9));

    if ( !start_ap(1, ap1_rearm_loop, ap1_stack) )
        return;
    if ( !start_ap(2, ap2_clear_and_rearm, ap2_stack) )
        return;

    start_race = true;
    smp_wmb();

    for ( unsigned int i = 0; i < RACE_ITERS; i++ )
    {
        uint32_t a, b, c, d;
        asm volatile ("cpuid" : "=a"(a), "=b"(b), "=c"(c), "=d"(d) : "a"(0));
        if ( (i & 131071U) == 131071U )
            printk("BSP progress i=%u ap1_writes=%u ap2_writes=%u ap_clears=%u\n",
                   i + 1, ap1_writes, ap2_writes, ap_clears);
    }

    stop_race = true;
    smp_wmb();
    for ( unsigned int w = 0; w < 2000; w++ )
        hypercall_yield();

    printk("Completed %u BSP race iterations (ap1_writes=%u, ap2_writes=%u, ap_clears=%u)\n",
           RACE_ITERS, ap1_writes, ap2_writes, ap_clears);

    if ( !check_normal_hpet_irq("Post-race normal HPET level IRQ") )
        return xtf_failure("Post-race normal HPET level IRQ failed\n");

    xtf_success("Success: survived %u HPET ISR race iterations and passed normal IRQ regression\n",
                RACE_ITERS);
}
