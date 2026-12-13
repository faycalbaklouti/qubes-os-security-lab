#define __XEN_TOOLS__ 1
#include <stdint.h>
#include <stddef.h>
#include <xen/xen.h>
#include <xen/domctl.h>
#include <xen/memory.h>
#include <xen/sched.h>
#include <xen/vcpu.h>
#include <xen/hvm/hvm_vcpu.h>
#include <xen/hvm/save.h>

extern char hypercall_page[4096];

static inline void outl(uint32_t v, uint16_t port) {
    __asm__ volatile("outl %0, %1" :: "a"(v), "Nd"(port));
}
static inline void outw(uint16_t v, uint16_t port) {
    __asm__ volatile("outw %0, %1" :: "a"(v), "Nd"(port));
}
static inline uint32_t inl(uint16_t port) {
    uint32_t v;
    __asm__ volatile("inl %1, %0" : "=a"(v) : "Nd"(port));
    return v;
}
static inline void cpuid(uint32_t leaf, uint32_t *a, uint32_t *b, uint32_t *c, uint32_t *d) {
    uint32_t c0 = 0;
    __asm__ volatile("cpuid" : "=a"(*a), "=b"(*b), "=c"(*c), "=d"(*d) : "a"(leaf), "c"(c0));
}
static inline void wrmsr(uint32_t msr, uint64_t val) {
    __asm__ volatile("wrmsr" :: "c"(msr), "a"((uint32_t)val), "d"((uint32_t)(val >> 32)));
}

static long hcall2(unsigned int op, unsigned long a1, unsigned long a2) {
    long ret;
    void *fn = &hypercall_page[op * 32];
    __asm__ volatile("call *%[fn]"
                     : "=a"(ret), "+D"(a1), "+S"(a2)
                     : [fn]"r"(fn)
                     : "rcx", "rdx", "r8", "r9", "r10", "r11", "memory");
    return ret;
}
static long hcall3(unsigned int op, unsigned long a1, unsigned long a2, unsigned long a3) {
    long ret;
    void *fn = &hypercall_page[op * 32];
    __asm__ volatile("call *%[fn]"
                     : "=a"(ret), "+D"(a1), "+S"(a2), "+d"(a3)
                     : [fn]"r"(fn)
                     : "rcx", "r8", "r9", "r10", "r11", "memory");
    return ret;
}
static long hcall1(unsigned int op, unsigned long a1) {
    long ret;
    void *fn = &hypercall_page[op * 32];
    __asm__ volatile("call *%[fn]"
                     : "=a"(ret), "+D"(a1)
                     : [fn]"r"(fn)
                     : "rcx", "rdx", "rsi", "r8", "r9", "r10", "r11", "memory");
    return ret;
}

static void *memset_s(void *s, int c, size_t n) {
    volatile uint8_t *p = s;
    while (n--) *p++ = (uint8_t)c;
    return s;
}
static void *memcpy_s(void *dst, const void *src, size_t n) {
    volatile uint8_t *d = dst; const uint8_t *s = src;
    while (n--) *d++ = *s++;
    return dst;
}

static void con_write(const char *s, size_t len) {
    hcall3(__HYPERVISOR_console_io, CONSOLEIO_write, len, (unsigned long)s);
}
static void puts_raw(const char *s) {
    size_t n = 0;
    while (s[n]) n++;
    con_write(s, n);
}
static void put_hex(uint64_t v, int digits) {
    char buf[16];
    const char *hx = "0123456789abcdef";
    for (int i = digits - 1; i >= 0; i--) {
        buf[i] = hx[v & 0xf];
        v >>= 4;
    }
    con_write(buf, (size_t)digits);
}
static void put_dec(long v) {
    char buf[24];
    int i = 0;
    if (v < 0) { con_write("-", 1); v = -v; }
    if (v == 0) { con_write("0", 1); return; }
    while (v > 0) { buf[i++] = (char)('0' + (v % 10)); v /= 10; }
    while (i > 0) con_write(&buf[--i], 1);
}

