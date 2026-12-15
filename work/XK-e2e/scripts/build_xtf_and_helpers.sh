set -euo pipefail
LANE=/srv/qubes-lab/runs/completion-20261212/XK-e2e
XTF="$LANE/xtf"

# --- XTF Test 1: xke2e-gnttab-eperm ---
mkdir -p "$XTF/tests/xke2e-gnttab-eperm"
cat << 'EOF' > "$XTF/tests/xke2e-gnttab-eperm/Makefile"
include $(ROOT)/build/common.mk

NAME      := xke2e-gnttab-eperm
CATEGORY  := special
TEST-ENVS := hvm64

obj-perenv += main.o

include $(ROOT)/build/gen.mk
EOF

cat << 'EOF' > "$XTF/tests/xke2e-gnttab-eperm/main.c"
#include <xtf.h>

const char test_title[] = "XK-e2e gnttab -EPERM on p2m_mmio_direct GFN";

#define GNTTABOP_copy 5

struct xk_gnttab_copy {
    struct {
        union {
            grant_ref_t ref;
            uint64_t    gmfn;
        } u;
        domid_t  domid;
        uint16_t offset;
    } source, dest;
    uint16_t len;
    uint16_t flags;
    int16_t  status;
};

static uint8_t src_page[PAGE_SIZE] __page_aligned_bss;
static uint8_t dst_page[PAGE_SIZE] __page_aligned_bss;

void test_main(void)
{
    static const char msg[] = "XKE2E-GNTTAB-RAM-COPY-OK";
    memcpy(src_page, msg, sizeof(msg));
    memset(dst_page, 0, sizeof(dst_page));

    /* 1. Normal-use regression check: RAM-to-RAM GNTTABOP_copy by GFN */
    struct xk_gnttab_copy ok_op = {
        .source = { .u.gmfn = virt_to_gfn(src_page), .domid = DOMID_SELF, .offset = 0 },
        .dest   = { .u.gmfn = virt_to_gfn(dst_page), .domid = DOMID_SELF, .offset = 0 },
        .len    = sizeof(msg),
        .flags  = 0,
        .status = -1,
    };
    long rc = hypercall_grant_table_op(GNTTABOP_copy, &ok_op, 1);
    if ( rc != 0 || ok_op.status != GNTST_okay || memcmp(src_page, dst_page, sizeof(msg)) != 0 )
        return xtf_failure("Fail: RAM GNTTABOP_copy rc=%ld status=%d\n", rc, ok_op.status);

    printk("Regression check passed: RAM->RAM GNTTABOP_copy status=%d ('%s')\n",
           ok_op.status, (const char *)dst_page);

    /* 2. Trigger: source GFN 0xfee00 (VMX APIC-access p2m_mmio_direct page) */
    struct xk_gnttab_copy mmio_op = {
        .source = { .u.gmfn = 0xfee00ULL, .domid = DOMID_SELF, .offset = 0 },
        .dest   = { .u.gmfn = virt_to_gfn(dst_page), .domid = DOMID_SELF, .offset = 0 },
        .len    = 16,
        .flags  = 0,
        .status = 0,
    };
    printk("Issuing GNTTABOP_copy from p2m_mmio_direct GFN 0xfee00...\n");
    rc = hypercall_grant_table_op(GNTTABOP_copy, &mmio_op, 1);
    printk("GNTTABOP_copy(0xfee00) returned rc=%ld status=%d (expected GNTST_bad_page=%d)\n",
           rc, mmio_op.status, GNTST_bad_page);

    if ( rc != 0 || mmio_op.status != GNTST_bad_page )
        return xtf_failure("Fail: unexpected rc=%ld status=%d\n", rc, mmio_op.status);

    xtf_success("Success: GNTTABOP_copy(0xfee00) returned GNTST_bad_page without debug ASSERT\n");
}
EOF

