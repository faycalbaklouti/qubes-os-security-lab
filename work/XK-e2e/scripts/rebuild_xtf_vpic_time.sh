set -euo pipefail
LANE=/srv/qubes-lab/runs/completion-20261212/XK-e2e
XTF="$LANE/xtf"

# 1. Fix xke2e-vpic-race: unmask BSP LAPIC LINT0 ExtINT (0xfee00350 = 0x700) + SPIV (0xfee000f0 |= 0x100)
#    so vlapic_accept_pic_intr(v0) is true when firmware_override bypasses hvmloader!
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
    if ( rc )
    {
        xtf_error("VCPUOP_initialise(1) failed: %d\n", rc);
        return false;
    }
    rc = hypercall_vcpu_op(VCPUOP_up, 1, NULL);
    if ( rc )
    {
        xtf_error("VCPUOP_up(1) failed: %d\n", rc);
        return false;
    }
    return true;
}

static uint8_t pic_read_irr(uint16_t port)
{
    outb(0x0a, port);
    return inb(port);
}

static uint8_t pic_read_isr(uint16_t port)
{
    outb(0x0b, port);
    return inb(port);
}

void test_main(void)
{
    /* Enable LAPIC + unmask LINT0 ExtINT (Virtual Wire Mode, normally done by hvmloader)
     * so Xen's pt_irq_masked() / vlapic_accept_pic_intr() delivers ISA timers to vPIC! */
    volatile uint32_t *lapic_spiv = (volatile uint32_t *)0xfee000f0U;
    volatile uint32_t *lapic_lvt0 = (volatile uint32_t *)0xfee00350U;
    *lapic_spiv = 0x1ffU;
    *lapic_lvt0 = 0x00000700U; /* ExtINT, unmasked */

    /* 1. Init master & slave vPIC in cascade mode with ICW4 */
    outb(0x11, 0x20); outb(0x20, 0x21); outb(0x04, 0x21); outb(0x01, 0x21);
    outb(0x11, 0xa0); outb(0x28, 0xa1); outb(0x02, 0xa1); outb(0x01, 0xa1);

    outb(0xfe, 0x21); /* unmask IRQ0 on master */
    outb(0xff, 0xa1);

    /* 2. Program PIT ch0 mode 2 (~1 kHz, reload=1193) and wait via hypercall_sched_op(poll)/pause for IRQ0 */
    outb(0x34, 0x43);
    outb(1193 & 0xff, 0x40);
    outb((1193 >> 8) & 0xff, 0x40);

    unsigned int spin = 0;
    while ( !(pic_read_irr(0x20) & 0x01) )
    {
        hypercall_yield();
        if ( ++spin > 200000U )
            return xtf_error("Timeout waiting for PIT IRQ0 in master IRR (irr=0x%02x)\n",
                             pic_read_irr(0x20));
    }

    /* Poll-acknowledge IRQ0 so master ISR = 0x01 (IRQ0 stays in-service) */
    outb(0x0c, 0x20);
    uint8_t ack0 = inb(0x20);
    uint8_t isr0 = pic_read_isr(0x20);
    if ( ack0 != 0x80 || !(isr0 & 0x01) )
        return xtf_error("Unexpected PIT poll ack=0x%02x isr=0x%02x\n", ack0, isr0);

    /* 3. Assert lower-priority IRQ4 synchronously via QEMU COM1 16550 UART THRE (0x3f9 IER=0x02, 0x3fc MCR=0x08)!
     *    And ALSO enable RTC 8192 Hz on IRQ8 (cascade IRQ2) as backup so IRR always has a lower-priority bit set! */
    outb(0xe9, 0x21); /* IMR = 0xe9: bit 0 MASKED (1), bit 2 UNMASKED (0), bit 4 UNMASKED (0) */
    outb(0x00, 0x3f9);
    outb(0x0b, 0x3fc); /* OUT2 | DTR | RTS */
    outb(0x02, 0x3f9); /* IER_THRI -> asserts ISA IRQ4 immediately! */

    outb(0x0a, 0x70); outb(0x23, 0x71);
    outb(0x0b, 0x70); uint8_t rb = inb(0x71);
    outb(0x0b, 0x70); outb((rb & ~0x80) | 0x40, 0x71);
    outb(0x0c, 0x70); (void)inb(0x71);
    outb(0xfe, 0xa1);

    spin = 0;
    while ( !(pic_read_irr(0x20) & 0x14) )
    {
        outb(0x0c, 0x70); (void)inb(0x71);
        hypercall_yield();
        if ( ++spin > 200000U )
            return xtf_error("Timeout waiting for lower-prio IRQ2/IRQ4 in master IRR (irr=0x%02x)\n",
                             pic_read_irr(0x20));
    }

    printk("Precondition ready: master ISR=0x%02x IMR=0x%02x IRR=0x%02x slave IRR=0x%02x\n",
           pic_read_isr(0x20), inb(0x21), pic_read_irr(0x20), pic_read_irr(0xa0));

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
            if ( irq == 4 )
            {
                outb(0x64, 0x20); /* specific EOI master pin 4 */
                outb(0x00, 0x3f9);
                outb(0x02, 0x3f9); /* re-pulse UART THRE -> IRQ4 immediately */
            }
            else
            {
                outb(0x60, 0xa0);
                outb(0x60 | irq, 0x20);
                outb(0x0c, 0x70); (void)inb(0x71);
            }
        }
    }

    stop_race = true;
    smp_wmb();

    printk("Completed %u poll iterations (ap_loops=%u, clean_acks=%u)\n",
           RACE_ITERS, ap_loops, acks);
    xtf_success("Success: survived %u vPIC poll/SMM race iterations\n", RACE_ITERS);
}
EOF