static uint32_t pci_read32(uint8_t bus, uint8_t slot, uint8_t func, uint8_t off) {
    uint32_t addr = 0x80000000U | ((uint32_t)bus << 16) | ((uint32_t)slot << 11) |
                    ((uint32_t)func << 8) | (off & 0xfcU);
    outl(addr, 0xcf8);
    return inl(0xcfc);
}
static void pci_write32(uint8_t bus, uint8_t slot, uint8_t func, uint8_t off, uint32_t val) {
    uint32_t addr = 0x80000000U | ((uint32_t)bus << 16) | ((uint32_t)slot << 11) |
                    ((uint32_t)func << 8) | (off & 0xfcU);
    outl(addr, 0xcf8);
    outl(val, 0xcfc);
}

static void init_hypercalls(void) {
    uint32_t a, b, c, d;
    for (uint32_t base = 0x40000000U; base < 0x40010000U; base += 0x100U) {
        cpuid(base, &a, &b, &c, &d);
        if (b == 0x566e6558U && c == 0x65584d4dU && d == 0x4d4d566eU) {
            cpuid(base + 2, &a, &b, &c, &d);
            wrmsr(b, (uint64_t)(uintptr_t)hypercall_page);
            return;
        }
    }
}

static uint8_t foreign_code_page[4096] __attribute__((aligned(4096)));
static uint8_t foreign_res_page[4096]  __attribute__((aligned(4096)));
static uint8_t hvm_ctx_buf[16384]      __attribute__((aligned(4096)));

static void poweroff_qemu(void) {
    struct sched_shutdown sd = { .reason = SHUTDOWN_poweroff };
    outw(0x2000, 0x604);
    outw(0x3400, 0x604);
    hcall2(__HYPERVISOR_sched_op, SCHEDOP_shutdown, (unsigned long)&sd);
}