# --- XTF Test 2: xke2e-vpic-race ---
mkdir -p "$XTF/tests/xke2e-vpic-race"
cat << 'EOF' > "$XTF/tests/xke2e-vpic-race/Makefile"
include $(ROOT)/build/common.mk

NAME      := xke2e-vpic-race
CATEGORY  := special
TEST-ENVS := hvm32

TEST-EXTRA-CFG := extra.cfg.in

obj-perenv += main.o

include $(ROOT)/build/gen.mk
EOF

cat << 'EOF' > "$XTF/tests/xke2e-vpic-race/extra.cfg.in"
vcpus = 2
EOF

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
        /* Toggle Special Mask Mode on master vPIC under vpic_lock */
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

static void rtc_clear_regc(void)
{
    outb(0x0c, 0x70);
    (void)inb(0x71);
}

void test_main(void)
{
    /* 1. Re-init master and slave vPIC in cascade mode with ICW4 */
    outb(0x11, 0x20); outb(0x20, 0x21); outb(0x04, 0x21); outb(0x01, 0x21);
    outb(0x11, 0xa0); outb(0x28, 0xa1); outb(0x02, 0xa1); outb(0x01, 0xa1);

    /* Unmask only IRQ0 on master; mask everything on slave */
    outb(0xfe, 0x21);
    outb(0xff, 0xa1);

    /* 2. Program PIT ch0 mode 2 small reload so IRQ0 fires into master IRR */
    outb(0x34, 0x43);
    outb(20, 0x40);
    outb(0, 0x40);

    unsigned int spin = 0;
    while ( !(pic_read_irr(0x20) & 0x01) )
    {
        if ( ++spin > 10000000U )
            return xtf_error("Timeout waiting for PIT IRQ0 in master IRR\n");
    }

    /* Poll-acknowledge IRQ0 so master ISR = 0x01 (IRQ0 stays in-service) */
    outb(0x0c, 0x20);
    uint8_t ack0 = inb(0x20);
    uint8_t isr0 = pic_read_isr(0x20);
    if ( ack0 != 0x80 || !(isr0 & 0x01) )
        return xtf_error("Unexpected PIT poll ack=0x%02x isr=0x%02x\n", ack0, isr0);

    /* 3. Mask IRQ0 (bit 0 = 1) and unmask cascade IRQ2 (bit 2 = 0): IMR = 0xfb */
    outb(0xfb, 0x21);

    /* 4. Enable RTC 8192 Hz periodic interrupt (IRQ8 -> slave pin 0 -> master pin 2) */
    outb(0x0a, 0x70);
    outb(0x23, 0x71); /* 8192 Hz */
    outb(0x0b, 0x70);
    uint8_t regb = inb(0x71);
    outb(0x0b, 0x70);
    outb((regb & ~0x80) | 0x40, 0x71); /* PIE=1, SET=0 */
    rtc_clear_regc();

    /* Unmask slave pin 0 (IRQ8) so slave int_output asserts master IRR bit 2 */
    outb(0xfe, 0xa1);

    spin = 0;
    while ( !(pic_read_irr(0x20) & 0x04) )
    {
        rtc_clear_regc();
        if ( ++spin > 10000000U )
            return xtf_error("Timeout waiting for RTC/cascade IRQ2 in master IRR\n");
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
            /* Clean SMM=1 acked IRQ8 via master pin 2: EOI slave0 + master2, re-arm RTC */
            outb(0x60, 0xa0);
            outb(0x62, 0x20);
            rtc_clear_regc();
        }
    }

    stop_race = true;
    smp_wmb();

    printk("Completed %u poll iterations (ap_loops=%u, clean_acks=%u)\n",
           RACE_ITERS, ap_loops, acks);
    xtf_success("Success: survived %u vPIC poll/SMM race iterations\n", RACE_ITERS);
}
EOF

# --- XTF Test 3: xke2e-vcpu-time-race ---
mkdir -p "$XTF/tests/xke2e-vcpu-time-race"
cat << 'EOF' > "$XTF/tests/xke2e-vcpu-time-race/Makefile"
include $(ROOT)/build/common.mk

