#include <xtf.h>

const char test_title[] = "XK-e2e2 remote vCPU time area update vs unmap (post-unmap write check)";

#define VCPUOP_register_vcpu_time_memory_area 13
#define VCPUOP_register_vcpu_time_phys_area   15

#define RACE_ITERS 200000U
#define NPAGES     8U

struct xk_vcpu_time_area {
    uint64_t addr;
};

static uint8_t phys_pages[NPAGES][PAGE_SIZE] __page_aligned_bss;
static uint8_t mem_page[PAGE_SIZE] __page_aligned_bss;

static volatile bool start_race;
static volatile bool ap_done;
static volatile unsigned int post_unmap_writes;
static volatile unsigned int ap_iters_done;
static volatile int ap_rc;

static bool page_dirty(volatile uint64_t *q)
{
    return (q[0] | q[1] | q[2] | q[3]) != 0;
}

static void page_zero(volatile uint64_t *q)
{
    q[0] = 0; q[1] = 0; q[2] = 0; q[3] = 0;
}

/*
 * vCPU1 maps its own secondary time area on page i % NPAGES, unmaps it and
 * zeroes it.  The page is not mapped again until NPAGES - 1 iterations later,
 * so any data found in it before it is mapped again was written by Xen after
 * the unmap hypercall had returned, i.e. after its page references were
 * dropped.
 */
static void ap1_phys_map_unmap(void)
{
    struct xk_vcpu_time_area unmap_arg = { .addr = ~0ULL };

    while ( !start_race )
        rmb();

    for ( unsigned int i = 0; i < RACE_ITERS; i++ )
    {
        volatile uint64_t *q = (volatile uint64_t *)phys_pages[i % NPAGES];
        struct xk_vcpu_time_area map_arg = {
            .addr = ((uint64_t)virt_to_gfn(phys_pages[i % NPAGES])) << PAGE_SHIFT,
        };
        long rc;

        smp_mb();
        if ( page_dirty(q) )
            post_unmap_writes++;

        rc = hypercall_vcpu_op(VCPUOP_register_vcpu_time_phys_area, 1, &map_arg);
        if ( rc ) { ap_rc = rc; break; }

        rc = hypercall_vcpu_op(VCPUOP_register_vcpu_time_phys_area, 1, &unmap_arg);
        if ( rc ) { ap_rc = rc; break; }

        page_zero(q);
        smp_mb();
        ap_iters_done = i + 1;
    }

    /* Final sweep: give late writers a moment, then check every page. */
    for ( unsigned int k = 0; k < 1000000; k++ )
        asm volatile ("pause");
    for ( unsigned int p = 0; p < NPAGES; p++ )
        if ( page_dirty((volatile uint64_t *)phys_pages[p]) )
            post_unmap_writes++;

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
    struct xk_vcpu_time_area remote_mem = { .addr = _u(mem_page) };
    unsigned long bsp_calls = 0;

    if ( !start_ap1() )
        return;

    start_race = true;
    smp_wmb();

    /* vCPU0 keeps registering the handle based area for vCPU1. */
    while ( !ap_done )
    {
        (void)hypercall_vcpu_op(VCPUOP_register_vcpu_time_memory_area, 1, &remote_mem);
        bsp_calls++;
    }

    printk("Race finished: ap_iters=%u ap_rc=%d bsp_remote_calls=%lu post_unmap_writes=%u\n",
           ap_iters_done, ap_rc, bsp_calls, post_unmap_writes);

    if ( ap_rc )
        return xtf_error("Error: vCPU1 hypercall failed: %d\n", ap_rc);

    if ( post_unmap_writes )
        return xtf_failure("Fail: %u writes into unmapped secondary time areas\n",
                           post_unmap_writes);

    xtf_success("Success: 0 post-unmap writes across %u map/unmap iterations\n",
                ap_iters_done);
}