void dom0_main(uint32_t start_info_phys) {
    (void)start_info_phys;
    init_hypercalls();
    puts_raw("\n[DOM0-HARNESS] Booted PVH Dom0 test harness\n");

    /* 1. Locate PCI xHCI controller (class 0x0c0330) */
    uint64_t bar0_phys = 0;
    for (uint8_t slot = 0; slot < 32; slot++) {
        uint32_t vd = pci_read32(0, slot, 0, 0x00);
        if (vd == 0xffffffffU) continue;
        uint32_t cl = pci_read32(0, slot, 0, 0x08);
        if ((cl >> 8) == 0x0c0330U) {
            uint32_t cmd = pci_read32(0, slot, 0, 0x04);
            pci_write32(0, slot, 0, 0x04, cmd | 0x06U); /* MEMORY | MASTER */
            uint32_t b0 = pci_read32(0, slot, 0, 0x10);
            uint32_t b1 = pci_read32(0, slot, 0, 0x14);
            bar0_phys = ((uint64_t)b1 << 32) | (b0 & ~0xfULL);
            puts_raw("[DOM0-HARNESS] Found PCI xHCI at 00:");
            put_hex(slot, 2);
            puts_raw(".0 BAR0=0x");
            put_hex(bar0_phys, 8);
            puts_raw("\n");
            break;
        }
    }
    if (!bar0_phys) {
        puts_raw("[DOM0-HARNESS] ERROR: xHCI BAR0 not found\n");
        poweroff_qemu();
        return;
    }

    uint64_t bar0_mfn = bar0_phys >> 12;
    struct xen_domctl dc;

    /* Identity-map BAR0 MFN into PVH Dom0's P2M so Dom0 can inspect BAR0 registers directly */
    memset_s(&dc, 0, sizeof(dc));
    dc.interface_version = XEN_DOMCTL_INTERFACE_VERSION;
    dc.cmd = XEN_DOMCTL_memory_mapping;
    dc.domain = 0;
    dc.u.memory_mapping.first_gfn = bar0_mfn;
    dc.u.memory_mapping.first_mfn = bar0_mfn;
    dc.u.memory_mapping.nr_mfns = 1;
    dc.u.memory_mapping.add_mapping = DPCI_ADD_MAPPING;
    long map0_rc = hcall1(__HYPERVISOR_domctl, (unsigned long)&dc);
    puts_raw("[DOM0-HARNESS] Map BAR0 into Dom0 P2M rc=");
    put_dec(map0_rc);
    puts_raw("\n");

    volatile uint32_t *bar0 = (volatile uint32_t *)(uintptr_t)bar0_phys;
    puts_raw("[DOM0-HARNESS] Before HVM domU run: BAR0[0x00/CAP]=0x");
    put_hex(bar0[0x00/4], 8);
    puts_raw(" BAR0[0x3c/CAP0_SHADOW]=0x");
    put_hex(bar0[0x3c/4], 8);
    puts_raw(" BAR0[0x40/DBC_ID]=0x");
    put_hex(bar0[0x40/4], 8);
    puts_raw(" BAR0[0x48/DBC_ERSTSZ]=0x");
    put_hex(bar0[0x48/4], 8);
    puts_raw(" BAR0[0x60/DBC_CTRL]=0x");
    put_hex(bar0[0x60/4], 8);
    puts_raw(" BAR0[0xb0/OPER_DCBAAP]=0x");
    put_hex(bar0[0xb0/4], 8);
    puts_raw("\n");

    /* 2. Create HVM guest Domain 1 (unprivileged HVM owner of shared xHCI, e.g. sys-usb) */
    memset_s(&dc, 0, sizeof(dc));
    dc.interface_version = XEN_DOMCTL_INTERFACE_VERSION;
    dc.cmd = XEN_DOMCTL_createdomain;
    dc.domain = 0;
    dc.u.createdomain.flags = XEN_DOMCTL_CDF_hvm | XEN_DOMCTL_CDF_hap | XEN_DOMCTL_CDF_oos_off;
    dc.u.createdomain.max_vcpus = 1;
    dc.u.createdomain.max_evtchn_port = 1023;
    dc.u.createdomain.max_grant_frames = -1;
    dc.u.createdomain.max_maptrack_frames = -1;
    dc.u.createdomain.grant_opts = XEN_DOMCTL_GRANT_version(1);
    dc.u.createdomain.arch.emulation_flags = XEN_X86_EMU_LAPIC;
    long rc = hcall1(__HYPERVISOR_domctl, (unsigned long)&dc);
    domid_t domid = dc.domain;
    puts_raw("[DOM0-HARNESS] XEN_DOMCTL_createdomain rc=");
    put_dec(rc);
    puts_raw(" domid=");
    put_dec(domid);
    puts_raw("\n");
    if (rc != 0) { poweroff_qemu(); return; }

    memset_s(&dc, 0, sizeof(dc));
    dc.interface_version = XEN_DOMCTL_INTERFACE_VERSION;
    dc.cmd = XEN_DOMCTL_max_vcpus;
    dc.domain = domid;
    dc.u.max_vcpus.max = 1;
    rc = hcall1(__HYPERVISOR_domctl, (unsigned long)&dc);
    puts_raw("[DOM0-HARNESS] XEN_DOMCTL_max_vcpus rc=");
    put_dec(rc);
    puts_raw("\n");

    memset_s(&dc, 0, sizeof(dc));
    dc.interface_version = XEN_DOMCTL_INTERFACE_VERSION;
    dc.cmd = XEN_DOMCTL_max_mem;
    dc.domain = domid;
    dc.u.max_mem.max_memkb = 16384;
    rc = hcall1(__HYPERVISOR_domctl, (unsigned long)&dc);

    /* 3. Populate 2 RAM pages in dom1: GFN 0x1 (code at GPA 0x1000) and GFN 0x3 (result at GPA 0x3000) */
    xen_pfn_t pfns[2] = { 0x1, 0x3 };
    struct xen_memory_reservation resv;
    memset_s(&resv, 0, sizeof(resv));
    set_xen_guest_handle(resv.extent_start, pfns);
    resv.nr_extents = 2;
    resv.extent_order = 0;
    resv.domid = domid;
    rc = hcall2(__HYPERVISOR_memory_op, XENMEM_populate_physmap, (unsigned long)&resv);
    puts_raw("[DOM0-HARNESS] XENMEM_populate_physmap rc=");
    put_dec(rc);
    puts_raw("\n");

    xen_ulong_t idxs[2] = { 0x1, 0x3 };
    xen_pfn_t gpfns[2] = {
        ((uintptr_t)foreign_code_page) >> 12,
        ((uintptr_t)foreign_res_page)  >> 12
    };
    int errs[2] = { 0, 0 };
    struct xen_add_to_physmap_batch xatp;
    memset_s(&xatp, 0, sizeof(xatp));
    xatp.domid = DOMID_SELF;
    xatp.space = XENMAPSPACE_gmfn_foreign;
    xatp.size = 2;
    xatp.u.foreign_domid = domid;
    set_xen_guest_handle(xatp.idxs, idxs);
    set_xen_guest_handle(xatp.gpfns, gpfns);
    set_xen_guest_handle(xatp.errs, errs);
    rc = hcall2(__HYPERVISOR_memory_op, XENMEM_add_to_physmap_batch, (unsigned long)&xatp);
    puts_raw("[DOM0-HARNESS] XENMEM_add_to_physmap_batch rc=");
    put_dec(rc);
    puts_raw(" errs=");
    put_dec(errs[0]);
    puts_raw(",");
    put_dec(errs[1]);
    puts_raw("\n");

    /*
     * 32-bit flat HVM guest code at GPA 0x1000:
     *   1) mov dword ptr [0x3000], 0x11111111          (checkpoint 0: guest running)
     *   2) mov dword ptr [0x20b0], 0x12345640          (write writable OPER_DCBAAP at BAR0 + 0xb0)
     *   3) mov dword ptr [0x3004], 0x22222222          (checkpoint 1: writable MMIO write survived!)
     *   4) mov dword ptr [0x2048], 0x0000dead          (write protected DBC_ERSTSZ at BAR0 + 0x48)
     *   5) mov dword ptr [0x3008], 0x33333333          (checkpoint 2: R/O DbC write ignored cleanly!)
     *   6) cli; hlt; jmp $-2
     */
    static const uint8_t guest_code[] = {
        0xc7, 0x05, 0x00, 0x30, 0x00, 0x00, 0x11, 0x11, 0x11, 0x11,
        0xc7, 0x05, 0xb0, 0x20, 0x00, 0x00, 0x40, 0x56, 0x34, 0x12,
        0xc7, 0x05, 0x04, 0x30, 0x00, 0x00, 0x22, 0x22, 0x22, 0x22,
        0xc7, 0x05, 0x48, 0x20, 0x00, 0x00, 0xad, 0xde, 0x00, 0x00,
        0xc7, 0x05, 0x08, 0x30, 0x00, 0x00, 0x33, 0x33, 0x33, 0x33,
        0xfa, 0xf4, 0xeb, 0xfd
    };
    memset_s(foreign_code_page, 0xf4, 4096);
    memcpy_s(foreign_code_page, guest_code, sizeof(guest_code));
    memset_s(foreign_res_page, 0, 4096);

    /* 4. Map physical xHCI BAR0 page (MFN = bar0_mfn) into dom1 at GFN 0x2 (GPA 0x2000) */
    memset_s(&dc, 0, sizeof(dc));
    dc.interface_version = XEN_DOMCTL_INTERFACE_VERSION;
    dc.cmd = XEN_DOMCTL_iomem_permission;
    dc.domain = domid;
    dc.u.iomem_permission.first_mfn = bar0_mfn;
    dc.u.iomem_permission.nr_mfns = 1;
    dc.u.iomem_permission.allow_access = 1;
    rc = hcall1(__HYPERVISOR_domctl, (unsigned long)&dc);
    puts_raw("[DOM0-HARNESS] XEN_DOMCTL_iomem_permission rc=");
    put_dec(rc);
    puts_raw("\n");

    memset_s(&dc, 0, sizeof(dc));
    dc.interface_version = XEN_DOMCTL_INTERFACE_VERSION;
    dc.cmd = XEN_DOMCTL_memory_mapping;
    dc.domain = domid;
    dc.u.memory_mapping.first_gfn = 0x2;
    dc.u.memory_mapping.first_mfn = bar0_mfn;
    dc.u.memory_mapping.nr_mfns = 1;
    dc.u.memory_mapping.add_mapping = DPCI_ADD_MAPPING;
    rc = hcall1(__HYPERVISOR_domctl, (unsigned long)&dc);
    puts_raw("[DOM0-HARNESS] XEN_DOMCTL_memory_mapping (GFN 0x2 -> BAR0 MFN) rc=");
    put_dec(rc);
    puts_raw("\n");

    /* 5. Get HVM context, set vCPU0 to 32-bit flat protected mode at EIP=0x1000, and load it */
    memset_s(&dc, 0, sizeof(dc));
    dc.interface_version = XEN_DOMCTL_INTERFACE_VERSION;
    dc.cmd = XEN_DOMCTL_gethvmcontext;
    dc.domain = domid;
    dc.u.hvmcontext.size = sizeof(hvm_ctx_buf);
    set_xen_guest_handle_raw(dc.u.hvmcontext.buffer, hvm_ctx_buf);
    rc = hcall1(__HYPERVISOR_domctl, (unsigned long)&dc);
    uint32_t ctx_sz = dc.u.hvmcontext.size;
    puts_raw("[DOM0-HARNESS] XEN_DOMCTL_gethvmcontext rc=");
    put_dec(rc);
    puts_raw(" size=");
    put_dec(ctx_sz);
    puts_raw("\n");

    int patched_cpu = 0;
    uint32_t off = 0;
    uint32_t end_off = ctx_sz;
    while (off + sizeof(struct hvm_save_descriptor) <= ctx_sz) {
        struct hvm_save_descriptor *desc = (struct hvm_save_descriptor *)(hvm_ctx_buf + off);
        if (desc->typecode == HVM_SAVE_CODE(END)) {
            end_off = off;
            break;
        }
        off += sizeof(*desc);
        if (desc->typecode == HVM_SAVE_CODE(CPU) && desc->instance == 0) {
            struct hvm_hw_cpu *cpu = (struct hvm_hw_cpu *)(hvm_ctx_buf + off);
            cpu->rip = 0x1000;
            cpu->cr0 = 0x00000011ULL;
            cpu->cr3 = 0; cpu->cr4 = 0; cpu->msr_efer = 0; cpu->rflags = 0x2ULL;
            cpu->cs_sel = 0; cpu->cs_base = 0; cpu->cs_limit = ~0U; cpu->cs_arbytes = 0xc9bU;
            cpu->ds_sel = 0; cpu->ds_base = 0; cpu->ds_limit = ~0U; cpu->ds_arbytes = 0xc93U;
            cpu->es_sel = 0; cpu->es_base = 0; cpu->es_limit = ~0U; cpu->es_arbytes = 0xc93U;
            cpu->ss_sel = 0; cpu->ss_base = 0; cpu->ss_limit = ~0U; cpu->ss_arbytes = 0xc93U;
            cpu->tr_sel = 0; cpu->tr_base = 0; cpu->tr_limit = 0x67U; cpu->tr_arbytes = 0x08bU;
            patched_cpu = 1;
        }
        off += desc->length;
    }
    if (!patched_cpu) {
        struct hvm_save_descriptor *desc = (struct hvm_save_descriptor *)(hvm_ctx_buf + end_off);
        desc->typecode = HVM_SAVE_CODE(CPU);
        desc->instance = 0;
        desc->length = sizeof(struct hvm_hw_cpu);
        struct hvm_hw_cpu *cpu = (struct hvm_hw_cpu *)(hvm_ctx_buf + end_off + sizeof(*desc));
        memset_s(cpu, 0, sizeof(*cpu));
        cpu->rip = 0x1000;
        cpu->cr0 = 0x00000011ULL;
        cpu->rflags = 0x2ULL;
        cpu->cs_sel = 0; cpu->cs_base = 0; cpu->cs_limit = ~0U; cpu->cs_arbytes = 0xc9bU;
        cpu->ds_sel = 0; cpu->ds_base = 0; cpu->ds_limit = ~0U; cpu->ds_arbytes = 0xc93U;
        cpu->es_sel = 0; cpu->es_base = 0; cpu->es_limit = ~0U; cpu->es_arbytes = 0xc93U;
        cpu->fs_sel = 0; cpu->fs_base = 0; cpu->fs_limit = ~0U; cpu->fs_arbytes = 0xc93U;
        cpu->gs_sel = 0; cpu->gs_base = 0; cpu->gs_limit = ~0U; cpu->gs_arbytes = 0xc93U;
        cpu->ss_sel = 0; cpu->ss_base = 0; cpu->ss_limit = ~0U; cpu->ss_arbytes = 0xc93U;
        cpu->tr_sel = 0; cpu->tr_base = 0; cpu->tr_limit = 0x67U; cpu->tr_arbytes = 0x08bU;
        cpu->ldtr_arbytes = 0x082U;
        uint32_t next_off = end_off + sizeof(*desc) + sizeof(*cpu);
        struct hvm_save_descriptor *endd = (struct hvm_save_descriptor *)(hvm_ctx_buf + next_off);
        endd->typecode = HVM_SAVE_CODE(END);
        endd->instance = 0;
        endd->length = 0;
        ctx_sz = next_off + sizeof(*endd);
        patched_cpu = 2;
    }

    memset_s(&dc, 0, sizeof(dc));
    dc.interface_version = XEN_DOMCTL_INTERFACE_VERSION;
    dc.cmd = XEN_DOMCTL_sethvmcontext;
    dc.domain = domid;
    dc.u.hvmcontext.size = ctx_sz;
    set_xen_guest_handle_raw(dc.u.hvmcontext.buffer, hvm_ctx_buf);
    rc = hcall1(__HYPERVISOR_domctl, (unsigned long)&dc);
    puts_raw("[DOM0-HARNESS] XEN_DOMCTL_sethvmcontext (patched_cpu=");
    put_dec(patched_cpu);
    puts_raw(") rc=");
    put_dec(rc);
    puts_raw("\n");

    /* 6. Unpause HVM dom1 and poll until crash or HLT */
    memset_s(&dc, 0, sizeof(dc));
    dc.interface_version = XEN_DOMCTL_INTERFACE_VERSION;
    dc.cmd = XEN_DOMCTL_unpausedomain;
    dc.domain = domid;
    rc = hcall1(__HYPERVISOR_domctl, (unsigned long)&dc);
    puts_raw("[DOM0-HARNESS] XEN_DOMCTL_unpausedomain rc=");
    put_dec(rc);
    puts_raw("\n");

    uint32_t final_flags = 0;
    volatile uint32_t *res32 = (volatile uint32_t *)foreign_res_page;
    for (int iter = 0; iter < 50000; iter++) {
        hcall2(__HYPERVISOR_sched_op, SCHEDOP_yield, 0);
        memset_s(&dc, 0, sizeof(dc));
        dc.interface_version = XEN_DOMCTL_INTERFACE_VERSION;
        dc.cmd = XEN_DOMCTL_getdomaininfo;
        dc.domain = domid;
        if (hcall1(__HYPERVISOR_domctl, (unsigned long)&dc) == 0) {
            final_flags = dc.u.getdomaininfo.flags;
            if (final_flags & (XEN_DOMINF_shutdown | XEN_DOMINF_dying))
                break;
            if (res32[2] == 0x33333333U && (final_flags & XEN_DOMINF_blocked))
                break;
        }
    }

    uint32_t is_shutdown = (final_flags & XEN_DOMINF_shutdown) ? 1 : 0;
    uint32_t shut_reason = (final_flags >> XEN_DOMINF_shutdownshift) & XEN_DOMINF_shutdownmask;
    puts_raw("[DOM0-HARNESS] RESULT: dom1 flags=0x");
    put_hex(final_flags, 8);
    puts_raw(" shutdown=");
    put_dec(is_shutdown);
    puts_raw(" reason=");
    put_dec(shut_reason);
    if (is_shutdown && shut_reason == SHUTDOWN_crash)
        puts_raw(" (SHUTDOWN_crash!)");
    else if (final_flags & XEN_DOMINF_blocked)
        puts_raw(" (ALIVE_BLOCKED_AT_HLT)");
    puts_raw("\n[DOM0-HARNESS] RESULT: guest checkpoints=[0x");
    put_hex(res32[0], 8);
    puts_raw(", 0x");
    put_hex(res32[1], 8);
    puts_raw(", 0x");
    put_hex(res32[2], 8);
    puts_raw("]\n[DOM0-HARNESS] RESULT: BAR0[0x3c/CAP0_SHADOW]=0x");
    put_hex(bar0[0x3c/4], 8);
    puts_raw(" BAR0[0x48/DBC_ERSTSZ]=0x");
    put_hex(bar0[0x48/4], 8);
    puts_raw(" BAR0[0xb0/OPER_DCBAAP]=0x");
    put_hex(bar0[0xb0/4], 8);
    puts_raw("\n[DOM0-HARNESS] DONE\n");

    poweroff_qemu();
}