NAME      := xke2e-vcpu-time-race
CATEGORY  := special
TEST-ENVS := hvm32 hvm64

TEST-EXTRA-CFG := extra.cfg.in

obj-perenv += main.o

include $(ROOT)/build/gen.mk
EOF

cat << 'EOF' > "$XTF/tests/xke2e-vcpu-time-race/extra.cfg.in"
vcpus = 2
EOF

cat << 'EOF' > "$XTF/tests/xke2e-vcpu-time-race/main.c"
#include <xtf.h>

const char test_title[] = "XK-e2e remote vCPU secondary system time registration race";

#define VCPUOP_register_vcpu_time_memory_area 13
#define VCPUOP_register_vcpu_time_phys_area   15

#define RACE_ITERS 250000U

struct xk_vcpu_time_area {
    uint64_t addr;
};

static uint8_t phys_page[PAGE_SIZE] __page_aligned_bss;
static uint8_t mem_page[PAGE_SIZE] __page_aligned_bss;
static uint8_t self_page[PAGE_SIZE] __page_aligned_bss;

static volatile bool start_race;
static volatile bool ap_done;
static volatile unsigned int stale_writes;
static volatile unsigned int ap_iters_done;

static void ap1_phys_map_unmap(void)
{
    uint64_t gpa = (_u(phys_page)); /* XTF identity-maps low RAM */
    struct xk_vcpu_time_area map_arg   = { .addr = gpa };
    struct xk_vcpu_time_area unmap_arg = { .addr = ~0ULL };
    volatile uint64_t *q = (volatile uint64_t *)phys_page;

    while ( !start_race )
        rmb();

    for ( unsigned int i = 0; i < RACE_ITERS; i++ )
    {
        long rc = hypercall_vcpu_op(VCPUOP_register_vcpu_time_phys_area, 1, &map_arg);
        if ( rc )
            break;

        rc = hypercall_vcpu_op(VCPUOP_register_vcpu_time_phys_area, 1, &unmap_arg);
        if ( rc )
            break;

        /* Area is now unmapped and page + writable type refs are dropped! Zero it. */
        q[0] = 0;
        q[1] = 0;
        q[2] = 0;
        q[3] = 0;
        smp_mb();

        for ( unsigned int spin = 0; spin < 48; spin++ )
            asm volatile ("lfence");

        if ( (q[0] | q[1] | q[2] | q[3]) != 0 )
            stale_writes++;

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

    if ( !start_ap1() )
        return;

    struct xk_vcpu_time_area remote_mem = { .addr = _u(mem_page) };
    unsigned long bsp_calls = 0;

    start_race = true;
    smp_wmb();

    while ( !ap_done )
    {
        (void)hypercall_vcpu_op(VCPUOP_register_vcpu_time_memory_area, 1, &remote_mem);
        bsp_calls++;
    }

    printk("Race finished: ap_iters=%u bsp_remote_calls=%lu post_unmap_stale_writes=%u\n",
           ap_iters_done, bsp_calls, stale_writes);

    if ( stale_writes > 0 )
        return xtf_failure("Fail: detected %u post-unmap hypervisor writes to freed time_guest_area\n",
                           stale_writes);

    xtf_success("Success: 0 faults and 0 post-unmap writes across %u map/unmap iterations\n",
                ap_iters_done);
}
EOF

# Register our 3 tests in XTF build if needed (XTF discovers tests/*/* viawildcard or all-tests)
grep -n "tests" "$XTF/Makefile" || true
make -C "$XTF/tests/xke2e-gnttab-eperm" -j4
make -C "$XTF/tests/xke2e-vpic-race" -j4
make -C "$XTF/tests/xke2e-vcpu-time-race" -j4
ls -la "$XTF/tests/xke2e-gnttab-eperm/" "$XTF/tests/xke2e-vpic-race/" "$XTF/tests/xke2e-vcpu-time-race/"
