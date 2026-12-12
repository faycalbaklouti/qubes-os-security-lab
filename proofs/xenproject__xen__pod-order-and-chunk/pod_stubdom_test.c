#include <xtf.h>

const char test_title[] = "EXP-U4-04 non-control target-domain PoD populate_physmap test";

#define XENMEMF_populate_on_demand (1U << 16)

struct my_mem_reservation {
    uint64_t extent_start;
    uint64_t nr_extents;
    uint32_t extent_order;
    uint32_t mem_flags;
    uint16_t domid;
};

static uint64_t read_tsc_u64(void)
{
    uint32_t lo, hi;
    asm volatile ("rdtsc" : "=a" (lo), "=d" (hi));
    return ((uint64_t)hi << 32) | lo;
}

static unsigned int parse_domid(const char *s)
{
    unsigned int v = 0;
    while ( *s && (*s < '0' || *s > '9') )
        s++;
    while ( *s >= '0' && *s <= '9' )
    {
        v = v * 10 + (unsigned int)(*s - '0');
        s++;
    }
    return v;
}

static void run_case(const char *name, uint16_t domid, uint64_t gfn, uint32_t order)
{
    uint64_t extent = gfn;
    struct my_mem_reservation res = {
        .extent_start = (uint64_t)(uintptr_t)&extent,
        .nr_extents   = 1,
        .extent_order = order,
        .mem_flags    = XENMEMF_populate_on_demand,
        .domid        = domid,
    };
    uint64_t t0 = read_tsc_u64();
    long rc = hypercall_memory_op(XENMEM_populate_physmap, &res);
    uint64_t dt = read_tsc_u64() - t0;
    printk("CASE %-28s domid=%u gfn=0x%lx order=%u -> rc=%ld tsc_delta=%lu\n",
           name, domid, (unsigned long)gfn, order, rc, (unsigned long)dt);
}

void test_main(void)
{
    unsigned int domid = parse_domid((const char *)pv_start_info->cmd_line);
    if ( !domid )
        return xtf_error("No target domid passed on cmdline: '%s'\n", pv_start_info->cmd_line);

    printk("Stubdom running against target domid=%u (cmdline='%s')\n",
           domid, pv_start_info->cmd_line);

    /* Case 1: unaligned order=18 (1 GiB, odd GFN -> 262,144 4K PoD calls on stock) */
    run_case("order18_odd_gfn", (uint16_t)domid, 0x100001UL, 18);

    /* Case 2: aligned order=18 on now-shattered 4K PoD range (262,144 inner loops on stock) */
    run_case("order18_shattered_aligned", (uint16_t)domid, 0x100000UL, 18);

    /* Case 3: repeat order=18 on odd GFN (zero new EPT allocations, pure loop latency) */
    run_case("order18_odd_gfn_repeat", (uint16_t)domid, 0x100001UL, 18);

    /* Case 4: valid max_order(domU)=9 (2 MiB) */
    run_case("order9_aligned_valid", (uint16_t)domid, 0x300000UL, 9);

    xtf_success("Success: stubdom PoD probe completed\n");
}