# 2. Enhance xke2e-vcpu-time-race:
#    (A) Test wrong-address-space write when vCPU 0 registers VCPUOP_register_vcpu_time_memory_area for unscheduled remote vCPU 1,
#    (B) Test 50,000-iteration 2-vCPU phys_area map/unmap + XENMEM_decrease_reservation/populate_physmap race (catches debug heap poison BUG() + unlocked writes)!
cat << 'EOF' > "$XTF/tests/xke2e-vcpu-time-race/main.c"
#include <xtf.h>

const char test_title[] = "XK-e2e remote vCPU secondary system time registration race";

#define VCPUOP_register_vcpu_time_memory_area 13
#define VCPUOP_register_vcpu_time_phys_area   15

#define RACE_ITERS 40000U

struct xk_vcpu_time_area {
    uint64_t addr;
};

static uint8_t phys_page[PAGE_SIZE] __page_aligned_bss;
static uint8_t mem_page[PAGE_SIZE] __page_aligned_bss;
static uint8_t self_page[PAGE_SIZE] __page_aligned_bss;

static volatile bool start_race;
static volatile bool ap_done;
static volatile unsigned int unlocked_writes;
static volatile unsigned int ap_iters_done;

static void ap1_phys_map_unmap(void)
{
    unsigned long phys_gfn = virt_to_gfn(phys_page);
    uint64_t gpa = ((uint64_t)phys_gfn) << PAGE_SHIFT;
    struct xk_vcpu_time_area map_arg   = { .addr = gpa };
    struct xk_vcpu_time_area unmap_arg = { .addr = ~0ULL };
    volatile uint64_t *q = (volatile uint64_t *)phys_page;

    unsigned long ext = phys_gfn;
    struct xen_memory_reservation mem = {
        .extent_start = &ext,
        .nr_extents   = 1,
        .domid        = DOMID_SELF,
    };

    while ( !start_race )
        rmb();

    for ( unsigned int i = 0; i < RACE_ITERS; i++ )
    {
        long rc = hypercall_vcpu_op(VCPUOP_register_vcpu_time_phys_area, 1, &map_arg);
        if ( rc )
            break;

        /* Zero phys_page AFTER map_arg's initial populate. While AP1 is running (v == current),
         * ONLY an unlocked remote force_update_vcpu_system_time(v1) from vCPU 0 can write here! */
        q[0] = 0; q[1] = 0; q[2] = 0; q[3] = 0;
        smp_mb();

        rc = hypercall_vcpu_op(VCPUOP_register_vcpu_time_phys_area, 1, &unmap_arg);
        if ( rc )
            break;

        if ( (q[0] | q[1] | q[2] | q[3]) != 0 )
            unlocked_writes++;

        /* Every 8th iteration, also free phys_gfn back to Xen domheap & re-populate to exercise
         * free-page 0xc2 debug scrub verification against racing write_time_guest_area()! */
        if ( (i & 7) == 0 )
        {
            if ( hypercall_memory_op(XENMEM_decrease_reservation, &mem) == 1 )
                (void)hypercall_memory_op(XENMEM_populate_physmap, &mem);
        }

        ap_iters_done = i + 1;
    }

    ap_done = true;
    smp_wmb();
    for ( ;; )
        asm volatile ("hlt");
}

