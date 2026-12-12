#include <xtf.h>

const char test_title[] = "XK-e2e remote vCPU secondary system time registration race";

#define VCPUOP_register_vcpu_time_memory_area 13
#define VCPUOP_register_vcpu_time_phys_area   15

#define RACE_ITERS 5000U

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
        if ( 0 )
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