static bool start_ap1(void)
{
    static uint8_t ap_stack[PAGE_SIZE] __page_aligned_bss;
#ifdef __x86_64__
    struct xen_vcpu_hvm_context ap = {
        .mode = VCPU_HVM_MODE_64B,
        .cpu_regs.x86_64 = {
            .rip  = _u(&ap1_phys_map_unmap),
            .rsp  = _u(ap_stack) + PAGE_SIZE,
            .cr0  = read_cr0(),
            .cr3  = read_cr3(),
            .cr4  = read_cr4(),
            .efer = rdmsr(MSR_EFER),
        },
    };
#else
    struct xen_vcpu_hvm_context ap = {
        .mode = VCPU_HVM_MODE_32B,
        .cpu_regs.x86_32 = {
            .eip = _u(&ap1_phys_map_unmap),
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
#endif

    int rc = hypercall_vcpu_op(VCPUOP_initialise, 1, &ap);
    if ( rc )
    {
        xtf_error("VCPUOP_initialise(1) failed: %d\n", rc);
        return false;
    }
    rc = hypercall_vcpu_op(VCPUOP_up, 1, NULL);
    if ( rc )
    {
        xtf_error("VCPUOP_up(1) failed: %d\n", rc);
        return false;
    }
    return true;
}

void test_main(void)
{
    /* 1. Regression check: current-vCPU secondary time registration populates immediately */
    memset(self_page, 0, sizeof(self_page));
    struct xk_vcpu_time_area self_mem = { .addr = _u(self_page) };
    long rc = hypercall_vcpu_op(VCPUOP_register_vcpu_time_memory_area, 0, &self_mem);
    struct vcpu_time_info *ti = (struct vcpu_time_info *)self_page;
    if ( rc != 0 || ti->version == 0 || (ti->version & 1) || ti->tsc_to_system_mul == 0 )
        return xtf_failure("Fail: self VCPUOP_register_vcpu_time_memory_area rc=%ld ver=%u mul=%u\n",
                           rc, ti->version, ti->tsc_to_system_mul);

    printk("Self secondary time check OK: version=%u system_time=%llu\n",
           ti->version, (unsigned long long)ti->system_time);

    /* 2. Check remote registration for uninitialised vCPU 1: must NOT clobber current (vCPU 0)'s address space! */
    memset(mem_page, 0, sizeof(mem_page));
    struct xk_vcpu_time_area remote_mem = { .addr = _u(mem_page) };
    rc = hypercall_vcpu_op(VCPUOP_register_vcpu_time_memory_area, 1, &remote_mem);
    struct vcpu_time_info *rti = (struct vcpu_time_info *)mem_page;
    bool wrong_as_write = (rti->version != 0 || rti->system_time != 0);
    printk("Remote vCPU1 registration on vCPU0: rc=%ld wrong_addr_space_clobber=%d (ver=%u)\n",
           rc, wrong_as_write, rti->version);

    if ( !start_ap1() )
        return;

    unsigned long bsp_calls = 0;
    start_race = true;
    smp_wmb();

    while ( !ap_done )
    {
        (void)hypercall_vcpu_op(VCPUOP_register_vcpu_time_memory_area, 1, &remote_mem);
        bsp_calls++;
    }

    printk("Race finished: ap_iters=%u bsp_remote_calls=%lu unlocked_remote_writes=%u wrong_as_write=%d\n",
           ap_iters_done, bsp_calls, unlocked_writes, wrong_as_write);

    if ( wrong_as_write || unlocked_writes > 0 )
        return xtf_failure("Fail: remote vCPU time update bug triggered (wrong_as_write=%d, unlocked_remote_writes=%u)\n",
                           wrong_as_write, unlocked_writes);

    xtf_success("Success: 0 wrong-address-space writes and 0 unlocked remote writes across %u iterations\n",
                ap_iters_done);
}
EOF

make -C "$XTF" -j6 >/dev/null
rsync -az -e "ssh -i $LANE/sync_key -o StrictHostKeyChecking=no -o UserKnownHostsFile=/dev/null" \
  "$XTF/tests/xke2e-vpic-race" "$XTF/tests/xke2e-vcpu-time-race" \
  ubuntu@<host-ip>:/srv/qubes-lab/runs/completion-20261212/XK-e2e/xtf/tests/
echo "REBUILT AND SYNCED VPIC + VCPU-TIME XTF TESTS TO AWS3!"
